import SwiftUI
import PrismoEngine

/// Drives one climb of the Broken Prism Tower: lens picks between floors,
/// a `GameViewModel` for the floor being played, and the end-of-run summary.
@MainActor
@Observable
final class TowerSession {
    /// Shown over the board right after a floor is cleared.
    struct ClearedFloor: Equatable {
        let number: Int
        let score: Int
        let target: Int
        let wasWarden: Bool
        /// A journal page found on this floor for the first time (0-based), if any.
        let page: Int?
    }

    private(set) var run: TowerRun
    private(set) var progress: TowerProgress
    /// The floor being played. Nil while a lens is being picked.
    private(set) var floor: GameViewModel?
    private(set) var cleared: ClearedFloor?
    /// Set once the run has ended and been recorded.
    private(set) var reward: TowerProgress.Reward?
    /// Short banner with the floor's goal, shown when a floor starts.
    private(set) var showIntro = false
    /// True for the very first climb, to open with the story.
    let isFirstClimb: Bool

    private let haptics: HapticsService
    private let sound: SoundService
    private let persistence: PersistenceService
    private let settings: SettingsStore
    @ObservationIgnored private var introTask: Task<Void, Never>?

    init(resume: Bool,
         haptics: HapticsService,
         sound: SoundService,
         persistence: PersistenceService,
         settings: SettingsStore) {
        self.haptics = haptics
        self.sound = sound
        self.persistence = persistence
        self.settings = settings
        let progress = persistence.towerProgress
        self.progress = progress
        self.isFirstClimb = progress.runs == 0

        if resume, let saved = persistence.loadTowerRun(), !saved.isOver {
            run = saved
        } else {
            run = TowerRun(seed: UInt64.random(in: 1...UInt64.max), unlocked: progress.unlockedLenses)
        }

        if run.phase == .playing {
            let state = run.floorState ?? run.makeFloorState()
            if state.tower?.isOver == true || state.isGameOver {
                // The app closed while a floor's ending was playing: settle it now.
                openFloor(state)
                floorEnded(state)
            } else {
                openFloor(state)
            }
        }
        save()
    }

    // MARK: Queries

    var floorInfo: TowerFloor { run.floor }
    var lenses: [Lens] { run.lenses }
    var isOver: Bool { run.isOver }

    // MARK: Lens choice

    func choose(_ lens: Lens) {
        do {
            try run.choose(lens)
        } catch {
            return
        }
        haptics.power()
        sound.play(.power)
        if let state = run.floorState { openFloor(state) }
        save()
    }

    // MARK: Floor events (called by the floor's GameViewModel)

    func floorUpdated(_ state: GameState) {
        run.update(state)
        save()
    }

    func floorEnded(_ state: GameState) {
        let playedFloor = run.floor
        let pagesBefore = progress.journalPages
        let pageIndex = Warden.allCases.firstIndex { $0 == playedFloor.warden }
        guard let result = run.finishFloor(with: state) else { return }

        if result == .cleared {
            let newPage = pageIndex.flatMap { $0 >= pagesBefore ? $0 : nil }
            cleared = ClearedFloor(number: playedFloor.number, score: state.score,
                                   target: state.tower?.targetScore ?? playedFloor.targetScore,
                                   wasWarden: playedFloor.isWarden, page: newPage)
        }
        if run.isOver { recordEnd() }
        save()
    }

    /// Continue from the "floor cleared" card.
    func continueClimb() {
        cleared = nil
        switch run.phase {
        case .choosingLens:
            floor = nil
        case .playing:
            // No lenses left to offer: the next floor starts right away.
            if let state = run.floorState { openFloor(state) }
        case .won, .lost:
            floor = nil
        }
    }

    /// Gives up the climb from the pause menu.
    func abandon() {
        guard !run.isOver else { return }
        if let state = floor?.state { run.update(state) }
        run.abandon()
        recordEnd()
        floor = nil
        save()
    }

    /// Starts a fresh climb with everything unlocked so far.
    func newRun() {
        run = TowerRun(seed: UInt64.random(in: 1...UInt64.max), unlocked: progress.unlockedLenses)
        floor = nil
        cleared = nil
        reward = nil
        save()
    }

    func save() {
        if run.isOver {
            persistence.deleteTowerRun()
        } else {
            persistence.saveTowerRun(run)
        }
    }

    // MARK: Helpers

    private func openFloor(_ state: GameState) {
        let model = GameViewModel(mode: .tower, resume: false,
                                  haptics: haptics, sound: sound,
                                  persistence: persistence, settings: settings,
                                  initialState: state)
        model.towerHost = self
        floor = model
        flashIntro()
    }

    private func flashIntro() {
        introTask?.cancel()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) { showIntro = true }
        introTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.6))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.3)) { self.showIntro = false }
        }
    }

    private func recordEnd() {
        guard reward == nil else { return }
        var updated = progress
        reward = updated.record(run)
        progress = updated
        persistence.towerProgress = updated
    }
}
