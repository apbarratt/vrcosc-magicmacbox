import Foundation
import XCTest
@testable import MagicMacBox

final class OSCDestinationTests: XCTestCase {
    func testValidation() throws {
        XCTAssertEqual(try OSCDestination(address: " 192.168.0.23 ", port: "9000"),
                       try OSCDestination(address: "192.168.0.23", port: "9000"))
        for address in ["", "example.com", "256.1.1.1", "1.2.3.4\0x"] {
            XCTAssertThrowsError(try OSCDestination(address: address, port: "9000"))
        }
        for port in ["", "0", "65536", "-1", "+1", "1.5", "abc"] {
            XCTAssertThrowsError(try OSCDestination(address: "192.168.0.23", port: port))
        }
        XCTAssertEqual(try OSCDestination(address: "127.0.0.1", port: "65535").port, 65535)
    }

    func testPersistenceAndInvalidStoredValues() throws {
        let suite = "MagicMacBoxTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = DestinationStore(defaults: defaults)
        XCTAssertNil(store.load())
        let value = try OSCDestination(address: "192.168.0.23", port: "9000")
        store.save(value)
        XCTAssertEqual(DestinationStore(defaults: try XCTUnwrap(UserDefaults(suiteName: suite))).load(), value)
        defaults.set(["address": "not an IP", "port": 9000], forKey: "oscDestination")
        XCTAssertNil(store.load())
    }
}
