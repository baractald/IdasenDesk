import SwiftUI

/// Command Line Tools (macOS 27.2 SDK) 不包含 SwiftUIMacros 插件，通过类型别名直接引用属性包装器。
typealias ViewState<Value> = SwiftUI.State<Value>

@main
struct IdasenDeskApp: App {
    @ViewState private var store = DeskStore()

    var body: some Scene {
        MenuBarExtra {
            MenuBarPopoverView(store: store)
        } label: {
            HStack(spacing: 4) {
                Image(systemName: store.menuBarSymbolName)
                if !store.menuBarTitle.isEmpty {
                    Text(store.menuBarTitle)
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)

        Window(store.l10n.settingsWindowTitle, id: "settings") {
            SettingsView(store: store)
        }
        .windowResizability(.contentSize)
    }
}
