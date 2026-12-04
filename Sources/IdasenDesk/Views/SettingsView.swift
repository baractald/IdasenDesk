import AppKit
import SwiftUI

/// 设置窗口：遵循 macOS System Settings Grouped Form 规范。
struct SettingsView: View {
    @Bindable var store: DeskStore

    var body: some View {
        TabView {
            GeneralSettingsTab(store: store)
                .tabItem {
                    Label("通用", systemImage: "gearshape")
                }

            DeviceSettingsTab(store: store)
                .tabItem {
                    Label("设备", systemImage: "antenna.radiowaves.left.and.right")
                }

            PresetsSettingsTab(store: store)
                .tabItem {
                    Label("预设", systemImage: "slider.horizontal.3")
                }

            HotkeysSettingsTab(store: store)
                .tabItem {
                    Label("快捷键", systemImage: "keyboard")
                }

            AboutSettingsTab()
                .tabItem {
                    Label("关于", systemImage: "info.circle")
                }
        }
        .frame(width: 540, height: 490)
    }
}

private struct SettingsIconBadge: View {
    let systemName: String
    let color: Color

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                .fill(color.gradient)
                .frame(width: 22, height: 22)

            Image(systemName: systemName)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(.white)
        }
    }
}

// MARK: - 设备设置

private struct DeviceSettingsTab: View {
    @Bindable var store: DeskStore

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $store.isMockMode) {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "cpu", color: .orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Mock 模拟模式")
                            Text("无需连接实体升降桌即可测试面板与全局快捷键")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("调试模式")
            }

            Section {
                LabeledContent {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(connectionStatusColor)
                            .frame(width: 7, height: 7)
                        Text(store.connectionState.displayText)
                            .foregroundStyle(.secondary)
                    }
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "dot.radiowaves.left.and.right", color: .blue)
                        Text("连接状态")
                    }
                }

                if let savedName = store.savedDeviceName ?? store.connectedDeviceName {
                    LabeledContent {
                        Text(savedName)
                            .foregroundStyle(.secondary)
                    } label: {
                        HStack(spacing: 10) {
                            SettingsIconBadge(systemName: "table.furniture.fill", color: .indigo)
                            Text("已绑定设备")
                        }
                    }
                }

                HStack(spacing: 8) {
                    if case .scanning = store.connectionState {
                        Button("停止扫描") {
                            store.stopScanning()
                        }
                    } else {
                        Button("扫描升降桌") {
                            store.startScanning()
                        }
                    }

                    if store.connectionState.isConnected {
                        Button("断开连接") {
                            store.disconnect()
                        }
                    } else if store.savedDeviceUUID != nil {
                        Button("重连设备") {
                            store.reconnectSavedDevice()
                        }
                    }

                    Spacer()

                    if store.savedDeviceUUID != nil && !store.isMockMode {
                        Button("清除配对记录", role: .destructive) {
                            store.forgetSavedDevice()
                        }
                    }
                }
            } header: {
                Text("设备连接")
            }

            Section {
                if store.discoveredDesks.isEmpty {
                    HStack(spacing: 8) {
                        if isScanning {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(isScanning ? "正在搜索附近的 IKEA IDÅSEN 控制器…" : "点击上方「扫描升降桌」搜索附近设备。")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    ForEach(store.discoveredDesks) { desk in
                        HStack(spacing: 10) {
                            SettingsIconBadge(systemName: "antenna.radiowaves.left.and.right", color: .teal)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(desk.name)
                                    .font(.body.weight(.medium))
                                Text("信号强度 \(desk.rssi) dBm")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if store.connectedDeviceID == desk.id && store.connectionState.isConnected {
                                Text("已连接")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.green)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.green.opacity(0.12), in: Capsule())
                            } else {
                                Button("连接") {
                                    store.connect(to: desk.id)
                                }
                            }
                        }
                    }
                }
            } header: {
                Text("附近的设备")
            } footer: {
                Text("首次配对：长按桌下控制盒侧面的蓝牙按键 2–3 秒至蓝灯闪烁，\n点击上方「扫描升降桌」并连接，在系统弹窗中确认配对即可。")
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
    }

    private var isScanning: Bool {
        if case .scanning = store.connectionState { return true }
        return false
    }

    private var connectionStatusColor: Color {
        switch store.connectionState {
        case .connected: return .green
        case .scanning, .connecting: return .orange
        case .disconnected: return .secondary
        case .bluetoothUnavailable: return .red
        }
    }
}

