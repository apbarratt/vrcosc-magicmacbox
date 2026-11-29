import SwiftUI
import Combine

struct ContentView: View {
    @State private var message = ""
    @State private var status: String?
    @State private var isError = false
    @State private var savedStatuses: [String] = []
    @State private var selectedStatus = -1
    @State private var clockEnabled = false
    @State private var now = Date()
    @State private var lastSentMessage = ""
    @State private var lastSentOutput: String?
    @State private var lastSendUptime: TimeInterval?
    @AppStorage(ClockLine.keepaliveKey) private var keepaliveSeconds = ClockLine.minimumKeepalive
    @AppStorage(ClockFormat.prefixKey) private var clockPrefix = ClockFormat.defaultPrefix
    @AppStorage(ClockFormat.use24HourKey) private var clockUse24Hour = true
    @AppStorage(ClockFormat.also12HourKey) private var clockAlso12Hour = false
    private let clockTimer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    private var clockFormat: ClockFormat {
        ClockFormat(prefix: clockPrefix, use24Hour: clockUse24Hour, also12Hour: clockAlso12Hour)
    }
    private var preview: String { ClockLine.compose(message: message, showClock: clockEnabled, at: now, format: clockFormat) }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("MagicMacBox")
                    .font(.largeTitle)
                    .fontWeight(.semibold)

                Text("A macOS companion for sending messages to VRChat over your local network.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Toggle("Show local time in VRChat", isOn: Binding(
                get: { clockEnabled }, set: { setClock($0) }
            ))
            if clockEnabled {
                Text("\(ClockLine.text(at: now, format: clockFormat)) · keepalive every \(ClockLine.keepaliveInterval(keepaliveSeconds)) seconds")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            HStack {
                Picker("Saved status", selection: $selectedStatus) {
                    Text("Choose a status").tag(-1)
                    ForEach(savedStatuses.indices, id: \.self) { index in
                        Text(savedStatuses[index]).lineLimit(1).tag(index)
                    }
                }
                .onChange(of: selectedStatus) { _, index in
                    if savedStatuses.indices.contains(index) { message = savedStatuses[index] }
                }
                Button("Save New") {
                    savedStatuses.append(message)
                    StatusStore().save(savedStatuses)
                    selectedStatus = savedStatuses.count - 1
                }
                .disabled(!ChatMessage.canSend(message))
                Button("Update") {
                    guard savedStatuses.indices.contains(selectedStatus) else { return }
                    savedStatuses[selectedStatus] = message
                    StatusStore().save(savedStatuses)
                }
                .disabled(!savedStatuses.indices.contains(selectedStatus) || !ChatMessage.canSend(message))
                Button("Delete") {
                    guard savedStatuses.indices.contains(selectedStatus) else { return }
                    let index = selectedStatus
                    selectedStatus = -1
                    savedStatuses.remove(at: index)
                    StatusStore().save(savedStatuses)
                }
                .disabled(!savedStatuses.indices.contains(selectedStatus))
            }

            Text("Chat message")
                .font(.headline)
            TextEditor(text: $message)
                .font(.body)
                .accessibilityLabel("Chat message")
                .frame(minHeight: 120)
                .border(.quaternary)

            HStack {
                Text("\(ChatMessage.length(preview)) / \(ChatMessage.limit) UTF-16 units\(clockEnabled ? " (including clock)" : "")")
                    .foregroundStyle(ChatMessage.length(preview) > ChatMessage.limit ? Color.red : Color.secondary)
                Spacer()
                Button("Clear VRChat Chatbox") { send(clear: true) }
                Button("Send") { send(clear: false) }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(!ChatMessage.canSend(preview))
            }

            if message.utf8.contains(0) {
                Text("Messages cannot contain a null character.").foregroundStyle(.red)
            } else if ChatMessage.length(preview) > ChatMessage.limit {
                Text("Combined message is too long for VRChat. Shorten it before sending.").foregroundStyle(.red)
            }
            if let status {
                Text(status).foregroundStyle(isError ? Color.red : Color.secondary)
                    .textSelection(.enabled)
            }

            Spacer()

            Text("Set your VRChat device’s address in MagicMacBox → Settings.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(32)
        .onAppear { savedStatuses = StatusStore().load() }
        .onReceive(clockTimer) { date in
            guard clockEnabled else { return }
            now = date
            refreshClock(at: date)
        }
    }

    private func send(clear: Bool) {
        if clear { clockEnabled = false }
        let date = Date()
        now = date
        let output = clear ? "" : ClockLine.compose(message: message, showClock: clockEnabled, at: date, format: clockFormat)
        guard clear || ChatMessage.canSend(output) else {
            isError = true
            status = "The combined message is empty or too long."
            return
        }
        if transmit(output, notify: !clear) {
            lastSentMessage = clear ? "" : message
        }
    }

    private func setClock(_ enabled: Bool) {
        guard enabled != clockEnabled else { return }
        // Stopping must work even if the destination has since become invalid.
        if !enabled { clockEnabled = false }
        let date = Date()
        now = date
        let output = ClockLine.compose(message: lastSentMessage, showClock: enabled, at: date, format: clockFormat)
        guard output.isEmpty || ChatMessage.canSend(output) else {
            isError = true
            status = "The last sent message is too long to add the clock. Send a shorter message first."
            return
        }
        if transmit(output, notify: false) {
            clockEnabled = enabled
        }
    }

    private func refreshClock(at date: Date) {
        let output = ClockLine.compose(message: lastSentMessage, showClock: true, at: date, format: clockFormat)
        guard ChatMessage.canSend(output) else {
            clockEnabled = false
            isError = true
            status = "Clock updates stopped: the combined message is too long."
            return
        }
        guard ClockLine.refreshDue(output: output, lastSent: lastSentOutput,
                                   uptime: ProcessInfo.processInfo.systemUptime,
                                   lastSendUptime: lastSendUptime,
                                   keepaliveSeconds: keepaliveSeconds) else { return }
        if !transmit(output, notify: false) {
            clockEnabled = false
        }
    }

    @discardableResult
    private func transmit(_ output: String, notify: Bool) -> Bool {
        guard let destination = DestinationStore().load() else {
            isError = true
            status = "No valid OSC destination is saved. Open MagicMacBox → Settings to configure one."
            return false
        }
        do {
            try OSCChatbox.send(output, to: destination.address, port: destination.port, notify: notify)
            lastSentOutput = output
            lastSendUptime = ProcessInfo.processInfo.systemUptime
            isError = false
            status = "Sent from this Mac to \(destination.address):\(destination.port). UDP does not confirm delivery to VRChat."
            return true
        } catch {
            isError = true
            status = "Could not send: \(error.localizedDescription)"
            return false
        }
    }
}
