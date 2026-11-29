import Darwin
import Foundation

struct OSCDestination: Equatable {
    let address: String
    let port: Int

    init(address: String, port: String) throws {
        let address = address.trimmingCharacters(in: .whitespacesAndNewlines)
        var parsed = in_addr()
        guard !address.utf8.contains(0), address.withCString({ inet_pton(AF_INET, $0, &parsed) }) == 1 else {
            throw OSCChatboxError.invalidAddress
        }
        let port = port.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !port.isEmpty, port.utf8.allSatisfy({ (48...57).contains($0) }),
              let number = Int(port), (1...65535).contains(number) else {
            throw OSCChatboxError.invalidPort
        }
        self.address = address
        self.port = number
    }
}

struct DestinationStore {
    private let defaults: UserDefaults
    private let key = "oscDestination"

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    func load() -> OSCDestination? {
        guard let values = defaults.dictionary(forKey: key),
              let address = values["address"] as? String,
              let port = values["port"] as? Int else { return nil }
        return try? OSCDestination(address: address, port: String(port))
    }

    func save(_ destination: OSCDestination) {
        defaults.set(["address": destination.address, "port": destination.port], forKey: key)
    }
}
