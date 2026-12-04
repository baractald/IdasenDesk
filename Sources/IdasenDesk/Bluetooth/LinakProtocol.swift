@preconcurrency import CoreBluetooth
import Foundation

/// LINAK DPG1C / IKEA IDÅSEN BLE GATT UUID 常量。
enum LinakUUID {
    nonisolated(unsafe) static let controlService = CBUUID(string: "99fa0001-338a-1024-8a49-009c0215f78a")
    nonisolated(unsafe) static let controlCharacteristic = CBUUID(string: "99fa0002-338a-1024-8a49-009c0215f78a")

    nonisolated(unsafe) static let dpgService = CBUUID(string: "99fa0010-338a-1024-8a49-009c0215f78a")
    nonisolated(unsafe) static let dpgCharacteristic = CBUUID(string: "99fa0011-338a-1024-8a49-009c0215f78a")

    nonisolated(unsafe) static let positionService = CBUUID(string: "99fa0020-338a-1024-8a49-009c0215f78a")
    nonisolated(unsafe) static let positionCharacteristic = CBUUID(string: "99fa0021-338a-1024-8a49-009c0215f78a")

    nonisolated(unsafe) static let referenceInputService = CBUUID(string: "99fa0030-338a-1024-8a49-009c0215f78a")
    nonisolated(unsafe) static let referenceInputCharacteristic = CBUUID(string: "99fa0031-338a-1024-8a49-009c0215f78a")

    nonisolated(unsafe) static let scanServiceUUIDs: [CBUUID] = [controlService, dpgService]
    nonisolated(unsafe) static let allServiceUUIDs: [CBUUID] = [
        controlService,
        dpgService,
        positionService,
        referenceInputService
    ]
}

/// LINAK 控制指令字节载荷（小端序）。
enum LinakCommand {
    static let moveUp = Data([0x47, 0x00])
    static let moveDown = Data([0x46, 0x00])
    static let stop = Data([0xFF, 0x00])
    static let wakeup = Data([0xFE, 0x00])
    static let referenceStop = Data([0x01, 0x80])

    /// 构造写入 `99fa0031` 的目标高度 2 字节小端载荷（自动钳位在合法行程范围内）。
    static func referenceHeightPayload(rawHeight: UInt16) -> Data {
        let clamped = min(max(rawHeight, LinakConstants.minRawHeight), LinakConstants.maxRawHeight)
        var le = clamped.littleEndian
        return Data(bytes: &le, count: MemoryLayout<UInt16>.size)
    }
}

/// LINAK 高度换算与看门狗安全参数。
enum LinakConstants {
    static let baseHeightCm: Double = 62.0
    static let baseHeightMm: Double = 620.0
    static let minRawHeight: UInt16 = 0
    static let maxRawHeight: UInt16 = 6500
    static let calibrationOffsetRange: ClosedRange<Double> = -10.0...10.0
    static let arrivalToleranceRaw: Int = 20 // ±2 mm
    static let commandFallbackArrivalLeadRaw: Int = 35 // 3.5 mm 惯性提前停机余量
    static let watchdogIntervalMilliseconds: Int = 200
    static let stallThresholdCycles: Int = 3
    static let startupGraceCycles: Int = 2
    static let referenceFallbackTicks: Int = 4 // ~800ms 未启动则回退到 99fa0002 闭环控制
    static let motionHeightDeltaThresholdRaw: Int = 3 // 0.3 mm 高度变化视为有效移动
    static let oppositeDirectionAbortCycles: Int = 2
    static let cmPerInch: Double = 2.54
}

/// 升降运动方向。
enum MovementDirection: Equatable, Sendable {
    case up
    case down
    case idle
}

/// 从特征值 `99fa0021` 解码出的实时位置与速度样本。
struct DeskPositionSample: Equatable, Sendable {
    let rawHeight: UInt16
    let rawSpeed: Int16

    var direction: MovementDirection {
        if rawSpeed > 0 { return .up }
        if rawSpeed < 0 { return .down }
        return .idle
    }

