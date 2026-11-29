import Foundation
import XCTest
@testable import MagicMacBox

final class StatusStoreTests: XCTestCase {
    func testStatusesPersistInOrderAndCanBeEditedOrRemoved() throws {
        let suite = "MagicMacBoxTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = StatusStore(defaults: defaults)
        XCTAssertEqual(store.load(), [])
        store.save(["Hello", "Away"])
        let reloaded = StatusStore(defaults: try XCTUnwrap(UserDefaults(suiteName: suite)))
        XCTAssertEqual(reloaded.load(), ["Hello", "Away"])
        store.save(["Back soon"])
        XCTAssertEqual(reloaded.load(), ["Back soon"])
        store.save([])
        XCTAssertEqual(reloaded.load(), [])
    }
}
