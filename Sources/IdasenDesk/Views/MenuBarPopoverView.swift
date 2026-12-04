import AppKit
import SwiftUI

/// 紧凑型菜单栏遥控主面板（遵循 macOS Control Center / Menu Bar HIG 设计）。
struct MenuBarPopoverView: View {
    @Bindable var store: DeskStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            headerSection
            heightHeroCard
            presetsSection
            manualControlSection
            Divider()
                .padding(.vertical, 2)
            footerSection
        }
        .padding(12)
        .frame(width: 304)
        .animation(.snappy(duration: 0.22), value: store.movementState)
        .animation(.snappy(duration: 0.22), value: store.connectionState)
    }

    // MARK: - Header

    private var headerSection: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.16))
                    .frame(width: 28, height: 28)

                Image(systemName: statusSymbolName)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(statusColor)
            }

            VStack(alignment: .leading, spacing: 1) {
                Text(headerTitle)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)

                Text(headerSubtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 4)

            if store.isMockMode {
                Text("MOCK")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.16), in: Capsule())
                    .foregroundStyle(.orange)
            }

            HeaderIconButton(systemName: "gearshape.fill", helpText: "打开设置") {
                openSettingsWindow()
            }
        }
        .padding(.horizontal, 2)
    }

    // MARK: - Height Hero Card

    private var heightHeroCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text(store.currentHeightCm.map { store.formatHeightValueOnly(cm: $0) } ?? "--.-")
                        .font(.system(size: 40, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .foregroundStyle(store.currentHeightCm == nil ? .secondary : .primary)

                    Text(store.heightUnit.symbol)
                        .font(.system(size: 16, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                movementStatusPill
            }

            HeightGaugeView(
                currentHeightCm: store.currentHeightCm,
                minCm: store.minDisplayHeightCm,
                maxCm: store.maxDisplayHeightCm,
                presets: store.presets
            )

            HStack {
                Text(store.formatHeight(cm: store.minDisplayHeightCm))
                Spacer()
                Text(store.formatHeight(cm: store.maxDisplayHeightCm))
            }
            .font(.system(size: 10, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(.tertiary)

            if case .abortedSafety(let reason) = store.movementState {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text(reason)
                        .font(.system(size: 11))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.primary.opacity(0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
        )
    }

    @ViewBuilder
    private var movementStatusPill: some View {
        switch store.movementState {
        case .idle:
            StatusPill(
                text: store.connectionState.isConnected ? "已就绪" : "未连接",
                systemImage: store.connectionState.isConnected ? "checkmark.circle.fill" : "circle.dashed",
                tint: store.connectionState.isConnected ? .green : .secondary
            )
        case .movingToTarget(let targetRaw):
            let targetCm = LinakProtocol.rawToCm(targetRaw, calibrationOffsetCm: store.calibrationOffsetCm)
            StatusPill(
                text: "前往 \(store.formatHeight(cm: targetCm))",
                systemImage: "arrow.up.arrow.down",
                tint: .accentColor
            )
        case .joggingUp:
            StatusPill(text: "上升中", systemImage: "arrow.up", tint: .accentColor)
        case .joggingDown:
            StatusPill(text: "下降中", systemImage: "arrow.down", tint: .accentColor)
        case .abortedSafety:
            StatusPill(text: "安全中止", systemImage: "hand.raised.fill", tint: .orange)
        }
    }

    // MARK: - Presets Grid

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("高度预设")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("右键保存当前高度")
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 2)

            LazyVGrid(
                columns: [
                    GridItem(.flexible(), spacing: 8),
                    GridItem(.flexible(), spacing: 8)
                ],
                spacing: 8
            ) {
                ForEach(store.presets) { preset in
                    PresetTileButton(
                        preset: preset,
                        formattedHeight: store.formatHeight(cm: preset.heightCm),
                        hotkeyText: preset.hotkeyAction.flatMap { store.hotkeyBinding(for: $0)?.displayString },
                        isActive: isAtPreset(preset),
                        isDisabled: !store.connectionState.isConnected,
                        canSaveCurrent: store.currentHeightCm != nil,
                        onSelect: { store.moveToPreset(preset) },
                        onSaveCurrent: { store.saveCurrentHeightToPreset(id: preset.id) }
                    )
                }
            }
        }
    }

    // MARK: - Manual Jog & Sit/Stand Toggle

    private var manualControlSection: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                JogHoldButton(
                    title: "上升",
                    systemImage: "chevron.up",
                    isDisabled: !store.connectionState.isConnected,
                    onPressStart: { store.startJogging(up: true) },
                    onPressEnd: { store.stop() }
                )

                StopActionButton(
                    isMoving: store.movementState.isMoving,
                    isDisabled: !store.connectionState.isConnected && !store.movementState.isMoving,
                    action: { store.stop() }
                )

                JogHoldButton(
                    title: "下降",
                    systemImage: "chevron.down",
                    isDisabled: !store.connectionState.isConnected,
                    onPressStart: { store.startJogging(up: false) },
                    onPressEnd: { store.stop() }
                )
            }

            SitStandToggleRow(
                title: sitStandButtonTitle,
                shortcutText: store.hotkeyBinding(for: .toggleSitStand)?.displayString,
                isDisabled: !store.connectionState.isConnected,
                action: { store.toggleSitStand() }
            )
        }
    }

    // MARK: - Native Menu Footer

    private var footerSection: some View {
        VStack(spacing: 2) {
            if !store.connectionState.isConnected {
                PopoverMenuRow(
                    title: store.savedDeviceUUID == nil ? "扫描附近升降桌…" : "重新连接已保存设备",
                    systemImage: "antenna.radiowaves.left.and.right",
                    trailingText: nil,
                    role: nil
                ) {
                    store.reconnectSavedDevice()
                }
            }

            HStack(spacing: 6) {
                PopoverMenuRow(
                    title: "设置…",
                    systemImage: "gearshape",
                    trailingText: nil,
                    role: nil
                ) {
                    openSettingsWindow()
                }

                PopoverMenuRow(
                    title: "退出",
                    systemImage: "power",
                    trailingText: nil,
                    role: .destructive
                ) {
                    NSApp.terminate(nil)
                }
                .frame(width: 82)
            }
        }
    }

    // MARK: - Helpers

    private func openSettingsWindow() {
        openWindow(id: "settings")
        NSApp.activate(ignoringOtherApps: true)
    }

    private var headerTitle: String {
        switch store.connectionState {
        case .connected(let name):
            return name
        case .connecting(let name):
            return name
        case .scanning:
            return "正在搜索升降桌"
        case .disconnected:
            return store.savedDeviceName ?? "IKEA IDÅSEN"
        case .bluetoothUnavailable:
            return "蓝牙不可用"
        }
    }

    private var headerSubtitle: String {
        switch store.connectionState {
        case .connected:
            return store.isMockMode ? "模拟控制器已连接" : "蓝牙低功耗已连接"
        case .connecting:
            return "正在建立安全连接…"
        case .scanning:
            return "寻找 LINAK DPG1C 控制器…"
        case .disconnected:
            return store.savedDeviceUUID == nil ? "点击设置扫描配对" : "设备未连接"
        case .bluetoothUnavailable(let reason):
            return reason
        }
    }

    private var statusSymbolName: String {
        switch store.connectionState {
        case .connected:
            return store.movementState.isMoving ? "arrow.up.arrow.down" : "table.furniture.fill"
        case .scanning, .connecting:
            return "dot.radiowaves.left.and.right"
        case .disconnected:
            return "table.furniture"
        case .bluetoothUnavailable:
            return "exclamationmark.triangle.fill"
        }
    }

    private var statusColor: Color {
        switch store.connectionState {
        case .connected:
            return store.movementState.isMoving ? .accentColor : .green
        case .scanning, .connecting:
            return .orange
        case .disconnected:
            return .secondary
        case .bluetoothUnavailable:
            return .red
        }
    }

    private var sitStandButtonTitle: String {
        guard let next = store.nextSitStandTargetPreset(currentHeightCm: store.currentHeightCm) else {
            return "坐 / 站智能切换"
        }
        return "切换到「\(next.name)」· \(store.formatHeight(cm: next.heightCm))"
    }

    private func isAtPreset(_ preset: DeskPreset) -> Bool {
        guard let currentCm = store.currentHeightCm else { return false }
        return abs(currentCm - preset.heightCm) <= 0.3
    }
}

