@preconcurrency import CoreBluetooth
import Foundation
import os

/// 真实 IKEA IDÅSEN / LINAK DPG1C 蓝牙控制器。
@MainActor
final class CoreBluetoothDesk: NSObject, DeskController {
    private enum TargetDriveMode {
        case referenceInput
        case commandFallback
    }

    private let logger = Logger(subsystem: "work.oneman.IdasenDeskControl", category: "BLE")
    private(set) var connectionState: DeskConnectionState = .disconnected
    private(set) var movementState: DeskMovementState = .idle
    private(set) var currentRawHeight: UInt16?
    private(set) var currentRawSpeed: Int16 = 0
    private(set) var discoveredDesks: [DiscoveredDesk] = []
    private(set) var connectedDeviceID: UUID?
    private(set) var connectedDeviceName: String?
    var onStateChange: (@MainActor () -> Void)?

    private var centralManager: CBCentralManager!
    private var discoveredPeripherals: [UUID: CBPeripheral] = [:]
    private var activePeripheral: CBPeripheral?

    private var controlCharacteristic: CBCharacteristic?
    private var positionCharacteristic: CBCharacteristic?
    private var referenceInputCharacteristic: CBCharacteristic?

    private var pendingReconnectUUID: UUID?
    private var userInitiatedDisconnect = false
    private var scanTimeoutTask: Task<Void, Never>?
    private var connectTimeoutTask: Task<Void, Never>?
    private var motionTask: Task<Void, Never>?
    private var targetMonitor: TargetDriveMonitor?
    private var lastPositionUpdateAt: ContinuousClock.Instant?

    private let scanTimeoutSeconds: Int = 15
    private let connectTimeoutSeconds: Int = 5
    private let maxDriveSeconds: Int = 30

    override init() {
        super.init()
        centralManager = CBCentralManager(
            delegate: self,
            queue: .main,
            options: [CBCentralManagerOptionShowPowerAlertKey: true]
        )
        syncCentralState()
    }

