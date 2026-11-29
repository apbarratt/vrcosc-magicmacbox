import Foundation
import XCTest
@testable import MagicMacBox

final class ClockLineTests: XCTestCase {
    func testClockAndMessageBudget() throws {
        let date = Date(timeIntervalSince1970: 1_704_067_200) // 1 January 2024 UTC
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
        let clock = ClockLine.text(at: date, timeZone: zone)
        XCTAssertTrue(clock.contains("00:00"))
        XCTAssertTrue(clock.contains("GMT"))
        XCTAssertEqual(ClockLine.compose(message: "hello", showClock: true, at: date, timeZone: zone), clock + "\nhello")
        XCTAssertEqual(ClockLine.compose(message: "", showClock: true, at: date, timeZone: zone), clock)
        XCTAssertEqual(ClockLine.compose(message: "hello", showClock: false, at: date, timeZone: zone), "hello")
        let capacity = ChatMessage.limit - ChatMessage.length(clock) - 1
        XCTAssertTrue(ChatMessage.canSend(ClockLine.compose(message: String(repeating: "x", count: capacity), showClock: true, at: date, timeZone: zone)))
        XCTAssertFalse(ChatMessage.canSend(ClockLine.compose(message: String(repeating: "x", count: capacity + 1), showClock: true, at: date, timeZone: zone)))
    }

    func testSummerTimeZone() throws {
        let date = Date(timeIntervalSince1970: 1_719_792_000) // 1 July 2024 UTC
        let zone = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
        let line = ClockLine.text(at: date, timeZone: zone)
        XCTAssertTrue(line.contains("BST"))
    }

    func testExplicitFormatsAtMidnightAndNoon() throws {
        let zone = try XCTUnwrap(TimeZone(secondsFromGMT: 0))
        let midnight = Date(timeIntervalSince1970: 1_704_067_200)
        let noon = midnight.addingTimeInterval(12 * 3600)
        XCTAssertEqual(ClockLine.text(at: midnight, format: ClockFormat(prefix: "", use24Hour: true, also12Hour: false), timeZone: zone), "00:00 GMT")
        XCTAssertEqual(ClockLine.text(at: midnight, format: ClockFormat(prefix: "Time:", use24Hour: false, also12Hour: true), timeZone: zone), "Time: 12:00 AM GMT")
        XCTAssertEqual(ClockLine.text(at: noon, format: ClockFormat(prefix: "", use24Hour: false, also12Hour: false), timeZone: zone), "12:00 PM GMT")
        XCTAssertEqual(ClockLine.text(at: noon, format: ClockFormat(prefix: "Time: ", use24Hour: true, also12Hour: true), timeZone: zone), "Time: 12:00 (12:00 PM) GMT")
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
