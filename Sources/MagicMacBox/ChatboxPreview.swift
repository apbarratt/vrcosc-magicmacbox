import SwiftUI

/// An approximation of the last locally sent OSC output, not a live VRChat view.
struct ChatboxPreview: View {
    let message: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Chatbox preview")
                .font(.headline)
            GeometryReader { geometry in
                let avatarHeight = min(geometry.size.height * 0.45, 250)
                let bubbleBottom = avatarHeight * 0.93 + 24
                ZStack(alignment: .bottom) {
                    AvatarSilhouette()
                        .fill(Color(red: 0.48, green: 0.52, blue: 0.57))
                        .frame(width: min(geometry.size.width * 0.7, 205),
                               height: avatarHeight)
                        .accessibilityHidden(true)

                    if let message, !message.isEmpty {
                        VStack {
                            Spacer(minLength: 0)
                            Text(message)
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.white)
                                .multilineTextAlignment(.center)
                                .lineLimit(9)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color(red: 0.29, green: 0.33, blue: 0.39),
                                            in: RoundedRectangle(cornerRadius: 7))
                                .accessibilityLabel("Last locally sent chatbox message")
                                .accessibilityValue(message)
                        }
                        .padding(.horizontal, 18)
                        .padding(.bottom, bubbleBottom)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
                    }
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .bottom)
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel("VRChat chatbox preview")
        }
        .padding(20)
    }
}

private struct AvatarSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        let head = CGRect(x: width * 0.29, y: height * 0.07,
                          width: width * 0.42, height: height * 0.44)
        path.addEllipse(in: head)
        path.move(to: CGPoint(x: 0, y: height))
        path.addCurve(to: CGPoint(x: width * 0.32, y: height * 0.50),
                      control1: CGPoint(x: width * 0.01, y: height * 0.63),
                      control2: CGPoint(x: width * 0.19, y: height * 0.53))
        path.addCurve(to: CGPoint(x: width * 0.5, y: height * 0.56),
                      control1: CGPoint(x: width * 0.36, y: height * 0.49),
                      control2: CGPoint(x: width * 0.37, y: height * 0.56))
        path.addCurve(to: CGPoint(x: width * 0.68, y: height * 0.50),
                      control1: CGPoint(x: width * 0.63, y: height * 0.56),
                      control2: CGPoint(x: width * 0.64, y: height * 0.49))
        path.addCurve(to: CGPoint(x: width, y: height),
                      control1: CGPoint(x: width * 0.81, y: height * 0.53),
                      control2: CGPoint(x: width * 0.99, y: height * 0.63))
        path.closeSubpath()
        return path
    }
}
