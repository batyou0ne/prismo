import SwiftUI

/// Dimmed backdrop with a frosted card in the middle.
struct OverlayCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .contentShape(Rectangle())
            VStack(spacing: 16) { content }
                .padding(24)
                .frame(maxWidth: 340)
                .background(
                    RoundedRectangle(cornerRadius: 28, style: .continuous)
                        .fill(.ultraThinMaterial)
                        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(.white.opacity(0.15), lineWidth: 1))
                )
                .padding(.horizontal, 24)
        }
    }
}
