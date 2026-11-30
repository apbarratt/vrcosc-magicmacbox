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
        let first = SavedStatus(text: "Hello", isEnabled: true)
        let second = SavedStatus(text: "Away")
        store.save([first, second])
        let reloaded = StatusStore(defaults: try XCTUnwrap(UserDefaults(suiteName: suite)))
        XCTAssertEqual(reloaded.load(), [first, second])
        let edited = SavedStatus(id: first.id, text: "Back soon", isEnabled: true)
        store.save([edited])
        XCTAssertEqual(reloaded.load(), [edited])
        store.save([])
        XCTAssertEqual(reloaded.load(), [])
    }

    func testLegacyStatusesArePreservedAndDefaultToDisabled() throws {
        let suite = "MagicMacBoxTests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(["Hello", "Away", "Hello"], forKey: "savedStatuses")
        let store = StatusStore(defaults: defaults)
        var migrated = store.load()
        XCTAssertEqual(migrated.map(\.text), ["Hello", "Away", "Hello"])
        XCTAssertTrue(migrated.allSatisfy { !$0.isEnabled })
        XCTAssertEqual(Set(migrated.map(\.id)).count, 3)
        migrated[1].isEnabled = true
        store.save(migrated)
        XCTAssertEqual(store.load(), migrated)
        store.save([])
        XCTAssertEqual(store.load(), [])
        XCTAssertEqual(defaults.stringArray(forKey: "savedStatuses"), ["Hello", "Away", "Hello"])
    }
}
