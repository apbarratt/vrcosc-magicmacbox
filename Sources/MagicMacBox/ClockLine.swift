import Foundation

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

    static func text(at date: Date, locale: Locale = .autoupdatingCurrent,
                     timeZone: TimeZone = .autoupdatingCurrent) -> String {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate("jm")
        let zone = timeZone.abbreviation(for: date) ?? timeZone.identifier
        return "Local time: \(formatter.string(from: date)) \(zone)"
    }

    static func compose(message: String, showClock: Bool, at date: Date = Date(),
                        locale: Locale = .autoupdatingCurrent,
                        timeZone: TimeZone = .autoupdatingCurrent) -> String {
        guard showClock else { return message }
        let clock = text(at: date, locale: locale, timeZone: timeZone)
        return message.isEmpty ? clock : clock + "\n" + message
    }
}
