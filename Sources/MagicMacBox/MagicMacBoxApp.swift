import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    var reopenMainWindow: (() -> Void)?

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { reopenMainWindow?() }
        return true
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard let url = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
              let icon = NSImage(contentsOf: url) else { return }
        NSApplication.shared.applicationIconImage = icon
    }
}

@main
struct MagicMacBoxApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var session = ChatboxSession()
    @Environment(\.openWindow) private var openWindow
    var body: some Scene {
        Window("MagicMacBox", id: "main") {
            ContentView(model: session)
                .frame(minWidth: 840, minHeight: 600)
                .onAppear { appDelegate.reopenMainWindow = { openWindow(id: "main") } }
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
