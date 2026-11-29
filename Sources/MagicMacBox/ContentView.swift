import SwiftUI

struct ContentView: View {
    @State private var message = ""
    @State private var status: String?
    @State private var isError = false
    @State private var savedStatuses: [String] = []
    @State private var selectedStatus = -1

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

            HStack {
                Picker("Saved status", selection: $selectedStatus) {
                    Text("Choose a status").tag(-1)
                    ForEach(savedStatuses.indices, id: \.self) { index in
                        Text(savedStatuses[index]).lineLimit(1).tag(index)
                    }
                }
                .onChange(of: selectedStatus) { _, index in
                    if savedStatuses.indices.contains(index) { message = savedStatuses[index] }
                }
                Button("Save New") {
                    savedStatuses.append(message)
                    StatusStore().save(savedStatuses)
                    selectedStatus = savedStatuses.count - 1
                }
                .disabled(!ChatMessage.canSend(message))
                Button("Update") {
                    guard savedStatuses.indices.contains(selectedStatus) else { return }
                    savedStatuses[selectedStatus] = message
                    StatusStore().save(savedStatuses)
                }
                .disabled(!savedStatuses.indices.contains(selectedStatus) || !ChatMessage.canSend(message))
                Button("Delete") {
                    guard savedStatuses.indices.contains(selectedStatus) else { return }
                    let index = selectedStatus
                    selectedStatus = -1
                    savedStatuses.remove(at: index)
                    StatusStore().save(savedStatuses)
                }
                .disabled(!savedStatuses.indices.contains(selectedStatus))
            }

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
        .onAppear { savedStatuses = StatusStore().load() }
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
