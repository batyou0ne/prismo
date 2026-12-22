import SwiftUI
import PrismoEngine

/// Thin glowing bar that fills with Harmony clears and combos,
/// with the held power's button at its right end.
struct PrismMeterView: View {
    let model: GameViewModel

    var body: some View {
        HStack(spacing: 12) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.08))
                    Capsule()
                        .fill(Palette.prismGradient)
                        .frame(width: max(8, geo.size.width * model.state.meterProgress))
                        .shadow(color: Palette.meterEnd.opacity(0.6), radius: 6)
                        .animation(.spring(response: 0.5, dampingFraction: 0.8), value: model.state.meter)
                }
            }
            .frame(height: 10)

            PowerButton(model: model)
        }
        .frame(height: 44)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Prism meter \(Int(model.state.meterProgress * 100)) percent")
    }
}

struct PowerButton: View {
    let model: GameViewModel
    @State private var glow = false

    var body: some View {
        let power = model.state.heldPower
        let active = model.interaction != .idle
        Button {
            model.activatePower()
        } label: {
            ZStack {
                Circle()
                    .fill(power == nil ? AnyShapeStyle(Color.white.opacity(0.06)) : AnyShapeStyle(Palette.prismGradient))
                    .opacity(power == nil ? 1 : 0.9)
                Image(systemName: power.map(PowerInfo.icon) ?? "sparkle")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(power == nil ? Palette.textSecondary : Color(hex: 0x1B1033))
            }
            .frame(width: 44, height: 44)
            .shadow(color: power == nil ? .clear : Palette.meterEnd.opacity(glow ? 0.9 : 0.3), radius: glow ? 14 : 6)
            .overlay(Circle().stroke(active ? Color.white : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .disabled(power == nil)
        .onAppear {
            withAnimation(.easeInOut(duration: 1.1).repeatForever(autoreverses: true)) { glow = true }
        }
        .accessibilityLabel(power.map { "Use \(PowerInfo.name($0))" } ?? "No power held")
    }
}

enum PowerInfo {
    static func icon(_ power: Power) -> String {
        switch power {
        case .turn:   "arrow.clockwise"
        case .recast: "shuffle"
        case .flare:  "sun.max.fill"
        }
    }

    static func name(_ power: Power) -> String {
        switch power {
        case .turn:   "Turn"
        case .recast: "Recast"
        case .flare:  "Flare"
        }
    }

    static func blurb(_ power: Power) -> String {
        switch power {
        case .turn:   "Rotate one piece 90°"
        case .recast: "Swap the tray for 3 new pieces"
        case .flare:  "Clear any 3×3 area"
        }
    }
}
