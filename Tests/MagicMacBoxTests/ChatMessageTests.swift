import XCTest
@testable import MagicMacBox

final class ChatMessageTests: XCTestCase {
    func testMessageBoundaries() {
        XCTAssertFalse(ChatMessage.canSend(""))
        XCTAssertTrue(ChatMessage.canSend(String(repeating: "a", count: 144)))
        XCTAssertFalse(ChatMessage.canSend(String(repeating: "a", count: 145)))
        XCTAssertEqual(ChatMessage.length("😀"), 2)
        XCTAssertTrue(ChatMessage.canSend(String(repeating: "😀", count: 72)))
        XCTAssertFalse(ChatMessage.canSend(String(repeating: "😀", count: 73)))
        XCTAssertFalse(ChatMessage.canSend("a\0b"))
    }
}