// MARK: - 预设设置

private struct PresetsSettingsTab: View {
    @Bindable var store: DeskStore

    var body: some View {
        Form {
            Section {
                ForEach(store.presets) { preset in
                    PresetEditorRow(store: store, preset: preset)
                }
            } header: {
                Text("高度预设（共 4 组）")
            } footer: {
                Text("可设置范围：\(String(format: "%.1f", store.minDisplayHeightCm)) – \(String(format: "%.1f", store.maxDisplayHeightCm)) cm（受升降桌机械行程限制）。\n预设 #1 与 #2 用于「坐 / 站智能切换」；也可在菜单栏面板中右键预设卡片快速保存当前高度。")
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section {
                HStack {
                    Spacer()
                    Button("恢复默认预设高度") {
                        store.presets = DeskPreset.defaults
                    }
                    Spacer()
                }
            }
        }
        .formStyle(.grouped)
    }
}

private struct PresetEditorRow: View {
    @Bindable var store: DeskStore
    let preset: DeskPreset

    @ViewState private var name: String
    @ViewState private var heightCm: Double
    @ViewState private var heightText: String
    @ViewState private var validationWarning: String?

    init(store: DeskStore, preset: DeskPreset) {
        self.store = store
        self.preset = preset
        _name = ViewState(initialValue: preset.name)
        _heightCm = ViewState(initialValue: preset.heightCm)
        _heightText = ViewState(initialValue: String(format: "%.1f", preset.heightCm))
        _validationWarning = ViewState(initialValue: nil)
    }

    private var badgeIcon: String {
        switch preset.id {
        case 1: return "chair.lounge.fill"
        case 2: return "figure.stand"
        default: return "bookmark.fill"
        }
    }

