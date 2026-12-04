import AppKit
import Carbon.HIToolbox
import SwiftUI

/// SwiftUI 快捷键录制控件：按键帽样式展示，录制期间自动挂起全局热键。
struct ShortcutRecorderView: View {
    let binding: HotkeyBinding?
    let l10n: L10n
    let onChange: (HotkeyBinding?) -> Void
    let onRecordingStateChange: (Bool) -> Void

    @ViewState private var isRecording = false
    @ViewState private var eventMonitor: Any?

    private var showsClearButton: Bool {
        binding != nil && !isRecording
    }

    var body: some View {
        HStack(spacing: 8) {
            Button {
                if isRecording {
                    stopRecording()
                } else {
                    startRecording()
                }
            } label: {
                Text(buttonLabel)
                    .font(.system(size: binding != nil && !isRecording ? 15 : 14, weight: .medium))
                    .tracking(binding != nil && !isRecording ? 1.5 : 0)
                    .foregroundStyle(labelColor)
                    .frame(width: 152)
                    .padding(.vertical, 5)
                    .padding(.horizontal, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(isRecording ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .strokeBorder(
                                isRecording ? Color.accentColor : Color.primary.opacity(0.12),
                                lineWidth: isRecording ? 1.2 : 0.75
                            )
                    )
            }
            .buttonStyle(.plain)

            Button {
                onChange(nil)
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 16))
                    .foregroundStyle(.tertiary)
            }
            .buttonStyle(.plain)
            .frame(width: 18, height: 18)
            .opacity(showsClearButton ? 1 : 0)
            .disabled(!showsClearButton)
            .allowsHitTesting(showsClearButton)
            .accessibilityHidden(!showsClearButton)
            .help(l10n.recorderClearHelp)
        }
        .onDisappear {
            stopRecording()
        }
    }

    private var buttonLabel: String {
        if isRecording {
            return l10n.recorderPressKeys
        }
        return binding?.displayString ?? l10n.recorderClickToRecord
    }

    private var labelColor: Color {
        if isRecording { return .accentColor }
        return binding == nil ? .secondary : .primary
    }

    private func startRecording() {
        guard !isRecording else { return }
        isRecording = true
        onRecordingStateChange(true)

        eventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown]) { event in
            handleKeyEvent(event)
            return nil
        }
    }

    private func stopRecording() {
        if let monitor = eventMonitor {
            NSEvent.removeMonitor(monitor)
            eventMonitor = nil
        }
        if isRecording {
            isRecording = false
            onRecordingStateChange(false)
        }
    }

    private func handleKeyEvent(_ event: NSEvent) {
        let keyCode = event.keyCode
        let relevantFlags = event.modifierFlags.intersection([.command, .option, .control, .shift])

        // Esc 取消录制
        if Int(keyCode) == kVK_Escape && relevantFlags.isEmpty {
            stopRecording()
            return
        }

        // 无修饰键按 Delete/Backspace 清除当前绑定
        if (Int(keyCode) == kVK_Delete || Int(keyCode) == kVK_ForwardDelete) && relevantFlags.isEmpty {
            onChange(nil)
            stopRecording()
            return
        }

        let carbonModifiers = GlobalHotkeyManager.cocoaToCarbonModifiers(relevantFlags)
        let isFunctionKey = GlobalHotkeyManager.isFunctionKey(keyCode: keyCode)

        // 普通按键要求至少带有一个修饰键；F1–F20 允许单独注册
        guard carbonModifiers != 0 || isFunctionKey else {
            NSSound.beep()
            return
        }

        let display = GlobalHotkeyManager.formatShortcut(
            keyCode: UInt32(keyCode),
            carbonModifiers: carbonModifiers,
            fallbackChars: event.charactersIgnoringModifiers
        )
        let newBinding = HotkeyBinding(
            keyCode: UInt32(keyCode),
            carbonModifiers: carbonModifiers,
            displayString: display
        )
        onChange(newBinding)
        stopRecording()
    }
}
