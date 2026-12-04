import Foundation

/// 蓝牙不可用原因（便于多语言即时本地化）。
enum BluetoothUnavailableReason: Equatable, Sendable {
    case poweredOff
    case unauthorized
    case unsupported
    case resetting
    case unknown
}

/// 安全中止原因（便于多语言即时本地化）。
enum SafetyAbortReason: Equatable, Sendable {
    case obstructedOrManualIntervention
    case timeout
}

/// 蓝牙连接状态。
enum DeskConnectionState: Equatable, Sendable {
    case bluetoothUnavailable(BluetoothUnavailableReason)
    case disconnected
    case scanning
    case connecting(String)
    case connected(String)

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }
}

/// 升降运动状态。
enum DeskMovementState: Equatable, Sendable {
    case idle
    case movingToTarget(targetRaw: UInt16)
    case joggingUp
    case joggingDown
    case abortedSafety(SafetyAbortReason)

    var isMoving: Bool {
        switch self {
        case .movingToTarget, .joggingUp, .joggingDown:
            return true
        case .idle, .abortedSafety:
            return false
        }
    }
}

/// 扫描发现的蓝牙升降桌设备摘要。
struct DiscoveredDesk: Identifiable, Equatable, Sendable {
    let id: UUID
    let name: String
    let rssi: Int
}

/// 桌腿控制抽象（统一真实 CoreBluetooth 与 Mock 模拟实现）。
@MainActor
protocol DeskController: AnyObject {
    var connectionState: DeskConnectionState { get }
    var movementState: DeskMovementState { get }
    var currentRawHeight: UInt16? { get }
    var currentRawSpeed: Int16 { get }
    var discoveredDesks: [DiscoveredDesk] { get }
    var connectedDeviceID: UUID? { get }
    var connectedDeviceName: String? { get }
    var onStateChange: (@MainActor () -> Void)? { get set }

    func startScanning()
    func stopScanning()
    func connect(to deviceID: UUID)
    func reconnectSavedDevice(uuid: UUID)
    func disconnect()
    func moveTo(rawHeight: UInt16)
    func startJogging(up: Bool)
    func stop()
    func handleSystemWake()
}
