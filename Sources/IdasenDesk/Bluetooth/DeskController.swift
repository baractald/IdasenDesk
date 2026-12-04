import Foundation

/// 蓝牙连接状态。
enum DeskConnectionState: Equatable, Sendable {
    case bluetoothUnavailable(String)
    case disconnected
    case scanning
    case connecting(String)
    case connected(String)

    var isConnected: Bool {
        if case .connected = self { return true }
        return false
    }

    var displayText: String {
        switch self {
        case .bluetoothUnavailable(let reason):
            return "蓝牙不可用：\(reason)"
        case .disconnected:
            return "未连接"
        case .scanning:
            return "正在扫描设备…"
        case .connecting(let name):
            return "正在连接 \(name)…"
        case .connected(let name):
            return "已连接 \(name)"
        }
    }
}

/// 升降运动状态。
enum DeskMovementState: Equatable, Sendable {
    case idle
    case movingToTarget(targetRaw: UInt16)
    case joggingUp
    case joggingDown
    case abortedSafety(String)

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
