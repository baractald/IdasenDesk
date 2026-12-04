import Carbon.HIToolbox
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
}

/// 菜单栏状态文字显示模式。
enum MenuBarDisplayMode: String, CaseIterable, Codable, Sendable {
    case iconAndHeight
    case iconOnly
}

/// 高度预设（固定 4 组：1 = 坐姿，2 = 站姿，3/4 = 自定义）。
struct DeskPreset: Identifiable, Codable, Equatable, Sendable {
    let id: Int
    var name: String
    var heightCm: Double

    static let defaults: [DeskPreset] = defaults(for: L10n(language: .en))

    static func defaults(for l10n: L10n) -> [DeskPreset] {
        [
            DeskPreset(id: 1, name: l10n.defaultPresetName(id: 1), heightCm: 73.0),
            DeskPreset(id: 2, name: l10n.defaultPresetName(id: 2), heightCm: 110.0),
            DeskPreset(id: 3, name: l10n.defaultPresetName(id: 3), heightCm: 85.0),
            DeskPreset(id: 4, name: l10n.defaultPresetName(id: 4), heightCm: 100.0)
        ]
    }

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
}

/// 已录制的全局快捷键绑定。
struct HotkeyBinding: Codable, Equatable, Sendable {
    let keyCode: UInt32
    let carbonModifiers: UInt32
    let displayString: String

    /// 出厂自带默认全局快捷键（⌃⌥⌘ 组合，极低冲突）：
    /// - 预设 1（坐姿）：⌃⌥⌘↓
    /// - 预设 2（站姿）：⌃⌥⌘↑
    /// - 坐/站智能切换：⌃⌥⌘D
    /// - 紧急停止：⌃⌥⌘S
    static let defaultBindings: [HotkeyAction: HotkeyBinding] = {
        let mods = UInt32(controlKey | optionKey | cmdKey)
        return [
            .preset1: HotkeyBinding(keyCode: UInt32(kVK_DownArrow), carbonModifiers: mods, displayString: "⌃⌥⌘↓"),
            .preset2: HotkeyBinding(keyCode: UInt32(kVK_UpArrow), carbonModifiers: mods, displayString: "⌃⌥⌘↑"),
            .toggleSitStand: HotkeyBinding(keyCode: UInt32(kVK_ANSI_D), carbonModifiers: mods, displayString: "⌃⌥⌘D"),
            .stop: HotkeyBinding(keyCode: UInt32(kVK_ANSI_S), carbonModifiers: mods, displayString: "⌃⌥⌘S")
        ]
    }()
}
