import SwiftUI

struct ScoreHeader: View {
    let model: GameViewModel

    var body: some View {
        VStack(spacing: 2) {
            HStack {
                if let floor = model.floorRules {
                    FloorGoalView(floor: floor, score: model.state.score)
                } else {
                    HStack(spacing: 6) {
                        Image(systemName: "diamond.fill")
                            .foregroundStyle(Palette.accent)
                        Text("\(model.state.bestScore)")
                            .font(Typography.headline)
                            .foregroundStyle(Palette.accent)
                            .contentTransition(.numericText(value: Double(model.state.bestScore)))
                    }
                }
                Spacer()
                if let target = model.dailyTarget {
                    Label("\(target)", systemImage: model.reachedDailyTarget ? "checkmark.seal.fill" : "flag.fill")
                        .font(Typography.label)
                        .foregroundStyle(model.reachedDailyTarget ? Color(hex: 0x3DDC97) : Palette.textSecondary)
                    Spacer()
                }
                IconButton(systemName: "pause.fill") { model.togglePause() }
                    .accessibilityLabel("Pause")
            }

            Text("\(model.state.score)")
                .font(Typography.score)
                .foregroundStyle(Palette.textPrimary)
                .contentTransition(.numericText(value: Double(model.state.score)))
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: model.state.score)
                .shadow(color: .white.opacity(0.25), radius: 10)

            ZStack {
                if model.newBestBanner {
                    Text("NEW BEST")
                        .font(Typography.label)
                        .foregroundStyle(Palette.accent)
                        .transition(.scale.combined(with: .opacity))
                } else if model.state.streak > 1 {
                    Text("STREAK ×\(String(format: "%.1f", model.state.rules.streakMultiplier(streak: model.state.streak)))")
                        .font(Typography.label)
                        .foregroundStyle(Color(hex: 0x4CC9F0))
                        .transition(.opacity)
                } else {
                    Text(" ").font(Typography.label)
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: model.newBestBanner)
            .animation(.easeOut(duration: 0.2), value: model.state.streak)
        }
    }
}

/// Tower floors: the score target and the pieces left, in place of the best score.
struct FloorGoalView: View {
    let floor: FloorRules
    let score: Int

    var body: some View {
        let reached = score >= floor.targetScore
        let low = floor.piecesLeft <= 3 && !reached
        HStack(spacing: 12) {
            Label("\(floor.targetScore)", systemImage: reached ? "checkmark.seal.fill" : "flag.fill")
                .foregroundStyle(reached ? Color(hex: 0x3DDC97) : Palette.accent)
            Label("\(floor.piecesLeft)", systemImage: "square.stack.3d.up.fill")
                .foregroundStyle(low ? Palette.danger : Palette.textPrimary)
                .contentTransition(.numericText(value: Double(floor.piecesLeft)))
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: floor.piecesLeft)
        }
        .font(Typography.headline)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Target \(floor.targetScore), \(floor.piecesLeft) pieces left")
    }
}
