import Foundation
import XCTest
@testable import MagicMacBox

final class ClockLineTests: XCTestCase {
    func testClockAndMessageBudget() throws {
        let date = Date(timeIntervalSince1970: 1_704_067_200) // 1 January 2024 UTC
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
        let locale = Locale(identifier: "en_GB")
        let clock = ClockLine.text(at: date, locale: locale, timeZone: zone)
        XCTAssertTrue(clock.contains("00:00"))
        XCTAssertTrue(clock.contains("GMT"))
        XCTAssertEqual(ClockLine.compose(message: "hello", showClock: true, at: date, locale: locale, timeZone: zone), clock + "\nhello")
        XCTAssertEqual(ClockLine.compose(message: "", showClock: true, at: date, locale: locale, timeZone: zone), clock)
        XCTAssertEqual(ClockLine.compose(message: "hello", showClock: false, at: date, locale: locale, timeZone: zone), "hello")
        let capacity = ChatMessage.limit - ChatMessage.length(clock) - 1
        XCTAssertTrue(ChatMessage.canSend(ClockLine.compose(message: String(repeating: "x", count: capacity), showClock: true, at: date, locale: locale, timeZone: zone)))
        XCTAssertFalse(ChatMessage.canSend(ClockLine.compose(message: String(repeating: "x", count: capacity + 1), showClock: true, at: date, locale: locale, timeZone: zone)))
    }

    func testSummerTimeZone() throws {
        let date = Date(timeIntervalSince1970: 1_719_792_000) // 1 July 2024 UTC
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
        let line = ClockLine.text(at: date, locale: Locale(identifier: "en_GB"), timeZone: zone)
        XCTAssertTrue(line.contains("BST"))
    }

    func testRefreshOnChangeOrKeepaliveDeadline() {
        XCTAssertTrue(ClockLine.refreshDue(output: "a", lastSent: nil, uptime: 100, lastSendUptime: nil, keepaliveSeconds: 20))
        XCTAssertFalse(ClockLine.refreshDue(output: "a", lastSent: "a", uptime: 119.9, lastSendUptime: 100, keepaliveSeconds: 20))
        XCTAssertTrue(ClockLine.refreshDue(output: "a", lastSent: "a", uptime: 120, lastSendUptime: 100, keepaliveSeconds: 20))
        XCTAssertTrue(ClockLine.refreshDue(output: "b", lastSent: "a", uptime: 101, lastSendUptime: 100, keepaliveSeconds: 20))
        XCTAssertFalse(ClockLine.refreshDue(output: "a", lastSent: "a", uptime: 120, lastSendUptime: 100, keepaliveSeconds: 30))
        XCTAssertEqual(ClockLine.keepaliveInterval(0), 20)
        XCTAssertEqual(ClockLine.keepaliveInterval(500), 300)
    }
}
