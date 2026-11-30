import XCTest
@testable import MagicMacBox

final class StatusRotationTests: XCTestCase {
    func testSequentialRotationWrapAndSelectionChanges() {
        let a = SavedStatus(text: "A", isEnabled: true)
        let b = SavedStatus(text: "B", isEnabled: true)
        let c = SavedStatus(text: "C", isEnabled: true)
        XCTAssertNil(StatusRotation.next(enabled: [], currentID: nil, elapsed: 0, interval: 5))
        XCTAssertEqual(StatusRotation.next(enabled: [a, b, c], currentID: nil, elapsed: 0, interval: 5), a)
        XCTAssertNil(StatusRotation.next(enabled: [a, b, c], currentID: a.id, elapsed: 4.9, interval: 5))
        XCTAssertEqual(StatusRotation.next(enabled: [a, b, c], currentID: a.id, elapsed: 5, interval: 5), b)
        XCTAssertEqual(StatusRotation.next(enabled: [a, c], currentID: a.id, elapsed: 5, interval: 5), c)
        XCTAssertEqual(StatusRotation.next(enabled: [a, c], currentID: c.id, elapsed: 5, interval: 5), a)
        XCTAssertEqual(StatusRotation.next(enabled: [a, c], currentID: b.id, elapsed: 0, interval: 5), a)
        XCTAssertNil(StatusRotation.next(enabled: [a], currentID: a.id, elapsed: 60, interval: 5))
    }

    func testIntervalBounds() {
        XCTAssertEqual(StatusRotation.interval(1), 3)
        XCTAssertEqual(StatusRotation.interval(100), 60)
        XCTAssertEqual(StatusRotation.interval(5), 5)
    }
}
