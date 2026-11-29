import SwiftUI

@main
struct MagicMacBoxApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
                .frame(minWidth: 640, minHeight: 420)
        }
        .defaultSize(width: 760, height: 520)
        .commands {
            CommandGroup(after: .appInfo) {
                Divider()
                Button("Check for Updates…") {
                    // Update delivery is intentionally a later milestone.
                }
                .disabled(true)
            }

            CommandGroup(after: .newItem) {
                Button("New Chat Message") {
                    // Chat composition is implemented in the MVP workflow.
                }
                .keyboardShortcut("n", modifiers: .command)
                .disabled(true)
            }
        }

        Settings {
            SettingsView()
        }
    }
}
