import AppKit
import Carbon.HIToolbox
import SwiftUI

/// SwiftUI 快捷键录制控件：录制期间自动挂起全局热键，防止误触发旧绑定。
struct ShortcutRecorderView: View {
    let binding: HotkeyBinding?
    let onChange: (HotkeyBinding?) -> Void
    let onRecordingStateChange: (Bool) -> Void

    @ViewState private var isRecording = false
    @ViewState private var eventMonitor: Any?

    var body: some View {
        HStack(spacing: 6) {
            Button {
                if isRecording {
                    stopRecording()
                } else {
                    startRecording()
                }
            } label: {
                Text(buttonLabel)
                    .font(.system(.caption, design: .monospaced))
                    .frame(minWidth: 112)
                    .padding(.vertical, 4)
                    .padding(.horizontal, 8)
            }
            .buttonStyle(.bordered)
            .tint(isRecording ? .accentColor : .secondary)

            if binding != nil && !isRecording {
                Button {
                    onChange(nil)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("清除快捷键")
            }
        }
        .onDisappear {
            stopRecording()
        }
    }

    private var buttonLabel: String {
        if isRecording {
            return "按下组合键…"
        }
        return binding?.displayString ?? "点击录制"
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
