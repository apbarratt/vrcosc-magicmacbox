import Foundation
import Combine

@MainActor
final class ChatboxSession: ObservableObject {
    @Published var message = ""
    @Published var status: String?
    @Published var isError = false
    @Published var savedStatuses = StatusStore().load()
    @Published var selectedStatusID: UUID?
    @Published var rotationEnabled = false
    @Published var rotatingStatusID: UUID?
    private var lastRotationUptime: TimeInterval?
    @Published var clockEnabled = false
    @Published var now = Date()
    private var lastSentMessage = ""
    @Published var lastSentOutput: String?
    private var lastSendUptime: TimeInterval?
    private var timer: AnyCancellable?

    var keepaliveSeconds: Int { UserDefaults.standard.object(forKey: ClockLine.keepaliveKey) as? Int ?? ClockLine.minimumKeepalive }
    var rotationSeconds: Int { UserDefaults.standard.object(forKey: StatusRotation.intervalKey) as? Int ?? StatusRotation.defaultInterval }
    var clockFormat: ClockFormat {
        let defaults = UserDefaults.standard
        return ClockFormat(prefix: defaults.string(forKey: ClockFormat.prefixKey) ?? ClockFormat.defaultPrefix,
                           use24Hour: defaults.object(forKey: ClockFormat.use24HourKey) as? Bool ?? true,
                           also12Hour: defaults.bool(forKey: ClockFormat.also12HourKey))
    }
    var draftOutput: String { ClockLine.compose(message: message, showClock: clockEnabled, at: now, format: clockFormat) }

    init() {
        timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()
            .sink { [weak self] date in
                MainActor.assumeIsolated { self?.tick(at: date) }
            }
    }

    private func tick(at date: Date) {
        guard clockEnabled || rotationEnabled else { return }
        now = date
        if rotationEnabled { advanceRotation(at: date) }
        if clockEnabled || rotationEnabled { refreshOutput(at: date) }
    }

    func send(clear: Bool, text: String? = nil) {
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

    func setEnabled(_ id: UUID, enabled: Bool) {
        guard let index = savedStatuses.firstIndex(where: { $0.id == id }) else { return }
        savedStatuses[index].isEnabled = enabled
        StatusStore().save(savedStatuses)
    }

    func startRotation() {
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

    func stopRotation() {
        rotationEnabled = false
        rotatingStatusID = nil
        isError = false
        status = "Rotation stopped. The last message remains until cleared or it disappears in VRChat."
    }

    func advanceRotation(at date: Date) {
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

    func setClock(_ enabled: Bool) {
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

    func refreshOutput(at date: Date) {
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
    func transmit(_ output: String, notify: Bool) -> Bool {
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
