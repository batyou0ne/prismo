import SwiftUI
import PrismoEngine

/// Drives one game screen: turns gestures into engine calls and
/// engine outcomes into animations, haptics and sound.
@MainActor
@Observable
final class GameViewModel {
    enum Mode: Equatable {
        case endless
        case daily(DailyPuzzle)
        /// One floor of the Broken Prism Tower. The run is saved by `TowerSession`.
        case tower

        var saveSlot: String {
            switch self {
            case .endless: "endless"
            case .daily(let p): "daily-\(p.id)"
            case .tower: "tower-floor"
            }
        }
    }

    /// What a tap means right now.
    enum Interaction: Equatable {
        case idle
        case turnSelecting
        case flareTargeting
    }

    struct DragState {
        var source: PieceSource
        var piece: Piece
        /// Finger position in the "game" coordinate space.
        var finger: CGPoint
        /// Where the floating piece's centre is drawn.
        var center: CGPoint
        var scale: CGFloat
        var origin: GridPoint?
        var lines: [Line] = []
        var overKeep = false
        var isReturning = false
    }

    // MARK: State

    private(set) var engine: GameEngine
    let mode: Mode
    var state: GameState { engine.state }

    var drag: DragState?
    var interaction: Interaction = .idle
    var isPaused = false
    var showGameOver = false
    var reachedDailyTarget = false

    // Layout, reported by views in the "game" coordinate space.
    var boardFrame: CGRect = .zero
    var keepFrame: CGRect = .zero
    var trayFrames: [Int: CGRect] = [:]

    // Effects
    var bursts: [ShardBurst] = []
    var flashes: [LineFlash] = []
    var popups: [ScorePopup] = []
    var poppedCells: Set<GridPoint> = []
    var shakeBoard = 0
    var newBestBanner = false

    /// Tower floors: the session that owns the run, told about every move.
    @ObservationIgnored weak var towerHost: TowerSession?
    /// Tower floors: the floor has ended and its result is being shown.
    private(set) var floorFinished = false

    // MARK: Services

    private let haptics: HapticsService
    private let sound: SoundService
    private let persistence: PersistenceService
    private let settings: SettingsStore

    init(mode: Mode,
         resume: Bool,
         haptics: HapticsService,
         sound: SoundService,
         persistence: PersistenceService,
         settings: SettingsStore,
         initialState: GameState? = nil) {
        self.mode = mode
        self.haptics = haptics
        self.sound = sound
        self.persistence = persistence
        self.settings = settings
        if let initialState {
            self.engine = GameEngine(state: initialState)
        } else {
            self.engine = Self.freshEngine(mode: mode, persistence: persistence)
            if resume, let saved = persistence.loadRun(slot: mode.saveSlot), !saved.isGameOver {
                engine = GameEngine(state: saved)
            }
        }
        if case .daily(let p) = mode, state.score >= p.targetScore { reachedDailyTarget = true }
        syncServiceSettings()
    }

    private static func freshEngine(mode: Mode, persistence: PersistenceService) -> GameEngine {
        switch mode {
        case .endless:
            return GameEngine(seed: UInt64.random(in: 1...UInt64.max), bestScore: persistence.bestScore)
        case .daily(let puzzle):
            return GameEngine(state: puzzle.makeState(bestScore: persistence.dailyBest(for: puzzle.id)))
        case .tower:
            // Tower floors always arrive with `initialState`; this is only a safe default.
            return GameEngine(seed: UInt64.random(in: 1...UInt64.max))
        }
    }

    var isTower: Bool { mode == .tower }

    /// Rules of the tower floor being played, or nil outside the tower.
    var floorRules: FloorRules? { state.tower }

    var cellSize: CGFloat {
        boardFrame.width > 0 ? boardFrame.width / CGFloat(state.board.size) : 0
    }

    var reduceMotion: Bool { settings.reduceMotion }

    var dailyTarget: Int? {
        if case .daily(let p) = mode { return p.targetScore }
        return nil
    }

