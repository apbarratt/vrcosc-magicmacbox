import SwiftUI

struct SettingsView: View {
    @AppStorage(ClockLine.keepaliveKey) private var keepaliveSeconds = ClockLine.minimumKeepalive
    @AppStorage(StatusRotation.intervalKey) private var rotationSeconds = StatusRotation.defaultInterval
    @AppStorage(ClockFormat.prefixKey) private var clockPrefix = ClockFormat.defaultPrefix
    @AppStorage(ClockFormat.use24HourKey) private var use24Hour = true
    @AppStorage(ClockFormat.also12HourKey) private var also12Hour = false
    @State private var draftPrefix = ClockFormat.defaultPrefix
    @State private var draft24Hour = true
    @State private var draftAlso12Hour = false
    @State private var clockFeedback: String?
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
                TextField("Prefix", text: $draftPrefix)
                Toggle("24 hour time", isOn: $draft24Hour)
                if draft24Hour {
                    Toggle("and also 12 hour", isOn: $draftAlso12Hour)
                }
                Button("Save Clock Format") { saveClockFormat() }
                if let clockFeedback { Text(clockFeedback).foregroundStyle(.secondary) }
                Stepper("Resend unchanged clock every \(ClockLine.keepaliveInterval(keepaliveSeconds)) seconds",
                        value: $keepaliveSeconds, in: ClockLine.minimumKeepalive...ClockLine.maximumKeepalive, step: 5)
                Text("The clock is also sent when its displayed time changes. Shorter intervals can help keep the chatbox visible.")
                    .foregroundStyle(.secondary)
            }

            Section("Saved messages") {
                Stepper("Change message every \(StatusRotation.interval(rotationSeconds)) seconds",
                        value: $rotationSeconds, in: StatusRotation.intervalRange)
            }

            Section("About") {
                LabeledContent("Version", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "Development build")
            }
        }
        .formStyle(.grouped)
        .padding()
        .frame(width: 480)
        .onAppear {
            draftPrefix = clockPrefix
            draft24Hour = use24Hour
            draftAlso12Hour = also12Hour
            keepaliveSeconds = ClockLine.keepaliveInterval(keepaliveSeconds)
            rotationSeconds = StatusRotation.interval(rotationSeconds)
            if let destination = DestinationStore().load() {
                address = destination.address
                port = String(destination.port)
            }
        }
    }

    private func saveClockFormat() {
        guard !draftPrefix.unicodeScalars.contains(where: { CharacterSet.newlines.contains($0) || $0.value == 0 }) else {
            clockFeedback = "The prefix must be a single line without null characters."
            return
        }
        let candidate = ClockFormat(prefix: draftPrefix, use24Hour: draft24Hour, also12Hour: draftAlso12Hour)
        guard ChatMessage.length(ClockLine.text(at: Date(), format: candidate)) <= ChatMessage.limit else {
            clockFeedback = "The prefix is too long for the chatbox."
            return
        }
        clockPrefix = draftPrefix
        use24Hour = draft24Hour
        also12Hour = draftAlso12Hour
        clockFeedback = "Clock format saved."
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