// MARK: - Subviews

private struct HeaderIconButton: View {
    let systemName: String
    let helpText: String
    let action: () -> Void

    @ViewState private var isHovering = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isHovering ? .primary : .secondary)
                .frame(width: 26, height: 26)
                .background(
                    Circle()
                        .fill(isHovering ? Color.primary.opacity(0.1) : Color.primary.opacity(0.05))
                )
        }
        .buttonStyle(.plain)
        .help(helpText)
        .onHover { isHovering = $0 }
    }
}

private struct StatusPill: View {
    let text: String
    let systemImage: String
    let tint: Color

    var body: some View {
        Label(text, systemImage: systemImage)
            .font(.system(size: 11, weight: .medium))
            .monospacedDigit()
            .foregroundStyle(tint)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(tint.opacity(0.12), in: Capsule())
    }
}

private struct PresetTileButton: View {
    let preset: DeskPreset
    let formattedHeight: String
    let hotkeyText: String?
    let isActive: Bool
    let isDisabled: Bool
    let canSaveCurrent: Bool
    let onSelect: () -> Void
    let onSaveCurrent: () -> Void

    @ViewState private var isHovering = false

    private var iconName: String {
        switch preset.id {
        case 1: return "chair.lounge.fill"
        case 2: return "figure.stand"
        default: return "bookmark.fill"
        }
    }

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 5) {
                    Image(systemName: iconName)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(isActive ? Color.accentColor : .secondary)

                    Text(preset.name)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)

                    Spacer(minLength: 2)

                    if let hotkeyText {
                        Text(hotkeyText)
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                    }
                }

                Text(formattedHeight)
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(isActive ? Color.accentColor : .primary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(tileBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(tileBorder, lineWidth: isActive ? 1.2 : 0.75)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.5 : 1.0)
        .onHover { isHovering = $0 }
        .contextMenu {
            Button("将当前高度保存到「\(preset.name)」") {
                onSaveCurrent()
            }
            .disabled(!canSaveCurrent)
        }
    }

    private var tileBackground: Color {
        if isActive {
            return Color.accentColor.opacity(isHovering ? 0.22 : 0.15)
        }
        return Color.primary.opacity(isHovering && !isDisabled ? 0.085 : 0.045)
    }

    private var tileBorder: Color {
        if isActive {
            return Color.accentColor.opacity(0.65)
        }
        return Color.primary.opacity(isHovering && !isDisabled ? 0.14 : 0.075)
    }
}