    private var badgeColor: Color {
        switch preset.id {
        case 1: return .blue
        case 2: return .green
        default: return .purple
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 10) {
                SettingsIconBadge(systemName: badgeIcon, color: badgeColor)

                TextField("名称", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 112)
                    .onChange(of: name) { _, newValue in
                        store.updatePreset(id: preset.id, name: newValue, heightCm: heightCm)
                    }

                Spacer()

                TextField("高度", text: $heightText)
                    .textFieldStyle(.roundedBorder)
                    .multilineTextAlignment(.trailing)
                    .monospacedDigit()
                    .frame(width: 68)
                    .overlay(
                        RoundedRectangle(cornerRadius: 5, style: .continuous)
                            .strokeBorder(validationWarning == nil ? Color.clear : Color.orange, lineWidth: 1.2)
                    )
                    .onChange(of: heightText) { _, newText in
                        handleHeightTextChange(newText)
                    }
                    .onSubmit {
                        normalizeHeightInput()
                    }

                Stepper(
                    "",
                    value: Binding(
                        get: { heightCm },
                        set: { newValue in
                            let clamped = min(max(newValue, store.minDisplayHeightCm), store.maxDisplayHeightCm)
                            heightCm = (clamped * 10.0).rounded() / 10.0
                            heightText = String(format: "%.1f", heightCm)
                            validationWarning = nil
                            store.updatePreset(id: preset.id, name: name, heightCm: heightCm)
                        }
                    ),
                    in: store.minDisplayHeightCm...store.maxDisplayHeightCm,
                    step: 0.5
                )
                .labelsHidden()

                Text("cm")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(width: 20, alignment: .leading)

                Button("设为当前") {
                    store.saveCurrentHeightToPreset(id: preset.id)
                    if let updated = store.presets.first(where: { $0.id == preset.id }) {
                        heightCm = updated.heightCm
                        heightText = String(format: "%.1f", updated.heightCm)
                        validationWarning = nil
                    }
                }
                .disabled(store.currentHeightCm == nil)
            }

            if let warning = validationWarning {
                HStack(spacing: 5) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption2)
                        .foregroundStyle(.orange)
                    Text(warning)
                        .font(.caption)
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.leading, 32)
            }
        }
        .onChange(of: preset.heightCm) { _, newValue in
            if abs(heightCm - newValue) > 0.05 {
                heightCm = newValue
                heightText = String(format: "%.1f", newValue)
                validationWarning = nil
            }
        }
        .onChange(of: preset.name) { _, newValue in
            if name != newValue {
                name = newValue
            }
        }
    }

    private func handleHeightTextChange(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let parsed = Double(trimmed) else {
            validationWarning = "请输入有效数字（\(String(format: "%.1f", store.minDisplayHeightCm)) – \(String(format: "%.1f", store.maxDisplayHeightCm)) cm）"
            return
        }

        switch store.validatePresetHeight(cm: parsed) {
        case .valid(let validCm):
            heightCm = validCm
            validationWarning = nil
            store.updatePreset(id: preset.id, name: name, heightCm: validCm)
        case .belowMinimum(let minCm):
            heightCm = minCm
            validationWarning = "低于升降桌最低极限 \(String(format: "%.1f", minCm)) cm，已限制为最低高度"
            store.updatePreset(id: preset.id, name: name, heightCm: minCm)
        case .aboveMaximum(let maxCm):
            heightCm = maxCm
            validationWarning = "超过升降桌最高极限 \(String(format: "%.1f", maxCm)) cm，已限制为最高高度"
            store.updatePreset(id: preset.id, name: name, heightCm: maxCm)
        }
    }

    private func normalizeHeightInput() {
        heightText = String(format: "%.1f", heightCm)
        validationWarning = nil
    }
}

// MARK: - 快捷键设置

private struct HotkeysSettingsTab: View {
    @Bindable var store: DeskStore

    var body: some View {
        Form {
            Section {
                ForEach(HotkeyAction.allCases) { action in
                    LabeledContent {
                        ShortcutRecorderView(
                            binding: store.hotkeyBinding(for: action),
                            onChange: { binding in
                                store.setHotkeyBinding(binding, for: action)
                            },
                            onRecordingStateChange: { recording in
                                store.setHotkeyRecordingActive(recording)
                            }
                        )
                    } label: {
                        HStack(spacing: 10) {
                            SettingsIconBadge(systemName: iconName(for: action), color: iconColor(for: action))
                            Text(action.title)
                        }
                    }
                }
            } header: {
                Text("全局快捷键")
            } footer: {
                Text("点击录制按钮后按下组合键（推荐 ⌃⌥⌘↑ / ⌃⌥⌘↓），按 Esc 取消、按 Delete 清除。\n使用 macOS 原生系统热键接口，无需授予「辅助功能」权限。")
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
    }

    private func iconName(for action: HotkeyAction) -> String {
        switch action {
        case .preset1: return "chair.lounge.fill"
        case .preset2: return "figure.stand"
        case .preset3, .preset4: return "bookmark.fill"
        case .toggleSitStand: return "arrow.triangle.2.circlepath"
        case .stop: return "stop.fill"
        }
    }

    private func iconColor(for action: HotkeyAction) -> Color {
        switch action {
        case .preset1: return .blue
        case .preset2: return .green
        case .preset3, .preset4: return .purple
        case .toggleSitStand: return .indigo
        case .stop: return .red
        }
    }
}

// MARK: - 通用设置

private struct GeneralSettingsTab: View {
    @Bindable var store: DeskStore

    var body: some View {
        Form {
            Section {
                Picker(selection: $store.heightUnit) {
                    ForEach(HeightUnit.allCases, id: \.self) { unit in
                        Text(unit.displayName).tag(unit)
                    }
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "ruler", color: .blue)
                        Text("高度单位")
                    }
                }

                Picker(selection: $store.menuBarDisplayMode) {
                    ForEach(MenuBarDisplayMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "menubar.rectangle", color: .teal)
                        Text("菜单栏显示")
                    }
                }
            } header: {
                Text("显示")
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent {
                        Text(String(format: "%+.1f cm", store.calibrationOffsetCm))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    } label: {
                        HStack(spacing: 10) {
                            SettingsIconBadge(systemName: "dial.medium", color: .indigo)
                            Text("校准偏移量")
                        }
                    }

                    Slider(
                        value: $store.calibrationOffsetCm,
                        in: LinakConstants.calibrationOffsetRange,
                        step: 0.1
                    )

                    HStack {
                        if let currentCm = store.currentHeightCm {
                            Text("当前显示高度：\(store.formatHeight(cm: currentCm))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("连接设备后可实时比对桌面卷尺实测高度。")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("重置为 0") {
                            store.calibrationOffsetCm = 0.0
                        }
                        .disabled(store.calibrationOffsetCm == 0.0)
                    }
                }
            } header: {
                Text("桌面厚度校准（±10.0 cm）")
            }

            Section {
                Toggle(isOn: Binding(
                    get: { store.launchAtLoginEnabled },
                    set: { store.setLaunchAtLogin($0) }
                )) {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "power.circle.fill", color: .green)
                        Text("登录时自动启动")
                    }
                }