    /// 解码 4 字节小端序位置/速度数据（支持 `Data` slice）。
    static func decode(_ data: Data) -> DeskPositionSample? {
        guard data.count >= 4 else { return nil }
        let base = data.startIndex
        let b0 = UInt16(data[base])
        let b1 = UInt16(data[base + 1])
        let rawHeight = b0 | (b1 << 8)

        let s0 = UInt16(data[base + 2])
        let s1 = UInt16(data[base + 3])
        let rawSpeed = Int16(bitPattern: s0 | (s1 << 8))

        return DeskPositionSample(rawHeight: rawHeight, rawSpeed: rawSpeed)
    }
}

/// 协议数值换算与设备广播识别工具。
enum LinakProtocol {
    static func rawToMm(_ rawHeight: UInt16) -> Double {
        LinakConstants.baseHeightMm + Double(rawHeight) / 10.0
    }

    static func rawToCm(_ rawHeight: UInt16, calibrationOffsetCm: Double = 0.0) -> Double {
        LinakConstants.baseHeightCm + Double(rawHeight) / 100.0 + clampCalibration(calibrationOffsetCm)
    }

    static func cmToRaw(_ targetCm: Double, calibrationOffsetCm: Double = 0.0) -> UInt16 {
        let mechanicalCm = targetCm - clampCalibration(calibrationOffsetCm)
        let scaled = ((mechanicalCm - LinakConstants.baseHeightCm) * 100.0).rounded()
        let clamped = min(max(scaled, Double(LinakConstants.minRawHeight)), Double(LinakConstants.maxRawHeight))
        return UInt16(clamped)
    }

    static func clampCalibration(_ offsetCm: Double) -> Double {
        min(
            max(offsetCm, LinakConstants.calibrationOffsetRange.lowerBound),
            LinakConstants.calibrationOffsetRange.upperBound
        )
    }

    static func cmToInches(_ cm: Double) -> Double {
        cm / LinakConstants.cmPerInch
    }

    static func inchesToCm(_ inches: Double) -> Double {
        inches * LinakConstants.cmPerInch
    }

    static func isWithinArrivalTolerance(
        currentRaw: UInt16,
        targetRaw: UInt16,
        toleranceRaw: Int = LinakConstants.arrivalToleranceRaw
    ) -> Bool {
        abs(Int(currentRaw) - Int(targetRaw)) <= toleranceRaw
    }

    /// 结合 Service UUID 与本地名称前缀识别 IKEA IDÅSEN 桌腿广播。
    static func matchesDeskAdvertisement(name: String?, serviceUUIDs: [CBUUID]?) -> Bool {
        if let serviceUUIDs {
            let scanSet = Set(LinakUUID.scanServiceUUIDs + [LinakUUID.positionService, LinakUUID.referenceInputService])
            if serviceUUIDs.contains(where: { scanSet.contains($0) }) {
                return true
            }
        }
        if let trimmed = name?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty {
            let lower = trimmed.lowercased()
            if lower.hasPrefix("desk") || lower.contains("idasen") {
                return true
            }
        }
        return false
    }
}

/// 看门狗单周期评估结果。
enum DriveTickOutcome: Equatable, Sendable {
    case continueDriving
    case arrived
    case abortedObstructedOrInterrupted
}

/// 目标高度闭环驱动状态机：检测到位、遇阻停机与人工拨片反向介入。
struct TargetDriveMonitor: Sendable {
    let targetRaw: UInt16
    private(set) var toleranceRaw: Int
    let stallThreshold: Int
    let startupGraceCycles: Int
    let oppositeDirectionThreshold: Int

    private(set) var initialDirection: MovementDirection
    private(set) var lastRawHeight: UInt16?
    private(set) var hasObservedMotion: Bool = false
    private(set) var consecutiveZeroSpeedTicks: Int = 0
    private(set) var startupZeroTicks: Int = 0
    private(set) var consecutiveOppositeTicks: Int = 0

