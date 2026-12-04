import AppKit
import SwiftUI

/// 设置窗口：遵循 macOS System Settings Grouped Form 规范，支持 4 国语言即时切换。
struct SettingsView: View {
    @Bindable var store: DeskStore

    private var l10n: L10n { store.l10n }

    var body: some View {
        TabView {
            GeneralSettingsTab(store: store)
                .tabItem {
                    Label(l10n.tabGeneral, systemImage: "gearshape")
                }

            DeviceSettingsTab(store: store)
                .tabItem {
                    Label(l10n.tabDevice, systemImage: "antenna.radiowaves.left.and.right")
                }

            PresetsSettingsTab(store: store)
                .tabItem {
                    Label(l10n.tabPresets, systemImage: "slider.horizontal.3")
                }

            HotkeysSettingsTab(store: store)
                .tabItem {
                    Label(l10n.tabShortcuts, systemImage: "keyboard")
                }

            AboutSettingsTab(l10n: l10n)
                .tabItem {
                    Label(l10n.tabAbout, systemImage: "info.circle")
                }
        }
        .frame(width: 550, height: 500)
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

// MARK: - 通用设置

private struct GeneralSettingsTab: View {
    @Bindable var store: DeskStore

    private var l10n: L10n { store.l10n }

    var body: some View {
        Form {
            Section {
                Picker(selection: $store.appLanguage) {
                    ForEach(AppLanguage.allCases) { lang in
                        Text(lang.optionTitle(in: l10n)).tag(lang)
                    }
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "globe", color: .indigo)
                        Text(l10n.labelLanguage)
                    }
                }

                Picker(selection: $store.heightUnit) {
                    ForEach(HeightUnit.allCases, id: \.self) { unit in
                        Text(l10n.heightUnitName(unit)).tag(unit)
                    }
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "ruler", color: .blue)
                        Text(l10n.labelHeightUnit)
                    }
                }

                Picker(selection: $store.menuBarDisplayMode) {
                    ForEach(MenuBarDisplayMode.allCases, id: \.self) { mode in
                        Text(l10n.menuBarModeName(mode)).tag(mode)
                    }
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "menubar.rectangle", color: .teal)
                        Text(l10n.labelMenuBarDisplay)
                    }
                }
            } header: {
                Text(l10n.sectionDisplay)
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    LabeledContent {
                        Text(String(format: "%+.1f cm", store.calibrationOffsetCm))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    } label: {
                        HStack(spacing: 10) {
                            SettingsIconBadge(systemName: "dial.medium", color: .purple)
                            Text(l10n.labelCalibrationOffset)
                        }
                    }

                    Slider(
                        value: $store.calibrationOffsetCm,
                        in: LinakConstants.calibrationOffsetRange,
                        step: 0.1
                    )

                    HStack {
                        if let currentCm = store.currentHeightCm {
                            Text(l10n.currentDisplayedHeight(store.formatHeight(cm: currentCm)))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Text(l10n.calibrationConnectHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Button(l10n.buttonResetZero) {
                            store.calibrationOffsetCm = 0.0
                        }
                        .disabled(store.calibrationOffsetCm == 0.0)
                    }
                }
            } header: {
                Text(l10n.sectionCalibration)
            }

            Section {
                Toggle(isOn: Binding(
                    get: { store.launchAtLoginEnabled },
                    set: { store.setLaunchAtLogin($0) }
                )) {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "power.circle.fill", color: .green)
                        Text(l10n.toggleLaunchAtLogin)
                    }
                }

                if let error = store.launchAtLoginError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } header: {
                Text(l10n.sectionSystem)
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - 设备设置

private struct DeviceSettingsTab: View {
    @Bindable var store: DeskStore

    private var l10n: L10n { store.l10n }

    var body: some View {
        Form {
            Section {
                Toggle(isOn: $store.isMockMode) {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "cpu", color: .orange)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l10n.toggleMockModeTitle)
                            Text(l10n.toggleMockModeSubtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            } header: {
                Text(l10n.sectionDebugMode)
            }

            Section {
                LabeledContent {
                    HStack(spacing: 6) {
                        Circle()
                            .fill(connectionStatusColor)
                            .frame(width: 7, height: 7)
                        Text(l10n.connectionDisplayText(store.connectionState))
                            .foregroundStyle(.secondary)
                    }
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "dot.radiowaves.left.and.right", color: .blue)
                        Text(l10n.labelStatus)
                    }
                }

                if let savedName = store.savedDeviceName ?? store.connectedDeviceName {
                    LabeledContent {
                        Text(savedName)
                            .foregroundStyle(.secondary)
                    } label: {
                        HStack(spacing: 10) {
                            SettingsIconBadge(systemName: "table.furniture.fill", color: .indigo)
                            Text(l10n.labelSavedDevice)
                        }
                    }
                }

                HStack(spacing: 8) {
                    if case .scanning = store.connectionState {
                        Button(l10n.buttonStopScan) {
                            store.stopScanning()
                        }
                    } else {
                        Button(l10n.buttonStartScan) {
                            store.startScanning()
                        }
                    }

                    if store.connectionState.isConnected {
                        Button(l10n.buttonDisconnect) {
                            store.disconnect()
                        }
                    } else if store.savedDeviceUUID != nil {
                        Button(l10n.buttonReconnectSaved) {
                            store.reconnectSavedDevice()
                        }
                    }

                    Spacer()

                    if store.savedDeviceUUID != nil && !store.isMockMode {
                        Button(l10n.buttonForgetDevice, role: .destructive) {
                            store.forgetSavedDevice()
                        }
                    }
                }
            } header: {
                Text(l10n.sectionConnection)
            }

            Section {
                if store.discoveredDesks.isEmpty {
                    HStack(spacing: 8) {
                        if isScanning {
                            ProgressView()
                                .controlSize(.small)
                        }
                        Text(isScanning ? l10n.emptyScanningText : l10n.emptyIdleScanText)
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
                                Text(l10n.signalStrengthText(desk.rssi))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            if store.connectedDeviceID == desk.id && store.connectionState.isConnected {
                                Text(l10n.badgeConnected)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.green)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.green.opacity(0.12), in: Capsule())
                            } else {
                                Button(l10n.buttonConnect) {
                                    store.connect(to: desk.id)
                                }
                            }
                        }
                    }
                }
            } header: {
                Text(l10n.sectionNearbyDevices)
            } footer: {
                Text(l10n.devicePairingFooter)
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

    private var l10n: L10n { store.l10n }

    var body: some View {
        Form {
            Section {
                ForEach(store.presets) { preset in
                    PresetEditorRow(store: store, preset: preset)
                }
            } header: {
                Text(l10n.sectionPresetsHeader)
            } footer: {
                Text(l10n.presetsFooter(minCm: store.minDisplayHeightCm, maxCm: store.maxDisplayHeightCm))
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section {
                HStack {
                    Spacer()
                    Button(l10n.buttonResetDefaultPresets) {
                        store.resetDefaultPresets()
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

    private var l10n: L10n { store.l10n }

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

                TextField(l10n.placeholderPresetName, text: $name)
                    .textFieldStyle(.roundedBorder)
                    .frame(width: 112)
                    .onChange(of: name) { _, newValue in
                        store.updatePreset(id: preset.id, name: newValue, heightCm: heightCm)
                    }

                Spacer()

                TextField(l10n.placeholderHeight, text: $heightText)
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

                Button(l10n.buttonSetCurrent) {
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
            validationWarning = l10n.warningInvalidNumber(minCm: store.minDisplayHeightCm, maxCm: store.maxDisplayHeightCm)
            return
        }

        switch store.validatePresetHeight(cm: parsed) {
        case .valid(let validCm):
            heightCm = validCm
            validationWarning = nil
            store.updatePreset(id: preset.id, name: name, heightCm: validCm)
        case .belowMinimum(let minCm):
            heightCm = minCm
            validationWarning = l10n.warningBelowMin(minCm)
            store.updatePreset(id: preset.id, name: name, heightCm: minCm)
        case .aboveMaximum(let maxCm):
            heightCm = maxCm
            validationWarning = l10n.warningAboveMax(maxCm)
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

    private var l10n: L10n { store.l10n }

    var body: some View {
        Form {
            Section {
                ForEach(HotkeyAction.allCases) { action in
                    LabeledContent {
                        ShortcutRecorderView(
                            binding: store.hotkeyBinding(for: action),
                            l10n: l10n,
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
                            Text(l10n.hotkeyActionTitle(action))
                        }
                    }
                }
            } header: {
                Text(l10n.sectionGlobalShortcuts)
            } footer: {
                Text(l10n.shortcutsFooter)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section {
                HStack {
                    Spacer()
                    Button(l10n.buttonResetDefaultShortcuts) {
                        store.resetDefaultHotkeys()
                    }
                    Spacer()
                }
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

// MARK: - 关于

private struct AboutSettingsTab: View {
    let l10n: L10n

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.3"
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

                    Text(l10n.versionLabel(appVersion))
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
                        Text(l10n.labelHomepage)
                    }
                }

                LabeledContent {
                    Link("oneman.work", destination: URL(string: "https://oneman.work")!)
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "sparkles", color: .indigo)
                        Text(l10n.labelBrand)
                    }
                }

                LabeledContent {
                    Text("GNU GPL v3.0")
                        .foregroundStyle(.secondary)
                } label: {
                    HStack(spacing: 10) {
                        SettingsIconBadge(systemName: "doc.text", color: .gray)
                        Text(l10n.labelLicense)
                    }
                }
            } header: {
                Text(l10n.sectionProjectInfo)
            }

            Section {
                HStack(spacing: 10) {
                    SettingsIconBadge(systemName: "heart.fill", color: .pink)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(l10n.sponsorTitle)
                            .font(.body.weight(.medium))
                        Text(l10n.sponsorSubtitle)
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
                Text(l10n.sectionSupport)
            } footer: {
                Text("© 2026 oneman.work · Powered by Swift & SwiftUI")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .formStyle(.grouped)
    }
}
