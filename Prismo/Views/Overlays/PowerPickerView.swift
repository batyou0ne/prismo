import SwiftUI
import PrismoEngine

/// Shown when the Prism meter fills: pick one power to hold.
struct PowerPickerView: View {
    let model: GameViewModel

    var body: some View {
        OverlayCard {
            Text("PRISM CHARGED")
                .font(.system(size: 26, weight: .black, design: .rounded))
                .foregroundStyle(Palette.prismGradient)
            Text("Pick one power. Use it whenever you like.")
                .font(Typography.body)
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)
            VStack(spacing: 10) {
                ForEach(Power.allCases, id: \.self) { power in
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                            model.choosePower(power)
                        }
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: PowerInfo.icon(power))
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(Color(hex: 0x1B1033))
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(Palette.prismGradient))
                            VStack(alignment: .leading, spacing: 2) {
                                Text(PowerInfo.name(power)).font(Typography.headline)
                                Text(PowerInfo.blurb(power)).font(Typography.label)
                                    .foregroundStyle(Palette.textSecondary)
                            }
                            Spacer()
                        }
                        .foregroundStyle(Palette.textPrimary)
                        .padding(12)
                        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white.opacity(0.08)))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
