import SwiftUI

@main
struct MagicMacBoxApp: App {
    var body: some Scene {
        Window("MagicMacBox", id: "main") {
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

        }

        Settings {
            SettingsView()
        }
    }
}
