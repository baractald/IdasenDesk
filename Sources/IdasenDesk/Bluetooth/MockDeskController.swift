import Foundation

/// 模拟升降桌控制器：用于无实体桌环境调试 UI、预设切换与全局快捷键。
@MainActor
final class MockDeskController: DeskController {
    private(set) var connectionState: DeskConnectionState = .connected("Desk Mock 1234")
    private(set) var movementState: DeskMovementState = .idle
    private(set) var currentRawHeight: UInt16? = 1100 // 73.0 cm
    private(set) var currentRawSpeed: Int16 = 0
    private(set) var discoveredDesks: [DiscoveredDesk] = [
        DiscoveredDesk(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000001234")!,
            name: "Desk Mock 1234",
            rssi: -48
        ),
        DiscoveredDesk(
            id: UUID(uuidString: "00000000-0000-0000-0000-000000005678")!,
            name: "Desk Studio 5678",
            rssi: -64
        )
    ]
    private(set) var connectedDeviceID: UUID? = UUID(uuidString: "00000000-0000-0000-0000-000000001234")!
    private(set) var connectedDeviceName: String? = "Desk Mock 1234"
    var onStateChange: (@MainActor () -> Void)?

    private var motionTask: Task<Void, Never>?
    private var scanTask: Task<Void, Never>?

    /// 约 3.8 cm/s，对应 380 raw/s，每 50ms 步进 19 raw（约 1.9 mm）。
    private let tickMilliseconds: UInt64 = 50
    private let stepPerTick: Int = 19

    func startScanning() {
        scanTask?.cancel()
        connectionState = .scanning
        notifyChange()
        scanTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(800))
            guard let self, !Task.isCancelled else { return }
            if let name = self.connectedDeviceName, self.connectedDeviceID != nil {
                self.connectionState = .connected(name)
            } else {
                self.connectionState = .disconnected
            }
            self.notifyChange()
        }
    }

    func stopScanning() {
        scanTask?.cancel()
        scanTask = nil
        if case .scanning = connectionState {
            if let name = connectedDeviceName, connectedDeviceID != nil {
                connectionState = .connected(name)
            } else {
                connectionState = .disconnected
            }
            notifyChange()
        }
    }

    func connect(to deviceID: UUID) {
        stop()
        scanTask?.cancel()
        let desk = discoveredDesks.first(where: { $0.id == deviceID })
            ?? DiscoveredDesk(id: deviceID, name: "Desk Mock", rssi: -50)
        connectedDeviceID = desk.id
        connectedDeviceName = desk.name
        connectionState = .connected(desk.name)
        if currentRawHeight == nil {
            currentRawHeight = 1100
        }
        notifyChange()
    }

    func reconnectSavedDevice(uuid: UUID) {
        connect(to: uuid)
    }

    func disconnect() {
        stop()
        scanTask?.cancel()
        connectedDeviceID = nil
        connectedDeviceName = nil
        connectionState = .disconnected
        notifyChange()
    }

    func moveTo(rawHeight targetRaw: UInt16) {
        guard connectionState.isConnected else { return }
        let clampedTarget = min(max(targetRaw, LinakConstants.minRawHeight), LinakConstants.maxRawHeight)
        cancelMotion()

        let startRaw = currentRawHeight ?? 1100
        if LinakProtocol.isWithinArrivalTolerance(currentRaw: startRaw, targetRaw: clampedTarget) {
            movementState = .idle
            currentRawSpeed = 0
            notifyChange()
            return
        }

        movementState = .movingToTarget(targetRaw: clampedTarget)
        notifyChange()

        motionTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                let current = Int(self.currentRawHeight ?? clampedTarget)
                let target = Int(clampedTarget)
                let delta = target - current

                if abs(delta) <= LinakConstants.arrivalToleranceRaw {
                    self.currentRawHeight = clampedTarget
                    self.currentRawSpeed = 0
                    self.movementState = .idle
                    self.notifyChange()
                    return
                }

                let step = delta > 0 ? min(self.stepPerTick, delta) : max(-self.stepPerTick, delta)
                let nextRaw = min(
                    max(current + step, Int(LinakConstants.minRawHeight)),
                    Int(LinakConstants.maxRawHeight)
                )
                self.currentRawHeight = UInt16(nextRaw)
                self.currentRawSpeed = step >= 0 ? 4000 : -4000
                self.notifyChange()

                try? await Task.sleep(for: .milliseconds(self.tickMilliseconds))
            }
        }
    }

    func startJogging(up: Bool) {
        guard connectionState.isConnected else { return }
        cancelMotion()

        movementState = up ? .joggingUp : .joggingDown
        notifyChange()

        motionTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                let current = Int(self.currentRawHeight ?? 1100)
                let next = current + (up ? self.stepPerTick : -self.stepPerTick)
                let clamped = min(
                    max(next, Int(LinakConstants.minRawHeight)),
                    Int(LinakConstants.maxRawHeight)
                )
                self.currentRawHeight = UInt16(clamped)
                self.currentRawSpeed = up ? 4000 : -4000
                self.notifyChange()

                if (up && clamped >= Int(LinakConstants.maxRawHeight))
                    || (!up && clamped <= Int(LinakConstants.minRawHeight)) {
                    self.currentRawSpeed = 0
                    self.movementState = .idle
                    self.notifyChange()
                    return
                }

                try? await Task.sleep(for: .milliseconds(self.tickMilliseconds))
            }
        }
    }

    func stop() {
        cancelMotion()
        currentRawSpeed = 0
        movementState = .idle
        notifyChange()
    }

    func handleSystemWake() {
        if let name = connectedDeviceName, connectedDeviceID != nil {
            connectionState = .connected(name)
            notifyChange()
        }
    }

    private func cancelMotion() {
        motionTask?.cancel()
        motionTask = nil
    }

    private func notifyChange() {
        onStateChange?()
    }
}
