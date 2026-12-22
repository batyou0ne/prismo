import SwiftUI

/// Floating text that pops, rises and fades.
struct ScorePopupView: View {
    let popup: ScorePopup

    private struct Anim {
        var scale = 0.4
        var y = 0.0
        var opacity = 0.0
    }

    var body: some View {
        text
            .keyframeAnimator(initialValue: Anim(), repeating: false) { content, v in
                content
                    .scaleEffect(v.scale)
                    .offset(y: v.y)
                    .opacity(v.opacity)
            } keyframes: { _ in
                let wait = max(0.001, popup.delay)
                KeyframeTrack(\.scale) {
                    LinearKeyframe(0.4, duration: wait)
                    SpringKeyframe(1.18, duration: 0.18)
                    SpringKeyframe(1.0, duration: 0.2)
                }
                KeyframeTrack(\.opacity) {
                    LinearKeyframe(0, duration: wait)
                    LinearKeyframe(1, duration: 0.08)
                    LinearKeyframe(1, duration: 0.6)
                    LinearKeyframe(0, duration: 0.3)
                }
                KeyframeTrack(\.y) {
                    LinearKeyframe(0, duration: wait + 0.25)
                    CubicKeyframe(-46, duration: 0.8)
                }
            }
            .position(popup.position)
            .allowsHitTesting(false)
    }

    @ViewBuilder private var text: some View {
        switch popup.style {
        case .points:
            Text(popup.text)
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
        case .harmony:
            Text(popup.text)
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(Palette.prismGradient)
                .shadow(color: Palette.meterEnd.opacity(0.7), radius: 8)
        case .combo:
            Text(popup.text)
                .font(.system(size: 20, weight: .heavy, design: .rounded))
                .foregroundStyle(Color(hex: 0x4CC9F0))
        case .perfect:
            Text(popup.text)
                .font(.system(size: 44, weight: .black, design: .rounded))
                .foregroundStyle(Palette.prismGradient)
                .shadow(color: .white.opacity(0.6), radius: 12)
        case .best:
            Text(popup.text)
                .font(.system(size: 22, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.accent)
        }
    }
}
