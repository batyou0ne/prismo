import SwiftUI

/// Big glowing pill used for primary actions.
struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.headline)
            .foregroundStyle(Color(hex: 0x1B1033))
            .padding(.vertical, 16)
            .frame(maxWidth: 280)
            .background(
                Capsule().fill(
                    LinearGradient(colors: [Color(hex: 0xFFE08A), Palette.accent],
                                   startPoint: .top, endPoint: .bottom)
                )
            )
            .shadow(color: Palette.accent.opacity(0.45), radius: 16, y: 4)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Quiet glass pill for secondary actions.
struct GlassButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Typography.headline)
            .foregroundStyle(Palette.textPrimary)
            .padding(.vertical, 14)
            .frame(maxWidth: 280)
            .background(Capsule().fill(.white.opacity(configuration.isPressed ? 0.16 : 0.1)))
            .overlay(Capsule().stroke(.white.opacity(0.18), lineWidth: 1))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

/// Round icon button for the top bar.
struct IconButton: View {
    let systemName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Palette.textPrimary)
                .frame(width: 44, height: 44)
                .background(Circle().fill(.white.opacity(0.08)))
        }
        .buttonStyle(.plain)
    }
}
