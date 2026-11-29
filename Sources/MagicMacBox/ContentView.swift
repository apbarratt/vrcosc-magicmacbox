import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            VStack(alignment: .leading, spacing: 8) {
                Text("MagicMacBox")
                    .font(.largeTitle)
                    .fontWeight(.semibold)

                Text("A macOS companion for sending messages to VRChat over your local network.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            Divider()

            HStack(spacing: 12) {
                Image(systemName: "circle.dashed")
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 3) {
                    Text("Not configured")
                        .fontWeight(.medium)
                    Text("OSC destination setup and chat composition are the next MVP steps.")
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.quaternary, in: RoundedRectangle(cornerRadius: 12))

            Spacer()

            Text("MagicMacBox runs on this Mac and sends OSC to VRChat on another device on your LAN.")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(32)
    }
}
