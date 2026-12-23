import SwiftUI
import PrismoEngine

struct HowToPlayView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    rule(icon: "hand.draw.fill", title: "Drag pieces onto the board",
                         text: "Fill a whole row or column to clear it. You get 3 pieces at a time, and new ones arrive when all 3 are placed.")
                    rule(icon: "sparkles", title: "Harmony clears",
                         text: "Clear a line where every gem is the same color to score 3× and charge the Prism meter.")
                    rule(icon: "bolt.fill", title: "Streaks",
                         text: "Clear on placements close together to grow your streak multiplier, up to ×3. Three placements without a clear reset it.")
                    rule(icon: "sun.max.fill", title: "Powers",
                         text: "A full Prism meter lets you pick Turn, Recast or Flare. Hold one and use it when you need it.")
                    rule(icon: "tray.and.arrow.down", title: "Keep slot",
                         text: "Drag a piece onto Keep to save it for later.")
                    rule(icon: "calendar", title: "Daily Prism",
                         text: "Everyone gets the same board and pieces each day. Reach the target score to grow your daily streak.")
                    rule(icon: "building.columns.fill", title: TowerText.title,
                         text: "Climb 12 floors. Each floor is a fresh board with a score target and a piece limit. Between floors, take one of three lenses that bend the rules for the rest of the climb. Every fourth floor a Warden breaks a rule. Fall, and the tower remembers: each climb unlocks new lenses.")
                }
                .padding(24)
            }
            .navigationTitle("How to play")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func rule(icon: String, title: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color(hex: 0x1B1033))
                .frame(width: 40, height: 40)
                .background(Circle().fill(Palette.prismGradient))
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(Typography.headline)
                Text(text).font(Typography.body).foregroundStyle(.secondary)
            }
        }
    }
}