                if let error = store.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            } header: {
                Text("系统")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - 关于

private struct AboutSettingsTab: View {
    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.2"
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 8) {
                    Image(nsImage: NSApplication.shared.applicationIconImage)
                        .resizable()
                        .interpolation(.high)
                        .frame(width: 64, height: 64)
                        .shadow(color: .black.opacity(0.18), radius: 6, y: 3)

                    Text("IdasenDesk")
                        .font(.system(size: 18, weight: .semibold, design: .rounded))

                    Text("版本 \(appVersion)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)

                    HStack(spacing: 4) {
                        Text("Made with")
                        Image(systemName: "heart.fill")
                            .foregroundStyle(.pink)
                        Text("by oneman.work")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section {
                LabeledContent {
                    Link("idasendesk.oneman.work", destination: URL(string: "https://idasendesk.oneman.work")!)
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "globe", color: .blue)
                        Text("产品主页")
                    }
                }

                LabeledContent {
                    Link("oneman.work", destination: URL(string: "https://oneman.work")!)
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "sparkles", color: .indigo)
                        Text("品牌")
                    }
                }

                LabeledContent {
                    Text("GNU GPL v3.0")
                        .foregroundStyle(.secondary)
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "doc.text", color: .gray)
                        Text("开源协议")
                    }
                }
            } header: {
                Text("项目信息")
            }

            Section {
                HStack(spacing: 10) {
                    SettingsIconBadge(systemName: "heart.fill", color: .pink)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("喜欢 IdasenDesk？")
                            .font(.body.weight(.medium))
                        Text("如果它提升了你的日常办公体验，欢迎请作者喝杯咖啡")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer()

                    Link(destination: URL(string: "https://buymeacoffee.com/onemanwork")!) {
                        HStack(spacing: 5) {
                            Image(systemName: "cup.and.saucer.fill")
                            Text("Buy Me a Coffee")
                            Image(systemName: "heart.fill")
                                .font(.caption2)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.pink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.pink.opacity(0.12), in: Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(Color.pink.opacity(0.28), lineWidth: 0.75)
                        )
                    }
                }
                .padding(.vertical, 2)
            } header: {
                Text("支持与赞助")
            } footer: {
                Text("© 2026 oneman.work · Powered by Swift & SwiftUI")
            }
        }
        .formStyle(.grouped)
    }
}