    func syncServiceSettings() {
        haptics.isEnabled = settings.hapticsOn
        sound.isEnabled = settings.soundOn
    }

    // MARK: Drag and drop

    func canDrag(_ source: PieceSource) -> Bool {
        interaction == .idle && !isPaused && !state.isGameOver && !state.isChoosingPower
            && !floorFinished && state.tower?.isOver != true
            && state.piece(at: source) != nil && (drag == nil || drag?.isReturning == true)
    }

    func dragChanged(source: PieceSource, finger: CGPoint) {
        if drag == nil || drag?.isReturning == true {
            guard canDrag(source), let piece = state.piece(at: source) else { return }
            drag = DragState(source: source, piece: piece, finger: finger,
                             center: finger, scale: Metrics.trayScale)
            haptics.prepare()
            haptics.pickUp()
            sound.play(.pickUp)
            withAnimation(.spring(response: 0.18, dampingFraction: 0.75)) {
                drag?.scale = 1
            }
        }
        guard var d = drag, d.source == source, !d.isReturning else { return }
        d.finger = finger
        d.center = floatingCenter(for: d.piece.shape, finger: finger)

        let previousOrigin = d.origin
        d.overKeep = source != .keep && state.keep == nil && state.tower?.keepLocked != true
            && keepFrame.insetBy(dx: -8, dy: -8).contains(finger)
        d.origin = d.overKeep ? nil : snapOrigin(for: d.piece.shape, center: d.center)
        d.lines = d.origin.map { engine.previewLines(from: source, at: $0) } ?? []
        drag = d

        if d.origin != previousOrigin, d.origin != nil { haptics.targetChanged() }
    }

    func dragEnded(source: PieceSource) {
        guard let d = drag, d.source == source, !d.isReturning else { return }

        if d.overKeep, case .tray(let index) = source {
            do {
                try engine.keep(trayIndex: index)
                drag = nil
                haptics.place()
                sound.play(.place)
                save()
                checkGameOverAfterAction()
                return
            } catch {}
        }

        var outcome: MoveOutcome?
        if let origin = d.origin {
            withAnimation(.spring(response: 0.25, dampingFraction: 0.8)) {
                outcome = try? engine.place(from: source, at: origin)
                if outcome != nil { drag = nil }
            }
        }
        if let outcome {
            handle(outcome)
        } else {
            returnPiece(d)
        }
    }

    /// The piece floats above the finger so the thumb never hides where it lands.
    private func floatingCenter(for shape: PieceShape, finger: CGPoint) -> CGPoint {
        let cell = cellSize
        let height = CGFloat(shape.height) * cell
        return CGPoint(x: finger.x,
                       y: finger.y - Metrics.liftCells * cell - height / 2 + cell / 2)
    }

    /// Nearest valid origin, with a little tolerance so near-misses still land.
    private func snapOrigin(for shape: PieceShape, center: CGPoint) -> GridPoint? {
        let cell = cellSize
        guard cell > 0 else { return nil }
        let topLeftX = center.x - CGFloat(shape.width) * cell / 2
        let topLeftY = center.y - CGFloat(shape.height) * cell / 2
        let fx = (topLeftX - boardFrame.minX) / cell
        let fy = (topLeftY - boardFrame.minY) / cell

        // Far outside the board: no preview.
        let size = CGFloat(state.board.size)
        if fx < -0.6 || fy < -0.6 || fx + CGFloat(shape.width) > size + 0.6 || fy + CGFloat(shape.height) > size + 0.6 {
            return nil
        }

        let base = GridPoint(row: Int(fy.rounded()), col: Int(fx.rounded()))
        var best: (GridPoint, CGFloat)?
        for dr in -1...1 {
            for dc in -1...1 {
                let p = GridPoint(row: base.row + dr, col: base.col + dc)
                guard state.board.canPlace(shape, at: p) else { continue }
                let dist = hypot(CGFloat(p.col) - fx, CGFloat(p.row) - fy)
                guard dist < 0.75 else { continue }
                if best == nil || dist < best!.1 { best = (p, dist) }
            }
        }
        return best?.0
    }

