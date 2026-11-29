import Foundation

struct StatusStore {
    private let defaults: UserDefaults
    private let key = "savedStatuses"

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func load() -> [String] { defaults.stringArray(forKey: key) ?? [] }

    func save(_ statuses: [String]) { defaults.set(statuses, forKey: key) }
}
