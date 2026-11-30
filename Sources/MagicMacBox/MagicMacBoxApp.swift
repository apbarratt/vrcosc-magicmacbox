import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
              let icon = NSImage(contentsOf: url) else { return }
        NSApplication.shared.applicationIconImage = icon
    }
}

@main
struct MagicMacBoxApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    var body: some Scene {
        Window("MagicMacBox", id: "main") {
            ContentView()
                .frame(minWidth: 840, minHeight: 600)
        }
        .defaultSize(width: 1050, height: 700)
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
