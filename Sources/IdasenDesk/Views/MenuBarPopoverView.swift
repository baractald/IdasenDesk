import AppKit
import SwiftUI

/// 紧凑型菜单栏遥控主面板。
struct MenuBarPopoverView: View {
    @Bindable var store: DeskStore
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            headerSection
            Divider()
            heightDisplaySection
            presetsSection
            manualControlSection
            Divider()
            footerSection
        }
        .padding(14)
        .frame(width: 316)
    }

    // MARK: - Sections

    private var headerSection: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(statusColor)
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 1) {
                Text(store.connectionState.displayText)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
            }

            Spacer()

            if store.isMockMode {
                Text("MOCK")
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.orange.opacity(0.18), in: Capsule())
                    .foregroundStyle(.orange)
            }
        }
    }

    private var heightDisplaySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                if let currentCm = store.currentHeightCm {
                    Text(store.formatHeightValueOnly(cm: currentCm))
                        .font(.system(size: 36, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(store.heightUnit.symbol)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)
                } else {
                    Text("--")
                        .font(.system(size: 36, weight: .semibold, design: .rounded))
                        .foregroundStyle(.secondary)
                    Text(store.heightUnit.symbol)
                        .font(.title3.weight(.medium))
                        .foregroundStyle(.secondary)
                }

                Spacer()

                movementBadge
            }

            HeightGaugeView(
                currentHeightCm: store.currentHeightCm,
                minCm: store.minDisplayHeightCm,
                maxCm: store.maxDisplayHeightCm,
                presets: store.presets
            )

            if case .abortedSafety(let reason) = store.movementState {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(reason)
                        .font(.caption)
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }

    @ViewBuilder
    private var movementBadge: some View {
        switch store.movementState {
        case .idle:
            Text(store.connectionState.isConnected ? "就绪" : "待机")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .movingToTarget(let targetRaw):
            let targetCm = LinakProtocol.rawToCm(targetRaw, calibrationOffsetCm: store.calibrationOffsetCm)
            Label("前往 \(store.formatHeight(cm: targetCm))", systemImage: "arrow.up.arrow.down")
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.accentColor)
        case .joggingUp:
            Label("上升中", systemImage: "arrow.up")
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.accentColor)
        case .joggingDown:
            Label("下降中", systemImage: "arrow.down")
                .font(.caption.weight(.medium))
                .foregroundStyle(Color.accentColor)
        case .abortedSafety:
            Label("安全中止", systemImage: "hand.raised.fill")
                .font(.caption.weight(.medium))
                .foregroundStyle(.orange)
        }
    }

    private var presetsSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("高度预设")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("右键可将当前高度保存为预设")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                ForEach(store.presets) { preset in
                    let isActive = isAtPreset(preset)
                    let hotkeyText = preset.hotkeyAction.flatMap { store.hotkeyBinding(for: $0)?.displayString }

                    Button {
                        store.moveToPreset(preset)
                    } label: {
                        VStack(alignment: .leading, spacing: 3) {
                            HStack(spacing: 4) {
                                Text(preset.name)
                                    .font(.caption.weight(.semibold))
                                    .lineLimit(1)
                                Spacer(minLength: 2)
                                if let hotkeyText {
                                    Text(hotkeyText)
                                        .font(.system(size: 10, design: .monospaced))
                                        .foregroundStyle(.secondary)
                                }
                            }
                            Text(store.formatHeight(cm: preset.heightCm))
                                .font(.subheadline.weight(.medium))
                                .monospacedDigit()
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(isActive ? Color.accentColor.opacity(0.16) : Color.primary.opacity(0.05))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(isActive ? Color.accentColor.opacity(0.7) : Color.primary.opacity(0.08), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(!store.connectionState.isConnected)
                    .contextMenu {
                        Button("将当前高度保存到「\(preset.name)」") {
                            store.saveCurrentHeightToPreset(id: preset.id)
                        }
                        .disabled(store.currentHeightCm == nil)
                    }
                }
            }
        }
    }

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

                Button {
                    store.stop()
                } label: {
                    Label("停止", systemImage: "stop.fill")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(store.movementState.isMoving ? .red : .secondary)
                .disabled(!store.connectionState.isConnected && !store.movementState.isMoving)

                JogHoldButton(
                    title: "下降",
                    systemImage: "chevron.down",
                    isDisabled: !store.connectionState.isConnected,
                    onPressStart: { store.startJogging(up: false) },
                    onPressEnd: { store.stop() }
                )
            }

            Button {
                store.toggleSitStand()
            } label: {
                HStack {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text(sitStandButtonTitle)
                    Spacer()
                    if let shortcut = store.hotkeyBinding(for: .toggleSitStand)?.displayString {
                        Text(shortcut)
                            .font(.system(.caption2, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            }
            .buttonStyle(.bordered)
            .disabled(!store.connectionState.isConnected)
        }
    }

    private var footerSection: some View {
        HStack(spacing: 10) {
            if !store.connectionState.isConnected {
                Button {
                    store.reconnectSavedDevice()
                } label: {
                    Label(store.savedDeviceUUID == nil ? "扫描设备" : "重连", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
            }

            Spacer()

            Button {
                openWindow(id: "settings")
                NSApp.activate(ignoringOtherApps: true)
            } label: {
                Label("设置", systemImage: "gearshape")
                    .font(.caption)
            }
            .buttonStyle(.borderless)

            Button {
                NSApp.terminate(nil)
            } label: {
                Text("退出")
                    .font(.caption)
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Helpers

    private var statusColor: Color {
        switch store.connectionState {
        case .connected:
            return store.movementState.isMoving ? .blue : .green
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
        return "切换到「\(next.name)」(\(store.formatHeight(cm: next.heightCm)))"
    }

    private func isAtPreset(_ preset: DeskPreset) -> Bool {
        guard let currentCm = store.currentHeightCm else { return false }
        return abs(currentCm - preset.heightCm) <= 0.3
    }
}

/// 按住微调按钮：按下触发连续升降，松手即停。
private struct JogHoldButton: View {
    let title: String
    let systemImage: String
    let isDisabled: Bool
    let onPressStart: () -> Void
    let onPressEnd: () -> Void

    @ViewState private var isPressing = false

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemImage)
            Text(title)
        }
        .font(.subheadline.weight(.medium))
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 7)
                .fill(isPressing ? Color.accentColor.opacity(0.22) : Color.primary.opacity(0.08))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7)
                .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
        )
        .opacity(isDisabled ? 0.45 : 1.0)
        .contentShape(Rectangle())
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
                    Circle()
                        .fill(Color.secondary.opacity(0.5))
                        .frame(width: 5, height: 5)
                        .offset(x: ratio * max(width - 5, 0))
                }

                if let current = currentHeightCm {
                    let ratio = min(max((current - minCm) / span, 0), 1)
                    Capsule()
                        .fill(Color.accentColor)
                        .frame(width: max(6, ratio * width), height: 6)

                    Circle()
                        .fill(Color.white)
                        .overlay(Circle().stroke(Color.accentColor, lineWidth: 2))
                        .frame(width: 12, height: 12)
                        .offset(x: ratio * max(width - 12, 0))
                }
            }
            .frame(height: 12)
        }
        .frame(height: 12)
    }
}
