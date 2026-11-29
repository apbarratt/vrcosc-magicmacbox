import SwiftUI

struct SettingsView: View {
    @AppStorage(ClockLine.keepaliveKey) private var keepaliveSeconds = ClockLine.minimumKeepalive
    @State private var address = ""
    @State private var port = "9000"
    @State private var feedback: String?
    @State private var hasError = false

    var body: some View {
        Form {
            Section("OSC destination") {
                TextField("Device IPv4 address", text: $address, prompt: Text("e.g. 192.168.1.42"))
                TextField("OSC port", text: $port)
                Text("Enter the address of the device running VRChat. The usual OSC port is 9000.")
                    .foregroundStyle(.secondary)
                if let feedback {
                    Text(feedback).foregroundStyle(hasError ? Color.red : Color.secondary)
                }
                Button("Save Destination") { save() }
            }

            Section("Clock") {
                Stepper("Resend unchanged clock every \(ClockLine.keepaliveInterval(keepaliveSeconds)) seconds",
                        value: $keepaliveSeconds, in: ClockLine.minimumKeepalive...ClockLine.maximumKeepalive, step: 5)
                Text("The clock is also sent when its displayed time changes. Shorter intervals can help keep the chatbox visible.")
                    .foregroundStyle(.secondary)
            }

            Section("About") {
                LabeledContent("Version", value: "Development build")
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 480)
        .onAppear {
            keepaliveSeconds = ClockLine.keepaliveInterval(keepaliveSeconds)
            if let destination = DestinationStore().load() {
                address = destination.address
                port = String(destination.port)
            }
        }
    }

    private func save() {
        do {
            let destination = try OSCDestination(address: address, port: port)
            DestinationStore().save(destination)
            address = destination.address
            port = String(destination.port)
            hasError = false
            feedback = "Destination saved."
        } catch {
            hasError = true
            feedback = error.localizedDescription
        }
    }
}
