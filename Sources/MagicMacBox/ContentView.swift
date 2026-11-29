import SwiftUI

struct ContentView: View {
    @State private var message = ""
    @State private var status: String?
    @State private var isError = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("MagicMacBox")
                    .font(.largeTitle)
                    .fontWeight(.semibold)

                Text("A macOS companion for sending messages to VRChat over your local network.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            Divider()

            Text("Chat message")
                .font(.headline)
            TextEditor(text: $message)
                .font(.body)
                .accessibilityLabel("Chat message")
                .frame(minHeight: 120)
                .border(.quaternary)

            HStack {
                Text("\(ChatMessage.length(message)) / \(ChatMessage.limit) UTF-16 units")
                    .foregroundStyle(ChatMessage.length(message) > ChatMessage.limit ? Color.red : Color.secondary)
                Spacer()
                Button("Clear VRChat Chatbox") { send(clear: true) }
                Button("Send") { send(clear: false) }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(!ChatMessage.canSend(message))
            }

            if message.utf8.contains(0) {
                Text("Messages cannot contain a null character.").foregroundStyle(.red)
            } else if ChatMessage.length(message) > ChatMessage.limit {
                Text("Message is too long for VRChat. Shorten it before sending.").foregroundStyle(.red)
            }
            if let status {
                Text(status).foregroundStyle(isError ? Color.red : Color.secondary)
                    .textSelection(.enabled)
            }

            Spacer()

            Text("Set your VRChat device’s address in MagicMacBox → Settings.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(32)
    }

    private func send(clear: Bool) {
        guard let destination = DestinationStore().load() else {
            isError = true
            status = "No valid OSC destination is saved. Open MagicMacBox → Settings to configure one."
            return
        }
        do {
            try OSCChatbox.send(clear ? "" : message, to: destination.address, port: destination.port, notify: !clear)
            isError = false
            status = "Sent from this Mac to \(destination.address):\(destination.port). UDP does not confirm delivery to VRChat."
        } catch {
            isError = true
            status = "Could not send: \(error.localizedDescription)"
        }
    }
}
