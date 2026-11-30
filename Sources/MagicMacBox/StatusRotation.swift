import Foundation

enum StatusRotation {
    static let intervalKey = "statusRotationSeconds"
    static let defaultInterval = 5
    static let intervalRange = 3...60

    static func interval(_ value: Int) -> Int {
        min(max(value, intervalRange.lowerBound), intervalRange.upperBound)
    }

    /// The current entry stays visible until the interval elapses; removed entries advance immediately.
    static func next(enabled: [SavedStatus], currentID: UUID?, elapsed: TimeInterval,
                     interval: Int) -> SavedStatus? {
        guard !enabled.isEmpty else { return nil }
        guard let currentID, let index = enabled.firstIndex(where: { $0.id == currentID }) else {
            return enabled.first
        }
        guard enabled.count > 1, elapsed >= Double(Self.interval(interval)) else { return nil }
        return enabled[(index + 1) % enabled.count]
    }
}
