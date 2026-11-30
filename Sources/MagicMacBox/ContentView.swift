import SwiftUI
import Combine

struct ContentView: View {
    @State private var message = ""
    @State private var status: String?
    @State private var isError = false
    @State private var savedStatuses: [SavedStatus] = []
    @State private var selectedStatusID: UUID?
    @State private var rotationEnabled = false
    @State private var rotatingStatusID: UUID?
    @State private var lastRotationUptime: TimeInterval?
    @State private var clockEnabled = false
    @State private var now = Date()
    @State private var lastSentMessage = ""
    @State private var lastSentOutput: String?
    @State private var lastSendUptime: TimeInterval?
    @AppStorage(ClockLine.keepaliveKey) private var keepaliveSeconds = ClockLine.minimumKeepalive
    @AppStorage(ClockFormat.prefixKey) private var clockPrefix = ClockFormat.defaultPrefix
    @AppStorage(ClockFormat.use24HourKey) private var clockUse24Hour = true
    @AppStorage(ClockFormat.also12HourKey) private var clockAlso12Hour = false
    @AppStorage(StatusRotation.intervalKey) private var rotationSeconds = StatusRotation.defaultInterval
    private let clockTimer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    private var clockFormat: ClockFormat {
        ClockFormat(prefix: clockPrefix, use24Hour: clockUse24Hour, also12Hour: clockAlso12Hour)
    }
    private var draftOutput: String { ClockLine.compose(message: message, showClock: clockEnabled, at: now, format: clockFormat) }

