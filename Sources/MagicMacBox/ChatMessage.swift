import Foundation

enum ChatMessage {
    static let limit = 144

    // VRChat uses Unity/.NET strings; count UTF-16 units to avoid sending beyond its limit.
    static func length(_ text: String) -> Int { text.utf16.count }

    static func canSend(_ text: String) -> Bool {
        !text.isEmpty && length(text) <= limit && !text.utf8.contains(0)
    }
}
