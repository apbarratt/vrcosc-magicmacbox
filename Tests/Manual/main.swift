import Foundation

guard CommandLine.arguments.count == 4, let port = Int(CommandLine.arguments[2]) else {
    fputs("Usage: osc-chatbox-test <VRChat IPv4 address> <port> <message>\n", stderr)
    exit(2)
}

do {
    try OSCChatbox.send(CommandLine.arguments[3], to: CommandLine.arguments[1], port: port)
    print("Sent locally over UDP. Check VRChat; delivery is not confirmed by UDP.")
} catch {
    fputs("\(error.localizedDescription)\n", stderr)
    exit(1)
}
