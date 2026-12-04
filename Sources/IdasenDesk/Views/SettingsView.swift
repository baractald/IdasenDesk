import SwiftUI

/// 设置窗口：设备配对、预设编辑、全局快捷键录制、高度校准与开机自启。
struct SettingsView: View {
    @Bindable var store: DeskStore

    var body: some View {
        TabView {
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

            GeneralSettingsTab(store: store)
                .tabItem {
                    Label("通用", systemImage: "gearshape")
                }
        }
        .padding(16)
        .frame(width: 520, height: 460)
    }
}

// MARK: - 设备设置

private struct DeviceSettingsTab: View {
    @Bindable var store: DeskStore

    var body: some View {
        Form {
            Section("运行模式") {
                Toggle("Mock 模拟模式（无需实体桌即可调试 UI 与快捷键）", isOn: $store.isMockMode)
            }

            Section("当前连接") {
                HStack {
                    Text("状态")
                    Spacer()
                    Text(store.connectionState.displayText)
                        .foregroundStyle(.secondary)
                }

                if let savedName = store.savedDeviceName ?? store.connectedDeviceName {
                    HStack {
                        Text("已保存设备")
                        Spacer()
                        Text(savedName)
                            .foregroundStyle(.secondary)
                    }
                }

                HStack(spacing: 10) {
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
                        Button("重连已保存设备") {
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
            }

            Section("发现的设备") {
                if store.discoveredDesks.isEmpty {
                    Text(isScanning ? "正在搜索附近的 IKEA IDÅSEN 控制器…" : "点击「扫描升降桌」搜索附近设备。")
                        .foregroundStyle(.secondary)
                        .font(.callout)
                } else {
                    ForEach(store.discoveredDesks) { desk in
                        HStack {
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
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.green)
                            } else {
                                Button("连接") {
                                    store.connect(to: desk.id)
                                }
                            }
                        }
                    }
                }
            }

            Section("首次配对指引") {
                Text("长按桌下控制盒侧面的蓝牙小键约 2–3 秒，直到指示灯开始蓝灯闪烁，随后点击上方「扫描升降桌」并连接。连接后系统将弹出蓝牙配对确认框。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }

    private var isScanning: Bool {
        if case .scanning = store.connectionState { return true }
        return false
    }
}

// MARK: - 预设设置

private struct PresetsSettingsTab: View {
    @Bindable var store: DeskStore

    var body: some View {
        Form {
            Section("4 组自定义高度预设") {
                ForEach(store.presets) { preset in
                    PresetEditorRow(store: store, preset: preset)
                }
            }

            Section {
                Button("恢复默认预设高度") {
                    store.presets = DeskPreset.defaults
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

    init(store: DeskStore, preset: DeskPreset) {
        self.store = store
        self.preset = preset
        _name = ViewState(initialValue: preset.name)
        _heightCm = ViewState(initialValue: preset.heightCm)
    }

    var body: some View {
        HStack(spacing: 10) {
            Text("#\(preset.id)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 24, alignment: .leading)

            TextField("名称", text: $name)
                .textFieldStyle(.roundedBorder)
                .frame(width: 110)
                .onChange(of: name) { _, newValue in
                    store.updatePreset(id: preset.id, name: newValue, heightCm: heightCm)
                }

            Spacer()

            TextField("高度", value: $heightCm, format: .number.precision(.fractionLength(1)))
                .textFieldStyle(.roundedBorder)
                .multilineTextAlignment(.trailing)
                .frame(width: 72)
                .onChange(of: heightCm) { _, newValue in
                    store.updatePreset(id: preset.id, name: name, heightCm: newValue)
                }

            Stepper(
                "",
                value: $heightCm,
                in: store.minDisplayHeightCm...store.maxDisplayHeightCm,
                step: 0.5
            )
            .labelsHidden()
            .onChange(of: heightCm) { _, newValue in
                store.updatePreset(id: preset.id, name: name, heightCm: newValue)
            }

            Text("cm")
                .font(.caption)
                .foregroundStyle(.secondary)

            Button("设为当前") {
                store.saveCurrentHeightToPreset(id: preset.id)
                if let updated = store.presets.first(where: { $0.id == preset.id }) {
                    heightCm = updated.heightCm
                }
            }
            .disabled(store.currentHeightCm == nil)
        }
        .onChange(of: preset.heightCm) { _, newValue in
            if abs(heightCm - newValue) > 0.05 {
                heightCm = newValue
            }
        }
        .onChange(of: preset.name) { _, newValue in
            if name != newValue {
                name = newValue
            }
        }
    }
}

// MARK: - 快捷键设置

private struct HotkeysSettingsTab: View {
    @Bindable var store: DeskStore

    var body: some View {
        Form {
            Section("全局快捷键（无需辅助功能权限）") {
                ForEach(HotkeyAction.allCases) { action in
                    HStack {
                        Text(action.title)
                        Spacer()
                        ShortcutRecorderView(
                            binding: store.hotkeyBinding(for: action),
                            onChange: { binding in
                                store.setHotkeyBinding(binding, for: action)
                            },
                            onRecordingStateChange: { recording in
                                store.setHotkeyRecordingActive(recording)
                            }
                        )
                    }
                }
            }

            Section("说明") {
                Text("点击按钮后按下目标组合键（如 ⌃⌥1 或 ⌘⇧S）即可完成录制；按 Esc 取消，按 Delete 清除绑定。所有快捷键基于 Carbon RegisterEventHotKey，无需授予辅助功能权限。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - 通用设置

private struct GeneralSettingsTab: View {
    @Bindable var store: DeskStore

    var body: some View {
        Form {
            Section("显示") {
                Picker("高度单位", selection: $store.heightUnit) {
                    ForEach(HeightUnit.allCases, id: \.self) { unit in
                        Text(unit.displayName).tag(unit)
                    }
                }

                Picker("菜单栏显示", selection: $store.menuBarDisplayMode) {
                    ForEach(MenuBarDisplayMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
            }

            Section("高度校准偏移（±10.0 cm）") {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("偏移量")
                        Spacer()
                        Text(String(format: "%+.1f cm", store.calibrationOffsetCm))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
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
                            Text("连接设备后可实时比对桌面卷尺高度。")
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
            }

            Section("系统") {
                Toggle("登录时自动启动", isOn: Binding(
                    get: { store.launchAtLoginEnabled },
                    set: { store.setLaunchAtLogin($0) }
                ))

                if let error = store.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
    }
}
