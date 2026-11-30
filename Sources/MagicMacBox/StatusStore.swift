import Foundation

struct SavedStatus: Codable, Identifiable, Equatable {
    var id: UUID = UUID()
    var text: String
    var isEnabled = false
}

struct StatusStore {
    private let defaults: UserDefaults
    private let key = "savedStatusesV2"
    private let legacyKey = "savedStatuses"

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func load() -> [SavedStatus] {
        if let data = defaults.data(forKey: key) {
            return (try? JSONDecoder().decode([SavedStatus].self, from: data)) ?? []
        }
        // Keep the original values intact until the user changes the list.
        return (defaults.stringArray(forKey: legacyKey) ?? []).map { SavedStatus(text: $0) }
    }

    func save(_ statuses: [SavedStatus]) {
        guard let data = try? JSONEncoder().encode(statuses) else { return }
        defaults.set(data, forKey: key)
    }
}