private struct JogHoldButton: View {
    let title: String
    let systemImage: String
    let isDisabled: Bool
    let onPressStart: () -> Void
    let onPressEnd: () -> Void

    @ViewState private var isPressing = false
    @ViewState private var isHovering = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
                .font(.system(size: 11, weight: .bold))
            Text(title)
                .font(.system(size: 12, weight: .medium))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .fill(fillColor)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(
                    isPressing ? Color.accentColor.opacity(0.6) : Color.primary.opacity(0.08),
                    lineWidth: 0.75
                )
        )
        .opacity(isDisabled ? 0.45 : 1.0)
        .contentShape(Rectangle())
        .onHover { isHovering = $0 }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    guard !isDisabled, !isPressing else { return }
                    isPressing = true
                    onPressStart()
                }
                .onEnded { _ in
                    guard isPressing else { return }
                    isPressing = false
                    onPressEnd()
                }
        )
        .onDisappear {
            if isPressing {
                isPressing = false
                onPressEnd()
            }
        }
    }

    private var fillColor: Color {
        if isPressing { return Color.accentColor.opacity(0.22) }
        if isHovering && !isDisabled { return Color.primary.opacity(0.09) }
        return Color.primary.opacity(0.05)
    }
}

private struct StopActionButton: View {
    let isMoving: Bool
    let isDisabled: Bool
    let action: () -> Void