    func startScanning() {
        guard centralManager.state == .poweredOn else {
            syncCentralState()
            return
        }
        scanTimeoutTask?.cancel()
        discoveredDesks.removeAll()
        discoveredPeripherals.removeAll()
        connectionState = .scanning
        notifyChange()

        // 同时保留广播过滤 + 名称兜底过滤，防止部分固件未在广播包中携带完整 Service UUID。
        centralManager.scanForPeripherals(
            withServices: nil,
            options: [CBCentralManagerScanOptionAllowDuplicatesKey: false]
        )

        scanTimeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(self?.scanTimeoutSeconds ?? 15))
            guard let self, !Task.isCancelled else { return }
            self.stopScanning()
        }
    }

    func stopScanning() {
        scanTimeoutTask?.cancel()
        scanTimeoutTask = nil
        if centralManager.isScanning {
            centralManager.stopScan()
        }
        if case .scanning = connectionState {
            if let peripheral = activePeripheral, peripheral.state == .connected {
                connectionState = .connected(peripheral.name ?? "IDÅSEN")
            } else {
                connectionState = .disconnected
            }
            notifyChange()
        }
    }

    func connect(to deviceID: UUID) {
        guard centralManager.state == .poweredOn else {
            syncCentralState()
            return
        }
        stopScanning()
        stop()
        userInitiatedDisconnect = false
        pendingReconnectUUID = deviceID

        let peripheral: CBPeripheral?
        if let cached = discoveredPeripherals[deviceID] {
            peripheral = cached
        } else {
            let retrieved = centralManager.retrievePeripherals(withIdentifiers: [deviceID])
            peripheral = retrieved.first
            if let first = retrieved.first {
                discoveredPeripherals[deviceID] = first
            }
        }

        guard let target = peripheral else {
            startScanning()
            return
        }

        beginConnect(to: target)
    }

    func reconnectSavedDevice(uuid: UUID) {
        pendingReconnectUUID = uuid
        userInitiatedDisconnect = false

        guard centralManager.state == .poweredOn else {
            syncCentralState()
            return
        }

        if let active = activePeripheral, active.identifier == uuid, active.state == .connected {
            connectionState = .connected(active.name ?? "IDÅSEN")
            notifyChange()
            return
        }

        let retrieved = centralManager.retrievePeripherals(withIdentifiers: [uuid])
        if let peripheral = retrieved.first {
            discoveredPeripherals[uuid] = peripheral
            beginConnect(to: peripheral)
        } else {
            startScanning()
        }
    }

    func disconnect() {
        userInitiatedDisconnect = true
        pendingReconnectUUID = nil
        stopScanning()
        cancelMotion(sendStopCommand: true)
        connectTimeoutTask?.cancel()
        connectTimeoutTask = nil

        if let peripheral = activePeripheral {
            centralManager.cancelPeripheralConnection(peripheral)
        }
        clearActivePeripheralState()
        connectionState = .disconnected
        notifyChange()
    }

    func moveTo(rawHeight targetRaw: UInt16) {
        guard connectionState.isConnected,
              activePeripheral != nil,
              controlCharacteristic != nil
        else { return }

        let clampedTarget = min(max(targetRaw, LinakConstants.minRawHeight), LinakConstants.maxRawHeight)
        cancelMotion(sendStopCommand: false)

        if let current = currentRawHeight,
           LinakProtocol.isWithinArrivalTolerance(currentRaw: current, targetRaw: clampedTarget) {
            movementState = .idle
            notifyChange()
            return
        }

        let hasReferenceChar = (referenceInputCharacteristic != nil)
        let initialTolerance = hasReferenceChar
            ? LinakConstants.arrivalToleranceRaw
            : LinakConstants.commandFallbackArrivalLeadRaw

        targetMonitor = TargetDriveMonitor(
            targetRaw: clampedTarget,
            startRaw: currentRawHeight,
            toleranceRaw: initialTolerance
        )
        movementState = .movingToTarget(targetRaw: clampedTarget)
        notifyChange()

        let payload = LinakCommand.referenceHeightPayload(rawHeight: clampedTarget)
        let deadline = ContinuousClock.now + .seconds(maxDriveSeconds)

        motionTask = Task { [weak self] in
            guard let self else { return }

            guard let initialPeripheral = self.activePeripheral,
                  let initialControl = self.controlCharacteristic,
                  initialPeripheral.state == .connected
            else {
                self.cancelMotion(sendStopCommand: false)
                return
            }

            // 1. LINAK DPG1C 初始化激活序列：WAKEUP 后接 STOP 以解锁 99fa0031 目标高度通道
            self.logger.info("Arming drive to targetRaw=\(clampedTarget, privacy: .public) currentRaw=\(self.currentRawHeight ?? 0, privacy: .public)")
            self.writeControl(LinakCommand.wakeup, to: initialControl, on: initialPeripheral)
            try? await Task.sleep(for: .milliseconds(60))
            guard !Task.isCancelled else { return }

            if let p = self.activePeripheral, let ctrl = self.controlCharacteristic, p.state == .connected {
                self.writeControl(LinakCommand.stop, to: ctrl, on: p)
            }
            try? await Task.sleep(for: .milliseconds(40))
            guard !Task.isCancelled else { return }

            var mode: TargetDriveMode = hasReferenceChar ? .referenceInput : .commandFallback
            var referenceTicksWithoutMotion = 0

            // 2. 闭环看门狗循环（每 200ms 写入指令，必要时自动回退至 99fa0002 驱动）
            while !Task.isCancelled {
                if ContinuousClock.now >= deadline {
                    self.abortWithSafetyStop(reason: .timeout)
                    return
                }

                guard let p = self.activePeripheral,
                      let ctrl = self.controlCharacteristic,
                      p.state == .connected
                else {
                    self.cancelMotion(sendStopCommand: false)
                    return
                }

                switch mode {
                case .referenceInput:
                    if let ref = self.referenceInputCharacteristic {
                        self.writeReference(payload, to: ref, on: p)
                    } else {
                        mode = .commandFallback
                    }
                case .commandFallback:
                    let current = self.currentRawHeight ?? clampedTarget
                    if let monitor = self.targetMonitor, monitor.hasReachedOrCrossedTarget(rawHeight: current) {
                        self.finishTargetDrive(arrivedAt: clampedTarget)
                        return
                    }
                    let cmd = current < clampedTarget ? LinakCommand.moveUp : LinakCommand.moveDown
                    self.writeControl(cmd, to: ctrl, on: p)
                }

                // 若通知间隔超过 450ms 未刷新，主动读取一次位置特征值防止状态陈旧
                if let posChar = self.positionCharacteristic {
                    let isStale = self.lastPositionUpdateAt.map { $0.duration(to: .now) > .milliseconds(450) } ?? true
                    if isStale {
                        p.readValue(for: posChar)
                    }
                }

                try? await Task.sleep(for: .milliseconds(LinakConstants.watchdogIntervalMilliseconds))
                guard !Task.isCancelled else { return }

                if let sample = self.latestSample(), var monitor = self.targetMonitor {
                    let outcome = monitor.evaluateTick(sample: sample)
                    self.targetMonitor = monitor

                    if mode == .referenceInput && !monitor.hasObservedMotion && outcome != .arrived {
                        referenceTicksWithoutMotion += 1
                        if referenceTicksWithoutMotion >= LinakConstants.referenceFallbackTicks {
                            self.logger.notice("99fa0031 did not start motion after \(referenceTicksWithoutMotion, privacy: .public) ticks; falling back to 99fa0002 closed-loop drive")
                            mode = .commandFallback
                            monitor.resetForFallback(
                                startRaw: sample.rawHeight,
                                toleranceRaw: LinakConstants.commandFallbackArrivalLeadRaw
                            )
                            self.targetMonitor = monitor
                            self.writeControl(LinakCommand.wakeup, to: ctrl, on: p)
                            continue
                        }
                    }

                    switch outcome {
                    case .continueDriving:
                        break
                    case .arrived:
                        self.logger.info("Arrived at targetRaw=\(clampedTarget, privacy: .public) currentRaw=\(sample.rawHeight, privacy: .public)")
                        self.finishTargetDrive(arrivedAt: clampedTarget)
                        return
                    case .abortedObstructedOrInterrupted:
                        self.logger.warning("Safety abort mode=\(String(describing: mode), privacy: .public) targetRaw=\(clampedTarget, privacy: .public) rawHeight=\(sample.rawHeight, privacy: .public) rawSpeed=\(sample.rawSpeed, privacy: .public)")
                        self.abortWithSafetyStop(reason: .obstructedOrManualIntervention)
                        return
                    }
                }
            }
        }
    }

    func startJogging(up: Bool) {
        guard connectionState.isConnected,
              let peripheral = activePeripheral,
              let controlChar = controlCharacteristic
        else { return }

        cancelMotion(sendStopCommand: false)
        movementState = up ? .joggingUp : .joggingDown
        notifyChange()

        writeControl(LinakCommand.wakeup, to: controlChar, on: peripheral)
        let command = up ? LinakCommand.moveUp : LinakCommand.moveDown

        motionTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                guard let p = self.activePeripheral,
                      let ctrl = self.controlCharacteristic,
                      p.state == .connected
                else { return }
                self.writeControl(command, to: ctrl, on: p)
                try? await Task.sleep(for: .milliseconds(LinakConstants.watchdogIntervalMilliseconds))
            }
        }
    }

    func stop() {
        cancelMotion(sendStopCommand: true)
        movementState = .idle
        notifyChange()
    }

    func handleSystemWake() {
        guard !userInitiatedDisconnect else { return }
        if let active = activePeripheral, active.state == .connected {
            if let positionChar = positionCharacteristic {
                active.readValue(for: positionChar)
            }
            return
        }
        if let uuid = pendingReconnectUUID ?? connectedDeviceID {
            reconnectSavedDevice(uuid: uuid)
        }
    }

    // MARK: - Private Helpers

    private func beginConnect(to peripheral: CBPeripheral) {
        connectTimeoutTask?.cancel()
        if let existing = activePeripheral, existing.identifier != peripheral.identifier {
            centralManager.cancelPeripheralConnection(existing)
        }

        clearCharacteristics()
        activePeripheral = peripheral
        peripheral.delegate = self

        let displayName = peripheral.name ?? "IDÅSEN"
        connectionState = .connecting(displayName)
        notifyChange()

        centralManager.connect(peripheral, options: nil)

        connectTimeoutTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(self?.connectTimeoutSeconds ?? 5))
            guard let self, !Task.isCancelled else { return }
            if case .connecting = self.connectionState {
                if let p = self.activePeripheral {
                    self.centralManager.cancelPeripheralConnection(p)
                }
                self.startScanning()
            }
        }
    }

    private func syncCentralState() {
        switch centralManager.state {
        case .poweredOn:
            if case .bluetoothUnavailable = connectionState {
                connectionState = .disconnected
                notifyChange()
            }
            if let uuid = pendingReconnectUUID, activePeripheral?.state != .connected {
                reconnectSavedDevice(uuid: uuid)
            }
        case .poweredOff:
            connectionState = .bluetoothUnavailable(.poweredOff)
            notifyChange()
        case .unauthorized:
            connectionState = .bluetoothUnavailable(.unauthorized)
            notifyChange()
        case .unsupported:
            connectionState = .bluetoothUnavailable(.unsupported)
            notifyChange()
        case .resetting:
            connectionState = .bluetoothUnavailable(.resetting)
            notifyChange()
        case .unknown:
            connectionState = .disconnected
            notifyChange()
        @unknown default:
            connectionState = .bluetoothUnavailable(.unknown)
            notifyChange()
        }
    }

    private func writeControl(_ data: Data, to characteristic: CBCharacteristic, on peripheral: CBPeripheral) {
        let writeType: CBCharacteristicWriteType = characteristic.properties.contains(.write)
            ? .withResponse
            : .withoutResponse
        peripheral.writeValue(data, for: characteristic, type: writeType)
    }

    private func writeReference(_ data: Data, to characteristic: CBCharacteristic, on peripheral: CBPeripheral) {
        let writeType: CBCharacteristicWriteType = characteristic.properties.contains(.writeWithoutResponse)
            ? .withoutResponse
            : .withResponse
        peripheral.writeValue(data, for: characteristic, type: writeType)
    }

    private func sendStopCommands() {
        guard let peripheral = activePeripheral, peripheral.state == .connected else { return }
        if let controlChar = controlCharacteristic {
            writeControl(LinakCommand.stop, to: controlChar, on: peripheral)
        }
        if let refChar = referenceInputCharacteristic {
            writeReference(LinakCommand.referenceStop, to: refChar, on: peripheral)
        }
    }

    private func cancelMotion(sendStopCommand: Bool) {
        motionTask?.cancel()
        motionTask = nil
        targetMonitor = nil
        if sendStopCommand {
            sendStopCommands()
        }
    }

    private func finishTargetDrive(arrivedAt targetRaw: UInt16) {
        cancelMotion(sendStopCommand: true)
        if currentRawHeight == nil {
            currentRawHeight = targetRaw
        }
        movementState = .idle
        notifyChange()
    }

    private func abortWithSafetyStop(reason: SafetyAbortReason) {
        cancelMotion(sendStopCommand: true)
        movementState = .abortedSafety(reason)
        notifyChange()
    }

    private func latestSample() -> DeskPositionSample? {
        guard let rawHeight = currentRawHeight else { return nil }
        return DeskPositionSample(rawHeight: rawHeight, rawSpeed: currentRawSpeed)
    }

    private func clearCharacteristics() {
        controlCharacteristic = nil
        positionCharacteristic = nil
        referenceInputCharacteristic = nil
    }

    private func clearActivePeripheralState() {
        activePeripheral = nil
        connectedDeviceID = nil
        connectedDeviceName = nil
        currentRawSpeed = 0
        clearCharacteristics()
    }

    private func notifyChange() {
        onStateChange?()
    }
}

