import SwiftUI

struct ContentView: View {
    @ObservedObject var model: ChatboxSession

    var body: some View {
        HStack(spacing: 0) {
            controls
                .frame(minWidth: 500, maxWidth: .infinity, maxHeight: .infinity)
            Divider()
            ChatboxPreview(message: model.lastSentOutput)
                .frame(minWidth: 280, idealWidth: 330, maxWidth: 380, maxHeight: .infinity)
        }
    }

    private var controls: some View {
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

            Toggle("Show local time in VRChat", isOn: Binding(
                get: { model.clockEnabled }, set: { model.setClock($0) }
            ))
            if model.clockEnabled {
                Text("\(ClockLine.text(at: model.now, format: model.clockFormat)) · keepalive every \(ClockLine.keepaliveInterval(model.keepaliveSeconds)) seconds")
                    .font(.footnote).foregroundStyle(.secondary)
            }

            HStack {
                Text("Saved messages").font(.headline)
                Spacer()
                Button(model.rotationEnabled ? "Stop Rotation" : "Start Rotation") {
                    if model.rotationEnabled { model.stopRotation() } else { model.startRotation() }
                }
                .disabled(!model.rotationEnabled && !model.savedStatuses.contains(where: \.isEnabled))
            }
            if model.savedStatuses.isEmpty {
                Text("Save a message below, then tick it to include it in rotation.")
                    .foregroundStyle(.secondary)
            } else {
                List {
                    ForEach(model.savedStatuses) { item in
                        HStack {
                            Toggle(isOn: Binding(
                                get: { model.savedStatuses.first(where: { $0.id == item.id })?.isEnabled ?? false },
                                set: { model.setEnabled(item.id, enabled: $0) }
                            )) {
                                Text(item.text).lineLimit(1)
                            }
                            .toggleStyle(.checkbox)
                            if model.rotatingStatusID == item.id && model.rotationEnabled {
                                Text("Showing").font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Send now") {
                                model.send(clear: false, text: item.text)
                            }
                            .accessibilityLabel("Send now: \(item.text)")
                            Button(model.selectedStatusID == item.id ? "Editing" : "Edit") {
                                model.selectedStatusID = item.id
                                model.message = item.text
                            }
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .frame(minHeight: 90, idealHeight: 130, maxHeight: 160)
            }
            HStack {
                Button("Save New") {
                    let item = SavedStatus(text: model.message)
                    model.savedStatuses.append(item)
                    StatusStore().save(model.savedStatuses)
                    model.selectedStatusID = item.id
                }
                .disabled(!ChatMessage.canSend(model.message))
                Button("Update") {
                    guard let index = model.savedStatuses.firstIndex(where: { $0.id == model.selectedStatusID }) else { return }
                    model.savedStatuses[index].text = model.message
                    StatusStore().save(model.savedStatuses)
                }
                .disabled(!model.savedStatuses.contains(where: { $0.id == model.selectedStatusID }) || !ChatMessage.canSend(model.message))
                Button("Delete") {
                    guard let index = model.savedStatuses.firstIndex(where: { $0.id == model.selectedStatusID }) else { return }
                    model.savedStatuses.remove(at: index)
                    model.selectedStatusID = nil
                    StatusStore().save(model.savedStatuses)
                }
                .disabled(!model.savedStatuses.contains(where: { $0.id == model.selectedStatusID }))
                Spacer()
                if model.rotationEnabled {
                    Text("Changes every \(StatusRotation.interval(model.rotationSeconds))s")
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }

            Text("Chat message")
                .font(.headline)
            TextEditor(text: $model.message)
                .font(.body)
                .accessibilityLabel("Chat message")
                .frame(minHeight: 80)
                .border(.quaternary)

            HStack {
                Text("\(ChatMessage.length(model.draftOutput)) / \(ChatMessage.limit) UTF-16 units\(model.clockEnabled ? " (including clock)" : "")")
                    .foregroundStyle(ChatMessage.length(model.draftOutput) > ChatMessage.limit ? Color.red : Color.secondary)
                Spacer()
                Button("Clear VRChat Chatbox") { model.send(clear: true) }
                Button("Send") { model.send(clear: false) }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(!ChatMessage.canSend(model.draftOutput))
            }

            if model.message.utf8.contains(0) {
                Text("Messages cannot contain a null character.").foregroundStyle(.red)
            } else if ChatMessage.length(model.draftOutput) > ChatMessage.limit {
                Text("Combined message is too long for VRChat. Shorten it before sending.").foregroundStyle(.red)
            }
            if let status = model.status {
                Text(status).foregroundStyle(model.isError ? Color.red : Color.secondary)
                    .textSelection(.enabled)
            }

            Spacer()

            Text("Set your VRChat device’s address in MagicMacBox → Settings.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(24)
    }

}
