import Darwin
import Foundation

enum OSCChatboxError: Error, LocalizedError {
    case embeddedNull
    case invalidAddress
    case invalidPort
    case systemCall(String, Int32)

    var errorDescription: String? {
        switch self {
        case .embeddedNull: "Messages cannot contain a null character."
        case .invalidAddress: "Enter a valid IPv4 address."
        case .invalidPort: "Enter a port between 1 and 65535."
        case let .systemCall(operation, code): "\(operation) failed: \(String(cString: strerror(code)))."
        }
    }
}

enum OSCChatbox {
    /// VRChat accepts UTF-8 text, followed by send-immediately and notification flags.
    static func encode(_ message: String, notify: Bool = true) throws -> Data {
        guard !message.utf8.contains(0) else { throw OSCChatboxError.embeddedNull }
        var data = Data()
        appendString("/chatbox/input", to: &data)
        appendString(notify ? ",sTT" : ",sTF", to: &data)
        appendString(message, to: &data)
        return data
    }

    private static func appendString(_ string: String, to data: inout Data) {
        data.append(contentsOf: string.utf8)
        data.append(0)
        while data.count % 4 != 0 { data.append(0) }
    }

    /// Returns after the local UDP send; this does not confirm receipt by VRChat.
    static func send(_ message: String, to host: String, port: Int, notify: Bool = true) throws {
        let packet = try encode(message, notify: notify)
        guard (1...65535).contains(port) else { throw OSCChatboxError.invalidPort }
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = in_port_t(port).bigEndian
        guard host.withCString({ inet_pton(AF_INET, $0, &address.sin_addr) }) == 1 else {
            throw OSCChatboxError.invalidAddress
        }
        let fd = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard fd >= 0 else { throw OSCChatboxError.systemCall("Opening UDP socket", errno) }
        defer { close(fd) }
        let sent = packet.withUnsafeBytes { bytes in
            withUnsafePointer(to: &address) { pointer in
                pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    sendto(fd, bytes.baseAddress, bytes.count, 0, $0, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
        }
        guard sent == packet.count else {
            throw OSCChatboxError.systemCall("Sending UDP packet", sent < 0 ? errno : EIO)
        }
    }
}