    var body: some View {
        HStack(spacing: 0) {
            controls
                .frame(minWidth: 500, maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            ChatboxPreview(message: lastSentOutput)
                .frame(minWidth: 280, idealWidth: 330, maxWidth: 380, maxHeight: .infinity)
        }
        .onAppear { savedStatuses = StatusStore().load() }
        .onReceive(clockTimer) { date in
            guard clockEnabled || rotationEnabled else { return }
            now = date
            if rotationEnabled { advanceRotation(at: date) }
            if clockEnabled || rotationEnabled { refreshOutput(at: date) }
        }
    }

    private var controls: some View {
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
                Text("Saved messages").font(.headline)
                Spacer()
                Button(rotationEnabled ? "Stop Rotation" : "Start Rotation") {
                    if rotationEnabled { stopRotation() } else { startRotation() }
                }
                .disabled(!rotationEnabled && !savedStatuses.contains(where: \.isEnabled))
            }
            if savedStatuses.isEmpty {
                Text("Save a message below, then tick it to include it in rotation.")
                    .foregroundStyle(.secondary)
            } else {
                List {
                    ForEach(savedStatuses) { item in
                        HStack {
                            Toggle(isOn: Binding(
                                get: { savedStatuses.first(where: { $0.id == item.id })?.isEnabled ?? false },
                                set: { setEnabled(item.id, enabled: $0) }
                            )) {
                                Text(item.text).lineLimit(1)
                            }
                            .toggleStyle(.checkbox)
                            if rotatingStatusID == item.id && rotationEnabled {
                                Text("Showing").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Send now") {
                                send(clear: false, text: item.text)
                            }
                            .accessibilityLabel("Send now: \(item.text)")
                            Button(selectedStatusID == item.id ? "Editing" : "Edit") {
                                selectedStatusID = item.id
                                message = item.text
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .frame(minHeight: 90, idealHeight: 130, maxHeight: 160)
            }
            HStack {
                Button("Save New") {
                    let item = SavedStatus(text: message)
                    savedStatuses.append(item)
                    StatusStore().save(savedStatuses)
                    selectedStatusID = item.id
                }
                .disabled(!ChatMessage.canSend(message))
                Button("Update") {
                    guard let index = savedStatuses.firstIndex(where: { $0.id == selectedStatusID }) else { return }
                    savedStatuses[index].text = message
                    StatusStore().save(savedStatuses)
                }
                .disabled(!savedStatuses.contains(where: { $0.id == selectedStatusID }) || !ChatMessage.canSend(message))
                Button("Delete") {
                    guard let index = savedStatuses.firstIndex(where: { $0.id == selectedStatusID }) else { return }
                    savedStatuses.remove(at: index)
                    selectedStatusID = nil
                    StatusStore().save(savedStatuses)
                }
                .disabled(!savedStatuses.contains(where: { $0.id == selectedStatusID }))
                Spacer()
                if rotationEnabled {
                    Text("Changes every \(StatusRotation.interval(rotationSeconds))s")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }

            Text("Chat message")
                .font(.headline)
            TextEditor(text: $message)
                .font(.body)
                .accessibilityLabel("Chat message")
                .frame(minHeight: 80)
                .border(.quaternary)

            HStack {
                Text("\(ChatMessage.length(draftOutput)) / \(ChatMessage.limit) UTF-16 units\(clockEnabled ? " (including clock)" : "")")
                    .foregroundStyle(ChatMessage.length(draftOutput) > ChatMessage.limit ? Color.red : Color.secondary)
                Spacer()
                Button("Clear VRChat Chatbox") { send(clear: true) }
                Button("Send") { send(clear: false) }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(!ChatMessage.canSend(draftOutput))
            }

            if message.utf8.contains(0) {
                Text("Messages cannot contain a null character.").foregroundStyle(.red)
            } else if ChatMessage.length(draftOutput) > ChatMessage.limit {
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
        .padding(24)
    }

    private func send(clear: Bool, text: String? = nil) {
        // A manual send takes over from rotation; the clock is controlled separately.
        rotationEnabled = false
        rotatingStatusID = nil
        if clear { lastSentMessage = "" }
        let date = Date()
        now = date
        let outgoingMessage = clear ? "" : (text ?? message)
        let output = ClockLine.compose(message: outgoingMessage, showClock: clockEnabled, at: date, format: clockFormat)
        guard clear || ChatMessage.canSend(output) else {
            isError = true
            status = "The combined message is empty or too long."
            return
        }
        if transmit(output, notify: !clear) {
            lastSentMessage = outgoingMessage
        }
    }

    private func setEnabled(_ id: UUID, enabled: Bool) {
        guard let index = savedStatuses.firstIndex(where: { $0.id == id }) else { return }
        savedStatuses[index].isEnabled = enabled
        StatusStore().save(savedStatuses)
    }

    private func startRotation() {
        let enabled = savedStatuses.filter(\.isEnabled)
        guard let first = enabled.first else { return }
        let date = Date()
        guard enabled.allSatisfy({ ChatMessage.canSend(ClockLine.compose(message: $0.text, showClock: clockEnabled, at: date, format: clockFormat)) }) else {
            isError = true
            status = "A selected message is too long for the current clock format. Shorten it or untick it."
            return
        }
        let output = ClockLine.compose(message: first.text, showClock: clockEnabled, at: date, format: clockFormat)
        if transmit(output, notify: false) {
            lastSentMessage = first.text
            rotatingStatusID = first.id
            lastRotationUptime = ProcessInfo.processInfo.systemUptime
            rotationEnabled = true
        }
    }

    private func stopRotation() {
        rotationEnabled = false
        rotatingStatusID = nil
        isError = false
        status = "Rotation stopped. The last message remains until cleared or it disappears in VRChat."
    }

    private func advanceRotation(at date: Date) {
        let enabled = savedStatuses.filter(\.isEnabled)
        guard !enabled.isEmpty else {
            rotationEnabled = false
            rotatingStatusID = nil
            lastSentMessage = ""
            let output = ClockLine.compose(message: "", showClock: clockEnabled, at: date, format: clockFormat)
            if transmit(output, notify: false) {
                status = "Rotation stopped because no messages are ticked."
            } else {
                clockEnabled = false
            }
            return
        }
        let uptime = ProcessInfo.processInfo.systemUptime
        let elapsed = uptime - (lastRotationUptime ?? uptime)
        var next = StatusRotation.next(enabled: enabled, currentID: rotatingStatusID,
                                       elapsed: elapsed, interval: rotationSeconds)
        // With one message, an explicit saved edit is picked up without repeatedly sending unchanged text.
        if next == nil, enabled.count == 1, enabled[0].text != lastSentMessage,
           elapsed >= Double(StatusRotation.interval(rotationSeconds)) {
            next = enabled[0]
        }
        guard let next else { return }
        let output = ClockLine.compose(message: next.text, showClock: clockEnabled, at: date, format: clockFormat)
        guard ChatMessage.canSend(output) else {
            rotationEnabled = false
            rotatingStatusID = nil
            clockEnabled = false
            isError = true
            status = "Rotation stopped: a selected message is too long for the current clock format."
            return
        }
        if transmit(output, notify: false) {
            lastSentMessage = next.text
            rotatingStatusID = next.id
            lastRotationUptime = uptime
        } else {
            rotationEnabled = false
            rotatingStatusID = nil
            clockEnabled = false
        }
    }

    private func setClock(_ enabled: Bool) {
        guard enabled != clockEnabled else { return }
        // Stopping must work even if the destination has since become invalid.
        if !enabled { clockEnabled = false }
        let date = Date()
        now = date
        if enabled && rotationEnabled && savedStatuses.filter(\.isEnabled).contains(where: {
            !ChatMessage.canSend(ClockLine.compose(message: $0.text, showClock: true, at: date, format: clockFormat))
        }) {
            isError = true
            status = "A selected message is too long to add the clock. Shorten it or untick it first."
            return
        }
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

    private func refreshOutput(at date: Date) {
        let output = ClockLine.compose(message: lastSentMessage, showClock: clockEnabled, at: date, format: clockFormat)
        guard ChatMessage.canSend(output) else {
            clockEnabled = false
            rotationEnabled = false
            rotatingStatusID = nil
            isError = true
            status = "Automatic updates stopped: the combined message is too long."
            return
        }
        guard ClockLine.refreshDue(output: output, lastSent: lastSentOutput,
                                   uptime: ProcessInfo.processInfo.systemUptime,
                                   lastSendUptime: lastSendUptime,
                                   keepaliveSeconds: keepaliveSeconds) else { return }
        if !transmit(output, notify: false) {
            clockEnabled = false
            rotationEnabled = false
            rotatingStatusID = nil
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