    init(
        targetRaw: UInt16,
        startRaw: UInt16? = nil,
        toleranceRaw: Int = LinakConstants.arrivalToleranceRaw,
        stallThreshold: Int = LinakConstants.stallThresholdCycles,
        startupGraceCycles: Int = LinakConstants.startupGraceCycles,
        oppositeDirectionThreshold: Int = LinakConstants.oppositeDirectionAbortCycles
    ) {
        let clampedTarget = min(max(targetRaw, LinakConstants.minRawHeight), LinakConstants.maxRawHeight)
        self.targetRaw = clampedTarget
        self.toleranceRaw = toleranceRaw
        self.stallThreshold = max(1, stallThreshold)
        self.startupGraceCycles = max(0, startupGraceCycles)
        self.oppositeDirectionThreshold = max(1, oppositeDirectionThreshold)
        self.lastRawHeight = startRaw
        if let startRaw {
            self.initialDirection = Self.direction(from: startRaw, to: clampedTarget)
        } else {
            self.initialDirection = .idle
        }
    }

    mutating func resetForFallback(startRaw: UInt16, toleranceRaw: Int) {
        self.toleranceRaw = toleranceRaw
        self.initialDirection = Self.direction(from: startRaw, to: targetRaw)
        self.lastRawHeight = startRaw
        self.hasObservedMotion = false
        self.consecutiveZeroSpeedTicks = 0
        self.startupZeroTicks = 0
        self.consecutiveOppositeTicks = 0
    }

    func hasReachedOrCrossedTarget(rawHeight: UInt16) -> Bool {
        if LinakProtocol.isWithinArrivalTolerance(
            currentRaw: rawHeight,
            targetRaw: targetRaw,
            toleranceRaw: toleranceRaw
        ) {
            return true
        }
        switch initialDirection {
        case .up:
            return Int(rawHeight) >= Int(targetRaw) - toleranceRaw
        case .down:
            return Int(rawHeight) <= Int(targetRaw) + toleranceRaw
        case .idle:
            return false
        }
    }

    mutating func evaluateTick(sample: DeskPositionSample) -> DriveTickOutcome {
        if initialDirection == .idle {
            initialDirection = Self.direction(from: sample.rawHeight, to: targetRaw)
        }

        if hasReachedOrCrossedTarget(rawHeight: sample.rawHeight) {
            lastRawHeight = sample.rawHeight
            return .arrived
        }

        let desiredDirection: MovementDirection = initialDirection != .idle
            ? initialDirection
            : Self.direction(from: sample.rawHeight, to: targetRaw)

        let progressedTowardTarget: Bool
        if let prev = lastRawHeight {
            switch desiredDirection {
            case .up:
                progressedTowardTarget = Int(sample.rawHeight) - Int(prev) >= LinakConstants.motionHeightDeltaThresholdRaw
            case .down:
                progressedTowardTarget = Int(prev) - Int(sample.rawHeight) >= LinakConstants.motionHeightDeltaThresholdRaw
            case .idle:
                progressedTowardTarget = false
            }
        } else {
            progressedTowardTarget = false
        }

        defer { lastRawHeight = sample.rawHeight }

        if sample.rawSpeed == 0 && !progressedTowardTarget {
            if hasObservedMotion {
                consecutiveZeroSpeedTicks += 1
                if consecutiveZeroSpeedTicks >= stallThreshold {
                    return .abortedObstructedOrInterrupted
                }
            } else {
                startupZeroTicks += 1
                if startupZeroTicks >= startupGraceCycles + stallThreshold {
                    return .abortedObstructedOrInterrupted
                }
            }
            consecutiveOppositeTicks = 0
            return .continueDriving
        }

        hasObservedMotion = true
        consecutiveZeroSpeedTicks = 0

        if sample.rawSpeed != 0 && sample.direction != desiredDirection {
            consecutiveOppositeTicks += 1
            if consecutiveOppositeTicks >= oppositeDirectionThreshold {
                return .abortedObstructedOrInterrupted
            }
        } else {
            consecutiveOppositeTicks = 0
        }

        return .continueDriving
    }

    private static func direction(from currentRaw: UInt16, to targetRaw: UInt16) -> MovementDirection {
        if currentRaw < targetRaw { return .up }
        if currentRaw > targetRaw { return .down }
        return .idle
    }
}