    private func returnPiece(_ d: DragState) {
        haptics.invalidDrop()
        var back = d
        back.isReturning = true
        back.origin = nil
        back.lines = []
        drag = back
        let target = slotCenter(for: d.source) ?? d.center
        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
            drag?.center = target
            drag?.scale = Metrics.trayScale
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(260))
            if self.drag?.isReturning == true { self.drag = nil }
        }
    }

    private func slotCenter(for source: PieceSource) -> CGPoint? {
        switch source {
        case .tray(let i): trayFrames[i].map { CGPoint(x: $0.midX, y: $0.midY) }
        case .keep: keepFrame == .zero ? nil : CGPoint(x: keepFrame.midX, y: keepFrame.midY)
        }
    }

    /// Centre of a board cell in the "game" space.
    func cellCenter(_ p: GridPoint) -> CGPoint {
        CGPoint(x: boardFrame.minX + (CGFloat(p.col) + 0.5) * cellSize,
                y: boardFrame.minY + (CGFloat(p.row) + 0.5) * cellSize)
    }

    // MARK: Outcome → feel

    private func handle(_ outcome: MoveOutcome) {
        let lines = outcome.clearedLines.count
        let harmony = !outcome.harmonyLines.isEmpty

        // Haptics and sound
        haptics.place()
        if lines == 0 {
            sound.play(.place)
        } else if harmony {
            haptics.harmony()
            sound.play(.harmony)
        } else {
            haptics.clear(lines: lines)
            sound.play(lines > 1 ? .multiClear : .clear)
        }

        // Placed tiles pop in.
        poppedCells = Set(outcome.placedCells)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(220))
            self.poppedCells = []
        }

        if lines > 0 {
            spawnClearEffects(outcome)
            spawnPopups(outcome)
        }

        if outcome.meterFilled {
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(350))
                self.haptics.power()
                self.sound.play(.power)
            }
        }

        if outcome.newBest {
            newBestBanner = true
            sound.play(.newBest)
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                withAnimation { self.newBestBanner = false }
            }
        }

        if case .daily(let p) = mode, !reachedDailyTarget, state.score >= p.targetScore {
            reachedDailyTarget = true
            recordDailyWin(p)
        }

        if isTower {
            spawnTowerPopups(outcome)
            save()
            if outcome.floorStatus == .cleared {
                endTowerFloor(cleared: true)
            } else if outcome.floorStatus == .failed || outcome.gameOver {
                endTowerFloor(cleared: false)
            }
            return
        }

        recordBest()
        save()
        if outcome.gameOver { finishGame() }
    }

    // MARK: Tower floors

    private func spawnTowerPopups(_ outcome: MoveOutcome) {
        var list: [ScorePopup] = []
        let center = CGPoint(x: boardFrame.midX, y: boardFrame.midY)
        if outcome.rescued {
            list.append(ScorePopup(text: "GLASS SHIELD", position: center, style: .harmony, delay: 0.1))
            haptics.power()
            sound.play(.power)
        }
        if outcome.extraPieces > 0 {
            list.append(ScorePopup(text: "+\(outcome.extraPieces) PIECE", position: CGPoint(x: center.x, y: boardFrame.maxY - 30),
                                   style: .best, delay: 0.25))
        }
        guard !list.isEmpty else { return }
        popups.append(contentsOf: list)
        let ids = Set(list.map(\.id))
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.3))
            self.popups.removeAll { ids.contains($0.id) }
        }
    }

    /// Plays the floor's ending, then hands the final state to the tower session.
    private func endTowerFloor(cleared: Bool) {
        guard !floorFinished else { return }
        floorFinished = true
        interaction = .idle
        let final = state
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(cleared ? 450 : 650))
            if cleared {
                self.haptics.power()
                self.sound.play(.newBest)
            } else {
                self.haptics.gameOver()
                self.sound.play(.gameOver)
            }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                self.towerHost?.floorEnded(final)
            }
        }
    }

    private func spawnClearEffects(_ outcome: MoveOutcome) {
        withAnimation(.easeOut(duration: 0.15)) {
            flashes = outcome.clearedLines.map { LineFlash(line: $0, isHarmony: outcome.harmonyLines.contains($0)) }
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(380))
            withAnimation(.easeIn(duration: 0.25)) { self.flashes = [] }
        }

        guard !reduceMotion else { return }
        if outcome.clearedLines.count >= 3 { shakeBoard += 1 }
        var shards: [Shard] = []
        let cell = cellSize
        for (point, color) in outcome.clearedColors {
            let c = cellCenter(point)
            let count = outcome.harmonyLines.isEmpty ? 3 : 5
            for _ in 0..<count {
                let angle = Double.random(in: 0..<(2 * .pi))
                let speed = Double.random(in: 120...340)
                shards.append(Shard(
                    origin: c,
                    velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed - 140),
                    color: color,
                    size: CGFloat.random(in: 0.18...0.34) * cell,
                    spin: Double.random(in: -8...8),
                    rotation: Double.random(in: 0..<(2 * .pi))))
            }
        }
        let burst = ShardBurst(createdAt: .now, shards: shards)
        bursts.append(burst)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(ShardBurst.lifetime + 0.05))
            self.bursts.removeAll { $0.id == burst.id }
        }
    }

    private func spawnPopups(_ outcome: MoveOutcome) {
        let points = outcome.clearedCells.map(cellCenter)
        guard !points.isEmpty else { return }
        let center = CGPoint(x: points.map(\.x).reduce(0, +) / CGFloat(points.count),
                             y: points.map(\.y).reduce(0, +) / CGFloat(points.count))
        var list = [ScorePopup(text: "+\(outcome.score.total)", position: center, style: .points, delay: 0)]
        var y = center.y - 44
        if !outcome.harmonyLines.isEmpty {
            list.append(ScorePopup(text: "HARMONY ×3", position: CGPoint(x: center.x, y: y), style: .harmony, delay: 0.08))
            y -= 34
        }
        if outcome.streak > 1 {
            let mult = String(format: "%.1f", outcome.score.streakMultiplier)
            list.append(ScorePopup(text: "STREAK ×\(mult)", position: CGPoint(x: center.x, y: y), style: .combo, delay: 0.14))
            y -= 34
        }
        if outcome.perfectBoard {
            list.append(ScorePopup(text: "PERFECT!", position: CGPoint(x: boardFrame.midX, y: boardFrame.midY), style: .perfect, delay: 0.2))
        }
        popups.append(contentsOf: list)
        let ids = Set(list.map(\.id))
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.3))
            self.popups.removeAll { ids.contains($0.id) }
        }
    }

    // MARK: Powers

    func choosePower(_ power: Power) {
        do {
            try engine.choosePower(power)
            haptics.power()
            sound.play(.power)
            save()
        } catch {}
    }

    /// Tapping the held power button.
    func activatePower() {
        guard let power = state.heldPower, !isPaused, !floorFinished else { return }
        switch power {
        case .turn:
            interaction = interaction == .turnSelecting ? .idle : .turnSelecting
            haptics.targetChanged()
        case .flare:
            interaction = interaction == .flareTargeting ? .idle : .flareTargeting
            haptics.targetChanged()
        case .recast:
            do {
                try withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    try engine.useRecast()
                }
                haptics.power()
                sound.play(.power)
                afterPowerUsed()
            } catch {}
        }
    }

    func trayTapped(_ source: PieceSource) {
        guard interaction == .turnSelecting, state.piece(at: source) != nil else { return }
        do {
            try withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                try engine.useTurn(on: source)
            }
            interaction = .idle
            haptics.place()
            sound.play(.pickUp)
            afterPowerUsed()
        } catch {}
    }

    func boardTapped(at location: CGPoint) {
        guard interaction == .flareTargeting, cellSize > 0 else { return }
        let col = Int((location.x - boardFrame.minX) / cellSize)
        let row = Int((location.y - boardFrame.minY) / cellSize)
        let center = GridPoint(row: row, col: col)
        guard state.board.contains(center) else { return }
        var colors: [GridPoint: PieceColor] = [:]
        for r in (row - 1)...(row + 1) {
            for c in (col - 1)...(col + 1) {
                let p = GridPoint(row: r, col: c)
                if state.board.contains(p), let color = state.board[p] { colors[p] = color }
            }
        }
        do {
            try engine.useFlare(center: center)
            interaction = .idle
            haptics.clear(lines: 3)
            sound.play(.multiClear)
            spawnFlareBurst(colors)
            afterPowerUsed()
        } catch {}
    }

    private func spawnFlareBurst(_ colors: [GridPoint: PieceColor]) {
        guard !reduceMotion, !colors.isEmpty else { return }
        var shards: [Shard] = []
        for (point, color) in colors {
            let c = cellCenter(point)
            for _ in 0..<5 {
                let angle = Double.random(in: 0..<(2 * .pi))
                let speed = Double.random(in: 160...380)
                shards.append(Shard(origin: c,
                                    velocity: CGVector(dx: cos(angle) * speed, dy: sin(angle) * speed - 120),
                                    color: color, size: CGFloat.random(in: 0.2...0.36) * cellSize,
                                    spin: Double.random(in: -9...9), rotation: 0))
            }
        }
        let burst = ShardBurst(createdAt: .now, shards: shards)
        bursts.append(burst)
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(ShardBurst.lifetime + 0.05))
            self.bursts.removeAll { $0.id == burst.id }
        }
    }

    private func afterPowerUsed() {
        save()
        checkGameOverAfterAction()
    }

    private func checkGameOverAfterAction() {
        if state.isGameOver { finishGame() }
    }

    // MARK: Game lifecycle

    func togglePause() {
        isPaused.toggle()
        if isPaused { save() }
    }

    func restart() {
        if isTower {
            // In the tower, "restart" gives up the climb; the session shows the summary.
            isPaused = false
            towerHost?.abandon()
            return
        }
        persistence.deleteRun(slot: mode.saveSlot)
        engine = Self.freshEngine(mode: mode, persistence: persistence)
        drag = nil
        interaction = .idle
        bursts = []; flashes = []; popups = []
        showGameOver = false
        isPaused = false
        reachedDailyTarget = false
        newBestBanner = false
    }

    private func finishGame() {
        if isTower {
            endTowerFloor(cleared: false)
            return
        }
        recordBest()
        persistence.deleteRun(slot: mode.saveSlot)
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(650))
            self.haptics.gameOver()
            self.sound.play(.gameOver)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                self.showGameOver = true
            }
        }
    }

    private func recordBest() {
        switch mode {
        case .tower:
            break   // TowerSession keeps the tower's records.
        case .endless:
            if state.score > persistence.bestScore { persistence.bestScore = state.score }
        case .daily(let p):
            persistence.setDailyBest(state.score, for: p.id)
        }
    }

    private func recordDailyWin(_ puzzle: DailyPuzzle) {
        guard persistence.lastDailyWin != puzzle.id else { return }
        let calendar = Calendar(identifier: .gregorian)
        let today = DateComponents(calendar: calendar, year: puzzle.year, month: puzzle.month, day: puzzle.day).date
        let yesterdayID: String? = today
            .flatMap { calendar.date(byAdding: .day, value: -1, to: $0) }
            .map { calendar.dateComponents([.year, .month, .day], from: $0) }
            .map { DailyPuzzle(year: $0.year!, month: $0.month!, day: $0.day!).id }
        persistence.dailyStreak = (persistence.lastDailyWin == yesterdayID) ? persistence.dailyStreak + 1 : 1
        persistence.lastDailyWin = puzzle.id
        sound.play(.newBest)
        haptics.power()
    }

    func save() {
        if isTower {
            towerHost?.floorUpdated(state)
            return
        }
        guard !state.isGameOver else { return }
        persistence.saveRun(state, slot: mode.saveSlot)
    }
}