// MARK: - CBCentralManagerDelegate

extension CoreBluetoothDesk: CBCentralManagerDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        MainActor.assumeIsolated {
            syncCentralState()
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDiscover peripheral: CBPeripheral,
        advertisementData: [String: Any],
        rssi RSSI: NSNumber
    ) {
        let advName = advertisementData[CBAdvertisementDataLocalNameKey] as? String
        let advUUIDStrings = (advertisementData[CBAdvertisementDataServiceUUIDsKey] as? [CBUUID])?.map(\.uuidString)
        let rssiValue = RSSI.intValue

        MainActor.assumeIsolated {
            let advUUIDs = advUUIDStrings?.map(CBUUID.init(string:))
            let candidateName = peripheral.name ?? advName
            guard LinakProtocol.matchesDeskAdvertisement(name: candidateName, serviceUUIDs: advUUIDs) else {
                return
            }

            let displayName = candidateName ?? "IDÅSEN (\(peripheral.identifier.uuidString.prefix(4)))"
            discoveredPeripherals[peripheral.identifier] = peripheral

            let item = DiscoveredDesk(id: peripheral.identifier, name: displayName, rssi: rssiValue)
            if let index = discoveredDesks.firstIndex(where: { $0.id == item.id }) {
                discoveredDesks[index] = item
            } else {
                discoveredDesks.append(item)
            }
            discoveredDesks.sort { $0.rssi > $1.rssi }
            notifyChange()

            if let targetUUID = pendingReconnectUUID, targetUUID == peripheral.identifier {
                stopScanning()
                beginConnect(to: peripheral)
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        MainActor.assumeIsolated {
            connectTimeoutTask?.cancel()
            connectTimeoutTask = nil

            activePeripheral = peripheral
            peripheral.delegate = self
            connectedDeviceID = peripheral.identifier
            let displayName = peripheral.name ?? "IDÅSEN"
            connectedDeviceName = displayName
            connectionState = .connected(displayName)
            notifyChange()

            peripheral.discoverServices(LinakUUID.allServiceUUIDs)
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didFailToConnect peripheral: CBPeripheral,
        error: (any Error)?
    ) {
        MainActor.assumeIsolated {
            connectTimeoutTask?.cancel()
            connectTimeoutTask = nil
            clearActivePeripheralState()
            connectionState = .disconnected
            notifyChange()
        }
    }

    nonisolated func centralManager(
        _ central: CBCentralManager,
        didDisconnectPeripheral peripheral: CBPeripheral,
        error: (any Error)?
    ) {
        MainActor.assumeIsolated {
            connectTimeoutTask?.cancel()
            connectTimeoutTask = nil
            cancelMotion(sendStopCommand: false)
            movementState = .idle

            let disconnectedID = peripheral.identifier
            clearActivePeripheralState()
            connectionState = .disconnected
            notifyChange()

            if !userInitiatedDisconnect, error != nil {
                pendingReconnectUUID = disconnectedID
                Task { [weak self] in
                    try? await Task.sleep(for: .seconds(1))
                    guard let self, !Task.isCancelled, !self.userInitiatedDisconnect else { return }
                    self.reconnectSavedDevice(uuid: disconnectedID)
                }
            }
        }
    }
}

// MARK: - CBPeripheralDelegate

extension CoreBluetoothDesk: CBPeripheralDelegate {
    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: (any Error)?) {
        MainActor.assumeIsolated {
            guard error == nil, let services = peripheral.services else { return }
            for service in services {
                switch service.uuid {
                case LinakUUID.controlService:
                    peripheral.discoverCharacteristics([LinakUUID.controlCharacteristic], for: service)
                case LinakUUID.positionService:
                    peripheral.discoverCharacteristics([LinakUUID.positionCharacteristic], for: service)
                case LinakUUID.referenceInputService:
                    peripheral.discoverCharacteristics([LinakUUID.referenceInputCharacteristic], for: service)
                default:
                    break
                }
            }
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didDiscoverCharacteristicsFor service: CBService,
        error: (any Error)?
    ) {
        MainActor.assumeIsolated {
            guard error == nil, let characteristics = service.characteristics else { return }
            for characteristic in characteristics {
                switch characteristic.uuid {
                case LinakUUID.controlCharacteristic:
                    controlCharacteristic = characteristic
                case LinakUUID.positionCharacteristic:
                    positionCharacteristic = characteristic
                    // 订阅并读取位置特征值，初次连接会拉起系统蓝牙配对确认框
                    peripheral.setNotifyValue(true, for: characteristic)
                    peripheral.readValue(for: characteristic)
                case LinakUUID.referenceInputCharacteristic:
                    referenceInputCharacteristic = characteristic
                default:
                    break
                }
            }
        }
    }

    nonisolated func peripheral(
        _ peripheral: CBPeripheral,
        didUpdateValueFor characteristic: CBCharacteristic,
        error: (any Error)?
    ) {
        MainActor.assumeIsolated {
            guard error == nil,
                  characteristic.uuid == LinakUUID.positionCharacteristic,
                  let data = characteristic.value,
                  let sample = DeskPositionSample.decode(data)
            else { return }

            currentRawHeight = sample.rawHeight
            currentRawSpeed = sample.rawSpeed
            lastPositionUpdateAt = .now

            // 通知到达时立即检查是否已进入或越过目标容差带，降低过冲延迟
            if case .movingToTarget(let targetRaw) = movementState {
                let reached = targetMonitor?.hasReachedOrCrossedTarget(rawHeight: sample.rawHeight)
                    ?? LinakProtocol.isWithinArrivalTolerance(currentRaw: sample.rawHeight, targetRaw: targetRaw)
                if reached {
                    finishTargetDrive(arrivedAt: targetRaw)
                    return
                }
            }

            notifyChange()
        }
    }
}
