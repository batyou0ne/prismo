import SwiftUI
import PrismoEngine

/// Between floors: pick one of three lenses. Also shows what the next floor asks.
struct LensPickView: View {
    let session: TowerSession
    let options: [Lens]
    @Environment(AppModel.self) private var app

    var body: some View {
        let next = session.run.floor
        let starting = session.run.floorsCleared == 0
        OverlayCard {
            Text(starting ? TowerText.title.uppercased() : "FLOOR \(next.number)")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(Palette.prismGradient)
                .multilineTextAlignment(.center)

            if starting && session.isFirstClimb {
                Text(TowerText.story)
                    .font(Typography.label)
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 4) {
                Text("\(TowerText.floorTitle(next)) · \(TowerText.goal(next))")
                    .font(Typography.label)
                    .foregroundStyle(Palette.textPrimary)
                if let warden = next.warden {
                    Text(TowerText.wardenRule(warden))
                        .font(Typography.caption)
                        .foregroundStyle(Palette.accent)
                }
            }
            .multilineTextAlignment(.center)

            Text(starting ? "Take one lens. It bends the rules for the whole climb." : TowerText.merchant)
                .font(Typography.caption)
                .foregroundStyle(Palette.textSecondary)
                .multilineTextAlignment(.center)

            VStack(spacing: 10) {
                ForEach(options, id: \.self) { lens in
                    Button {
                        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                            session.choose(lens)
                        }
                    } label: {
                        LensOptionRow(lens: lens)
                    }
                    .buttonStyle(.plain)
                }
            }

            Button("Home") { app.goHome() }
                .font(Typography.label)
                .foregroundStyle(Palette.textSecondary)
        }
    }
}

struct LensOptionRow: View {
    let lens: Lens

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: TowerText.lensIcon(lens))
                .font(.system(size: 18, weight: .bold))
                .foregroundStyle(Color(hex: 0x1B1033))
                .frame(width: 42, height: 42)
                .background(Circle().fill(TowerText.lensColor(lens)))
            VStack(alignment: .leading, spacing: 2) {
                Text(TowerText.lensName(lens)).font(Typography.headline)
                Text(TowerText.lensBlurb(lens))
                    .font(Typography.label)
                    .foregroundStyle(Palette.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Palette.textPrimary)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
            .stroke(TowerText.lensColor(lens).opacity(0.35), lineWidth: 1))
        .contentShape(Rectangle())
    }
}

/// Right after a floor is cleared, with a journal page when a Warden falls.
struct FloorClearedView: View {
    let session: TowerSession
    let cleared: TowerSession.ClearedFloor

    var body: some View {
        OverlayCard {
            Text(cleared.wasWarden ? "WARDEN DEFEATED" : "FLOOR \(cleared.number) CLEARED")
                .font(.system(size: 24, weight: .black, design: .rounded))
                .foregroundStyle(Palette.prismGradient)
                .multilineTextAlignment(.center)
            Text("\(cleared.score)")
                .font(.system(size: 56, weight: .black, design: .rounded))
                .foregroundStyle(Palette.textPrimary)
            Text("Target \(cleared.target)")
                .font(Typography.label)
                .foregroundStyle(Palette.textSecondary)

            if let page = cleared.page, TowerText.journal.indices.contains(page) {
                JournalPageView(index: page)
            }

            Button(session.isOver ? "See the climb" : "Keep climbing") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                    session.continueClimb()
                }
            }
            .buttonStyle(PrimaryButtonStyle())
        }
    }
}

struct JournalPageView: View {
    let index: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Journal page \(index + 1) of \(TowerText.journal.count)", systemImage: "book.closed.fill")
                .font(Typography.caption)
                .foregroundStyle(Palette.accent)
            Text(TowerText.journal[index])
                .font(.system(size: 15, weight: .medium, design: .serif))
                .italic()
                .foregroundStyle(Palette.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(.white.opacity(0.07)))
    }
}

/// End of a climb, won or lost: floors, score, what the tower unlocked.
struct RunSummaryView: View {
    let session: TowerSession
    @Environment(AppModel.self) private var app

    var body: some View {
        let run = session.run
        let won = run.phase == .won
        OverlayCard {
            Text(won ? "THE PRISM IS WHOLE" : "THE TOWER THREW YOU DOWN")
                .font(.system(size: 22, weight: .black, design: .rounded))
                .foregroundStyle(won ? Palette.prismGradient : LinearGradient(colors: [Palette.textPrimary], startPoint: .top, endPoint: .bottom))
                .multilineTextAlignment(.center)

            HStack(spacing: 20) {
                stat("\(run.floorsCleared)/\(TowerPlan.floors.count)", "floors")
                stat("\(run.totalScore)", "points")
                stat("\(run.lenses.count)", "lenses")
            }

            if !won, let failed = failedFloorLine(run) {
                Text(failed)
                    .font(Typography.label)
                    .foregroundStyle(Palette.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if let reward = session.reward {
                if reward.newBestFloor || reward.newBestTotal {
                    Label(reward.newBestFloor ? "Highest climb yet" : "Best climb score yet", systemImage: "diamond.fill")
                        .font(Typography.label)
                        .foregroundStyle(Palette.accent)
                }
                if !reward.newLenses.isEmpty {
                    VStack(spacing: 6) {
                        Text("The tower remembers. New \(reward.newLenses.count == 1 ? "lens" : "lenses"):")
                            .font(Typography.caption)
                            .foregroundStyle(Palette.textSecondary)
                        HStack(spacing: 6) {
                            ForEach(reward.newLenses, id: \.self) { LensChip(lens: $0) }
                        }
                    }
                }
            }

            Button("New climb") {
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { session.newRun() }
            }
            .buttonStyle(PrimaryButtonStyle())
            Button("Home") { app.goHome() }
                .buttonStyle(GlassButtonStyle())
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(Palette.textPrimary)
            Text(label.uppercased())
                .font(Typography.caption)
                .foregroundStyle(Palette.textSecondary)
        }
    }

    private func failedFloorLine(_ run: TowerRun) -> String? {
        guard run.floorScores.count > run.floorsCleared, let last = run.floorScores.last else { return nil }
        return "\(TowerText.floorTitle(run.floor)): \(last) of \(run.floor.targetScore)"
    }
}
