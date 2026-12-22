import SwiftUI

struct GameOverView: View {
    let model: GameViewModel
    @Environment(AppModel.self) private var app

    var body: some View {
        OverlayCard {
            Text("No more moves")
                .font(Typography.headline)
                .foregroundStyle(Palette.textSecondary)
            Text("\(model.state.score)")
                .font(.system(size: 64, weight: .black, design: .rounded))
                .foregroundStyle(Palette.textPrimary)
            HStack(spacing: 6) {
                Image(systemName: "diamond.fill")
                Text("Best \(model.state.bestScore)")
            }
            .font(Typography.headline)
            .foregroundStyle(Palette.accent)

            if let target = model.dailyTarget {
                Text(model.reachedDailyTarget ? "Daily target reached!" : "Daily target: \(target)")
                    .font(Typography.body)
                    .foregroundStyle(model.reachedDailyTarget ? Color(hex: 0x3DDC97) : Palette.textSecondary)
            }

            Button("Play again") { withAnimation { model.restart() } }
                .buttonStyle(PrimaryButtonStyle())
            Button("Home") { app.goHome() }
                .buttonStyle(GlassButtonStyle())
        }
    }
}
