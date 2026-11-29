import Darwin
import Foundation
import XCTest
@testable import MagicMacBox

final class OSCChatboxTests: XCTestCase {
    func testEncodingAndPadding() throws {
        let expected: [UInt8] = Array("/chatbox/input".utf8) + [0, 0] +
            Array(",sTT".utf8) + [0, 0, 0, 0] + Array("Hi".utf8) + [0, 0]
        XCTAssertEqual(try OSCChatbox.encode("Hi"), Data(expected))
        XCTAssertEqual(try OSCChatbox.encode("é", notify: false).suffix(4), Data([0xc3, 0xa9, 0, 0]))
        XCTAssertEqual(try OSCChatbox.encode("abcd", notify: false)[16...19], Data(",sTF".utf8))
        XCTAssertEqual(try OSCChatbox.encode("abcd").suffix(8), Data([97, 98, 99, 100, 0, 0, 0, 0]))
        XCTAssertThrowsError(try OSCChatbox.encode("a\0b"))
    }

    func testUDPDeliveryToLoopback() throws {
        let fd = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        XCTAssertGreaterThanOrEqual(fd, 0)
        guard fd >= 0 else { return }
        defer { close(fd) }
        var timeout = timeval(tv_sec: 2, tv_usec: 0)
        XCTAssertEqual(setsockopt(fd, SOL_SOCKET, SO_RCVTIMEO, &timeout, socklen_t(MemoryLayout<timeval>.size)), 0)
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_addr.s_addr = in_addr_t(INADDR_LOOPBACK).bigEndian
        let result = withUnsafePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.bind(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) } }
        XCTAssertEqual(result, 0)
        guard result == 0 else { return }
        var length = socklen_t(MemoryLayout<sockaddr_in>.size)
        XCTAssertEqual(withUnsafeMutablePointer(to: &address) { $0.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(fd, $0, &length) } }, 0)
        try OSCChatbox.send("Hello", to: "127.0.0.1", port: Int(UInt16(bigEndian: address.sin_port)))
        var buffer = [UInt8](repeating: 0, count: 1024)
        let count = recv(fd, &buffer, buffer.count, 0)
        XCTAssertGreaterThan(count, 0)
        if count > 0 { XCTAssertEqual(Data(buffer.prefix(count)), try OSCChatbox.encode("Hello")) }
    }

    func testInvalidDestination() {
        XCTAssertThrowsError(try OSCChatbox.send("Hi", to: "invalid", port: 9000))
        XCTAssertThrowsError(try OSCChatbox.send("Hi", to: "127.0.0.1", port: 0))
    }
}
