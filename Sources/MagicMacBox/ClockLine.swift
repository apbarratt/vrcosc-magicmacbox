import Foundation

struct ClockFormat: Equatable {
    static let prefixKey = "clockPrefix"
    static let use24HourKey = "clockUse24Hour"
    static let also12HourKey = "clockAlso12Hour"
    static let defaultPrefix = "Local time:"

    var prefix = defaultPrefix
    var use24Hour = true
    var also12Hour = false
}

enum ClockLine {
    static let minimumKeepalive = 20
    static let maximumKeepalive = 300
    static let keepaliveKey = "clockKeepaliveSeconds"

    static func keepaliveInterval(_ seconds: Int) -> Int {
        min(max(seconds, minimumKeepalive), maximumKeepalive)
    }

    static func refreshDue(output: String, lastSent: String?, uptime: TimeInterval,
                           lastSendUptime: TimeInterval?, keepaliveSeconds: Int) -> Bool {
        guard let lastSendUptime else { return true }
        return output != lastSent || uptime - lastSendUptime >= Double(keepaliveInterval(keepaliveSeconds))
    }

    static func text(at date: Date, format: ClockFormat = ClockFormat(),
                     timeZone: TimeZone = .autoupdatingCurrent) -> String {
        let formatter = DateFormatter()
        // Fixed patterns ensure the explicit 12/24-hour choice overrides system preferences.
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = format.use24Hour ? "HH:mm" : "h:mm a"
        var time = formatter.string(from: date)
        if format.use24Hour && format.also12Hour {
            formatter.dateFormat = "h:mm a"
            time += " (\(formatter.string(from: date)))"
        }
        let zone = timeZone.abbreviation(for: date) ?? timeZone.identifier
        let separator = format.prefix.isEmpty || format.prefix.last?.isWhitespace == true ? "" : " "
        return "\(format.prefix)\(separator)\(time) \(zone)"
    }

    static func compose(message: String, showClock: Bool, at date: Date = Date(),
                        format: ClockFormat = ClockFormat(),
                        timeZone: TimeZone = .autoupdatingCurrent) -> String {
        guard showClock else { return message }
        let clock = text(at: date, format: format, timeZone: timeZone)
        return message.isEmpty ? clock : clock + "\n" + message
    }
}
