import SwiftUI
import PrismoEngine

struct HomeScreen: View {
    @Environment(AppModel.self) private var app
    @State private var showHowTo = false
    @State private var floatPhase = false

    var body: some View {
        let puzzle = app.todaysPuzzle
        let dailyBest = app.persistence.dailyBest(for: puzzle.id)
        VStack(spacing: 0) {
            HStack {
                IconButton(systemName: "questionmark") { showHowTo = true }
                    .accessibilityLabel("How to play")
                Spacer()
                IconButton(systemName: "gearshape.fill") { app.showSettings = true }
                    .accessibilityLabel("Settings")
            }
            .padding(.horizontal, Metrics.sideMargin)

            Spacer()

            LogoGems()
                .offset(y: floatPhase ? -6 : 6)
                .animation(app.settings.reduceMotion ? nil :
                           .easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: floatPhase)
                .onAppear { floatPhase = true }

            Text("PRISMO")
                .font(.system(size: 56, weight: .black, design: .rounded))
                .foregroundStyle(Palette.prismGradient)
                .shadow(color: Palette.meterEnd.opacity(0.5), radius: 18)
                .padding(.top, 18)
            Text("Line up light. Match the colors.")
                .font(Typography.body)
                .foregroundStyle(Palette.textSecondary)

            HStack(spacing: 6) {
                Image(systemName: "diamond.fill")
                Text("Best \(app.persistence.bestScore)")
            }
            .font(Typography.headline)
            .foregroundStyle(Palette.accent)
            .padding(.top, 20)

            Spacer()

            VStack(spacing: 12) {
                if app.hasSavedEndlessRun {
                    Button("Continue") { app.startEndless(resume: true) }
                        .buttonStyle(PrimaryButtonStyle())
                    Button("New game") { app.startEndless(resume: false) }
                        .buttonStyle(GlassButtonStyle())
                } else {
                    Button("Play") { app.startEndless(resume: false) }
                        .buttonStyle(PrimaryButtonStyle())
                }

                Button { app.startDaily() } label: {
                    VStack(spacing: 2) {
                        Text("Daily Prism")
                        Text(dailySubtitle(target: puzzle.targetScore, best: dailyBest))
                            .font(Typography.caption)
                            .foregroundStyle(Palette.textSecondary)
                    }
                }
                .buttonStyle(GlassButtonStyle())

                Button { app.startTower(resume: app.hasSavedTowerRun) } label: {
                    VStack(spacing: 2) {
                        Text(app.hasSavedTowerRun ? "Continue climb" : TowerText.title)
                        Text(towerSubtitle())
                            .font(Typography.caption)
                            .foregroundStyle(Palette.textSecondary)
                    }
                }
                .buttonStyle(GlassButtonStyle())
            }
            .padding(.bottom, 32)
        }
        .sheet(isPresented: $showHowTo) {
            HowToPlayView()
                .presentationDetents([.large])
                .presentationBackground(.ultraThinMaterial)
        }
    }

    private func towerSubtitle() -> String {
        if let run = app.persistence.loadTowerRun(), !run.isOver {
            return "\(TowerText.title) · floor \(run.floor.number) of \(TowerPlan.floors.count)"
        }
        let progress = app.persistence.towerProgress
        if progress.runs == 0 { return "12 floors, 3 Wardens, a new climb every run" }
        var parts = ["Best floor \(progress.bestFloor)/\(TowerPlan.floors.count)"]
        parts.append("\(progress.unlockedLenses.count) lenses")
        if progress.journalPages > 0 { parts.append("\(progress.journalPages) journal pages") }
        return parts.joined(separator: " · ")
    }

    private func dailySubtitle(target: Int, best: Int) -> String {
        var parts = ["Target \(target)"]
        if best > 0 { parts.append("today's best \(best)") }
        if app.persistence.dailyStreak > 0 { parts.append("streak \(app.persistence.dailyStreak)") }
        return parts.joined(separator: " · ")
    }
}

/// A small cluster of gems used as the logo.
struct LogoGems: View {
    var body: some View {
        let s: CGFloat = 40
        ZStack {
            GemTile(color: .violet, size: s).offset(x: -s * 1.05, y: -s * 0.55)
            GemTile(color: .sky, size: s).offset(x: 0, y: -s * 0.55)
            GemTile(color: .mint, size: s).offset(x: s * 1.05, y: -s * 0.55)
            GemTile(color: .amber, size: s).offset(x: -s * 0.52, y: s * 0.52)
            GemTile(color: .coral, size: s).offset(x: s * 0.52, y: s * 0.52)
        }
        .shadow(color: Palette.meterStart.opacity(0.35), radius: 20)
        .frame(height: s * 2.2)
    }
}
