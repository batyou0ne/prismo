import SwiftUI

/// Plum-to-midnight gradient with slow drifting glows behind the board.
struct AuroraBackground: View {
    var animated: Bool

    var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.backgroundTop, Palette.backgroundBottom],
                           startPoint: .top, endPoint: .bottom)
            if animated {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { context in
                    glows(time: context.date.timeIntervalSinceReferenceDate)
                }
            } else {
                glows(time: 0)
            }
        }
    }

    private func glows(time t: Double) -> some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack {
                glow(Color(hex: 0x9B5DE5), size: w * 1.1)
                    .position(x: w * (0.25 + 0.08 * sin(t * 0.13)), y: h * (0.32 + 0.05 * cos(t * 0.11)))
                glow(Color(hex: 0x4CC9F0), size: w * 0.9)
                    .position(x: w * (0.8 + 0.07 * cos(t * 0.09)), y: h * (0.55 + 0.06 * sin(t * 0.12)))
                glow(Color(hex: 0xFF6B6B), size: w * 0.7)
                    .position(x: w * (0.4 + 0.1 * sin(t * 0.07)), y: h * (0.9 + 0.04 * cos(t * 0.1)))
            }
        }
        .allowsHitTesting(false)
    }

    private func glow(_ color: Color, size: CGFloat) -> some View {
        Circle()
            .fill(RadialGradient(colors: [color.opacity(0.28), color.opacity(0)],
                                 center: .center, startRadius: 0, endRadius: size / 2))
            .frame(width: size, height: size)
            .blendMode(.screen)
    }
}
