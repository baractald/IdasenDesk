import Foundation

/// 高度显示单位。
enum HeightUnit: String, CaseIterable, Codable, Sendable {
    case cm
    case inch

    var symbol: String {
        switch self {
        case .cm: return "cm"
        case .inch: return "in"
        }
    }

    var displayName: String {
        switch self {
        case .cm: return "厘米 (cm)"
        case .inch: return "英寸 (inch)"
        }
    }
}

/// 菜单栏状态文字显示模式。
enum MenuBarDisplayMode: String, CaseIterable, Codable, Sendable {
    case iconAndHeight
    case iconOnly

    var displayName: String {
        switch self {
        case .iconAndHeight: return "图标 + 实时高度"
        case .iconOnly: return "仅显示图标"
        }
    }
}

/// 高度预设（固定 4 组：1 = 坐姿，2 = 站姿，3/4 = 自定义）。
struct DeskPreset: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    var name: String
    var heightCm: Double

    static let defaults: [DeskPreset] = [
        DeskPreset(id: 1, name: "坐姿", heightCm: 73.0),
        DeskPreset(id: 2, name: "站姿", heightCm: 110.0),
        DeskPreset(id: 3, name: "预设 3", heightCm: 85.0),
        DeskPreset(id: 4, name: "预设 4", heightCm: 100.0)
    ]

    var hotkeyAction: HotkeyAction? {
        switch id {
        case 1: return .preset1
        case 2: return .preset2
        case 3: return .preset3
        case 4: return .preset4
        default: return nil
        }
    }
}

/// 全局快捷键动作枚举。
enum HotkeyAction: String, CaseIterable, Codable, Identifiable, Sendable {
    case preset1
    case preset2
    case preset3
    case preset4
    case toggleSitStand
    case stop

    var id: String { rawValue }

    var carbonID: UInt32 {
        switch self {
        case .preset1: return 1
        case .preset2: return 2
        case .preset3: return 3
        case .preset4: return 4
        case .toggleSitStand: return 5
        case .stop: return 6
        }
    }

    static func from(carbonID: UInt32) -> HotkeyAction? {
        allCases.first { $0.carbonID == carbonID }
    }

    var title: String {
        switch self {
        case .preset1: return "预设 1（坐姿）"
        case .preset2: return "预设 2（站姿）"
        case .preset3: return "预设 3"
        case .preset4: return "预设 4"
        case .toggleSitStand: return "坐 / 站智能切换"
        case .stop: return "紧急停止"
        }
    }
}

/// 已录制的全局快捷键绑定。
struct HotkeyBinding: Codable, Equatable, Sendable {
    let keyCode: UInt32
    let carbonModifiers: UInt32
    let displayString: String
}
