import SwiftUI

struct SettingsView: View {
    var body: some View {
        Form {
            Section("OSC destination") {
                Text("Destination configuration will be available in a forthcoming MVP step.")
                    .foregroundStyle(.secondary)
            }

            Section("About") {
                LabeledContent("Version", value: "Development build")
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 480)
    }
}