    @ViewState private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: "stop.fill")
                    .font(.system(size: 10, weight: .bold))
                Text("停止")
                    .font(.system(size: 12, weight: .semibold))
            }
            .foregroundStyle(isMoving ? Color.white : Color.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(backgroundColor)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(isMoving ? Color.clear : Color.primary.opacity(0.08), lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1.0)
        .onHover { isHovering = $0 }
    }

    private var backgroundColor: Color {
        if isMoving {
            return isHovering ? Color.red.opacity(0.88) : Color.red
        }
        return isHovering && !isDisabled ? Color.primary.opacity(0.09) : Color.primary.opacity(0.05)
    }
}

private struct SitStandToggleRow: View {
    let title: String
    let shortcutText: String?
    let isDisabled: Bool
    let action: () -> Void

    @ViewState private var isHovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 7) {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.accentColor)

                Text(title)
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                    .lineLimit(1)

                Spacer(minLength: 4)

                if let shortcutText {
                    Text(shortcutText)
                        .font(.system(size: 10, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .fill(isHovering && !isDisabled ? Color.primary.opacity(0.09) : Color.primary.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 9, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 0.75)
            )
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1.0)
        .onHover { isHovering = $0 }
    }
}

private struct PopoverMenuRow: View {
    let title: String
    let systemImage: String
    let trailingText: String?
    let role: ButtonRole?
    let action: () -> Void

    @ViewState private var isHovering = false

    var body: some View {
        Button(role: role, action: action) {
            HStack(spacing: 7) {
                Image(systemName: systemImage)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(role == .destructive && isHovering ? Color.red : .secondary)
                    .frame(width: 14)

                Text(title)
                    .font(.system(size: 12.5))
                    .foregroundStyle(role == .destructive && isHovering ? Color.red : .primary)

                Spacer(minLength: 2)

                if let trailingText {
                    Text(trailingText)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHovering ? Color.primary.opacity(0.08) : Color.clear)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { isHovering = $0 }
    }
}

/// 可视化高度标尺，标出预设位置与当前高度游标。
private struct HeightGaugeView: View {
    let currentHeightCm: Double?
    let minCm: Double
    let maxCm: Double
    let presets: [DeskPreset]

    var body: some View {
        GeometryReader { geo in
            let span = max(maxCm - minCm, 1.0)
            let width = geo.size.width

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.1))
                    .frame(height: 6)

                ForEach(presets) { preset in
                    let ratio = min(max((preset.heightCm - minCm) / span, 0), 1)
                    RoundedRectangle(cornerRadius: 1)
                        .fill(Color.secondary.opacity(0.45))
                        .frame(width: 2, height: 8)
                        .offset(x: ratio * max(width - 2, 0))
                }

                if let current = currentHeightCm {
                    let ratio = min(max((current - minCm) / span, 0), 1)
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: max(8, ratio * width), height: 6)

                    Circle()
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.22), radius: 2, y: 1)
                        .overlay(Circle().stroke(Color.accentColor, lineWidth: 2))
                        .frame(width: 13, height: 13)
                        .offset(x: ratio * max(width - 13, 0))
                }
            }
            .frame(height: 14)
        }
        .frame(height: 14)
    }
}
