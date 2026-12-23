import SwiftUI
import PrismoEngine

/// Shared services and navigation.
@MainActor
@Observable
final class AppModel {
    enum Screen: Equatable {
        case home
        case game
        case tower
    }

    var screen: Screen = .home
    var showSettings = false
    private(set) var game: GameViewModel?
    private(set) var tower: TowerSession?

    let settings = SettingsStore()
    let persistence = PersistenceService()
    let haptics = HapticsService()
    let sound = SoundService()

    init() {
        settingsChanged()
    }

    var todaysPuzzle: DailyPuzzle {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return DailyPuzzle(year: c.year ?? 2026, month: c.month ?? 1, day: c.day ?? 1)
    }

    var hasSavedEndlessRun: Bool {
        persistence.loadRun(slot: "endless").map { !$0.isGameOver } ?? false
    }

    func startEndless(resume: Bool) {
        open(.endless, resume: resume)
    }

    func startDaily() {
        open(.daily(todaysPuzzle), resume: true)
    }

    var hasSavedTowerRun: Bool {
        persistence.loadTowerRun().map { !$0.isOver } ?? false
    }

    /// Broken Prism Tower: continues a saved climb, or starts a new one.
    func startTower(resume: Bool) {
        if !resume { persistence.deleteTowerRun() }
        tower = TowerSession(resume: resume, haptics: haptics, sound: sound,
                             persistence: persistence, settings: settings)
        withAnimation(.easeInOut(duration: 0.3)) { screen = .tower }
    }

    private func open(_ mode: GameViewModel.Mode, resume: Bool) {
        if !resume { persistence.deleteRun(slot: mode.saveSlot) }
        game = GameViewModel(mode: mode, resume: resume,
                             haptics: haptics, sound: sound,
                             persistence: persistence, settings: settings)
        withAnimation(.easeInOut(duration: 0.3)) { screen = .game }
    }

    func goHome() {
        saveCurrent()
        withAnimation(.easeInOut(duration: 0.3)) { screen = .home }
        game = nil
        tower = nil
    }

    /// Saves whatever is being played (called when the app leaves the foreground).
    func saveCurrent() {
        game?.save()
        tower?.save()
    }

    func settingsChanged() {
        haptics.isEnabled = settings.hapticsOn
        sound.isEnabled = settings.soundOn
        game?.syncServiceSettings()
        tower?.floor?.syncServiceSettings()
    }
}
