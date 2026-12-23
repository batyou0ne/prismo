/// What happened in one placement. The view model turns this into
/// animations, haptics and sound, so the engine never knows about UI.
public struct MoveOutcome: Sendable, Equatable {
    public var placedCells: [GridPoint] = []
    public var clearedLines: [Line] = []
    public var harmonyLines: [Line] = []
    public var clearedCells: Set<GridPoint> = []
    /// Colors of the cleared cells before they were emptied, for shard effects.
    public var clearedColors: [GridPoint: PieceColor] = [:]
    public var score = ScoreBreakdown()
    public var streak = 0
    public var streakReset = false
    public var perfectBoard = false
    public var meterFilled = false
    public var trayRefilled = false
    public var gameOver = false
    public var newBest = false

    // Tower floors
    /// Set on a tower floor: where the floor stands after this placement.
    public var floorStatus: FloorStatus?
    /// Pieces added to the floor's limit by this placement (Prism Heart lens).
    public var extraPieces = 0
    /// A dead tray was replaced by Glass Shield instead of ending the floor.
    public var rescued = false
    /// Tray pieces turned after this placement (Reverse Tide warden).
    public var trayTurned = false

    public var floorEnded: Bool { floorStatus == .cleared || floorStatus == .failed }
}

public enum MoveError: Error, Equatable, Sendable {
    case gameOver
    case choosingPower
    case noPiece
    case doesNotFit
    case keepOccupied
    case noPowerHeld
    case wrongPower
    case floorOver
    case keepLocked
}

/// The rules of Prismo, applied to a `GameState`.
/// A value type: copy it to try a move, or keep history for undo later.
public struct GameEngine: Sendable {
    public private(set) var state: GameState

    public init(state: GameState) {
        self.state = state
    }

    public init(seed: UInt64, bestScore: Int = 0) {
        self.state = GameState(seed: seed, bestScore: bestScore)
    }

    // MARK: Queries

    public func canPlace(from source: PieceSource, at origin: GridPoint) -> Bool {
        guard let piece = state.piece(at: source) else { return false }
        return state.board.canPlace(piece.shape, at: origin)
    }

    /// Lines that would clear if the piece were dropped here (for the glow preview).
    public func previewLines(from source: PieceSource, at origin: GridPoint) -> [Line] {
        guard let piece = state.piece(at: source) else { return [] }
        return state.board.linesCompleted(byPlacing: piece.shape, at: origin,
                                          rule: state.tower?.lineRule ?? .all)
    }

    // MARK: Placing

    @discardableResult
    public mutating func place(from source: PieceSource, at origin: GridPoint) throws(MoveError) -> MoveOutcome {
        guard !state.isGameOver else { throw .gameOver }
        guard !state.isChoosingPower else { throw .choosingPower }
        guard state.tower?.isOver != true else { throw .floorOver }
        guard let piece = state.piece(at: source) else { throw .noPiece }
        guard state.board.canPlace(piece.shape, at: origin) else { throw .doesNotFit }
        let floor = state.tower

        var outcome = MoveOutcome()
        outcome.placedCells = state.board.place(piece, at: origin)
        removePiece(at: source)
        state.moves += 1

        // Lines
        let lines = state.board.completedLines(rule: floor?.lineRule ?? .all)
        let boardBeforeClear = state.board
        let harmony = lines.filter {
            boardBeforeClear.isHarmony($0, tolerance: floor?.harmonyTolerance ?? 0,
                                       excluding: floor?.noHarmonyColor)
        }
        for line in lines {
            for p in line.cells(size: state.board.size) {
                outcome.clearedColors[p] = state.board[p]
            }
        }
        outcome.clearedLines = lines
        outcome.harmonyLines = harmony
        outcome.clearedCells = state.board.clear(lines)
        outcome.perfectBoard = !lines.isEmpty && state.board.isEmpty

        // Streak
        if lines.isEmpty {
            state.placementsWithoutClear += 1
            if state.placementsWithoutClear >= state.rules.streakGrace, state.streak > 0 {
                state.streak = 0
                outcome.streakReset = true
            }
        } else {
            state.placementsWithoutClear = 0
            state.streak += 1
        }
        outcome.streak = state.streak

        // Score
        outcome.score = state.rules.score(
            placedCells: outcome.placedCells.count,
            clearedCells: outcome.clearedCells.count,
            lines: lines.count,
            harmonyLines: harmony.count,
            streak: state.streak,
            boardEmptied: outcome.perfectBoard,
            boardSize: state.board.size
        )
        if let floor {
            let size = boardBeforeClear.size
            let amberLines = lines.filter { line in
                line.cells(size: size).contains { boardBeforeClear[$0] == .amber }
            }.count
            let rainbowLines = lines.filter { line in
                Set(line.cells(size: size).compactMap { boardBeforeClear[$0] }).count == PieceColor.allCases.count
            }.count
            outcome.score.lensBonus = floor.lensBonus(placedCells: outcome.placedCells.count,
                                                      lines: lines.count,
                                                      amberLines: amberLines,
                                                      rainbowLines: rainbowLines)
            outcome.score.lensMultiplier = floor.lensMultiplier(lines: lines.count)
        }
        let previousScore = state.score
        state.score += outcome.score.total
        if state.score > state.bestScore {
            // Fires once, on the move that first passes an earlier best.
            outcome.newBest = state.bestScore > 0 && previousScore < state.bestScore
            state.bestScore = state.score
        }

        // Prism meter
        let charge = harmony.count * state.rules.meterPerHarmonyLine
            + max(0, lines.count - 1) * state.rules.meterPerExtraLine
        outcome.meterFilled = addCharge(charge)

        // Tower floor: count the piece, then check the goal.
        if var floor = state.tower {
            floor.piecesUsed += 1
            outcome.extraPieces = harmony.count * floor.piecesPerHarmony
            floor.pieceLimit += outcome.extraPieces
            if state.score >= floor.targetScore {
                floor.status = .cleared
            } else if floor.piecesUsed >= floor.pieceLimit {
                floor.status = .failed
            }
            state.tower = floor
            outcome.floorStatus = floor.status
            if floor.isOver {
                // The floor is done: no power to pick and nothing more to deal.
                state.isChoosingPower = false
                outcome.meterFilled = false
                return outcome
            }
            if floor.turnTrayAfterPlacement, state.tray.contains(where: { $0 != nil }) {
                state.tray = state.tray.map { $0?.rotatedClockwise() }
                outcome.trayTurned = true
            }
        }

        // Tray
        if state.tray.allSatisfy({ $0 == nil }) {
            refillTray()
            outcome.trayRefilled = true
        }

        let rescuesBefore = state.tower?.rescuesLeft ?? 0
        outcome.gameOver = checkGameOver()
        outcome.rescued = (state.tower?.rescuesLeft ?? 0) < rescuesBefore
        return outcome
    }

    // MARK: Keep slot

    /// Moves a tray piece into the empty Keep slot.
    public mutating func keep(trayIndex: Int) throws(MoveError) {
        guard !state.isGameOver else { throw .gameOver }
        guard state.tower?.isOver != true else { throw .floorOver }
        guard state.tower?.keepLocked != true else { throw .keepLocked }
        guard state.keep == nil else { throw .keepOccupied }
        guard let piece = state.piece(at: .tray(trayIndex)) else { throw .noPiece }
        state.keep = piece
        state.tray[trayIndex] = nil
        // Keeping the last tray piece empties the tray, so deal a new one.
        if state.tray.allSatisfy({ $0 == nil }) { refillTray() }
        _ = checkGameOver()
    }

    // MARK: Powers

    /// Called when the meter is full and the player picks a power.
    public mutating func choosePower(_ power: Power) throws(MoveError) {
        guard state.isChoosingPower else { throw .noPowerHeld }
        state.isChoosingPower = false
        state.heldPower = power
        state.meter = 0
        state.isGameOver = false
        _ = checkGameOver()
    }

    public mutating func useTurn(on source: PieceSource) throws(MoveError) {
        guard state.heldPower == .turn else { throw .wrongPower }
        guard let piece = state.piece(at: source) else { throw .noPiece }
        let rotated = piece.rotatedClockwise()
        switch source {
        case .tray(let i): state.tray[i] = rotated
        case .keep:        state.keep = rotated
        }
        state.heldPower = nil
        _ = checkGameOver()
    }

    public mutating func useRecast() throws(MoveError) {
        guard state.heldPower == .recast else { throw .wrongPower }
        refillTray()
        state.heldPower = nil
        _ = checkGameOver()
    }

    /// Clears a 3×3 area. Flare clears don't score, so the power can't be farmed.
    @discardableResult
    public mutating func useFlare(center: GridPoint) throws(MoveError) -> Set<GridPoint> {
        guard state.heldPower == .flare else { throw .wrongPower }
        guard state.board.contains(center) else { throw .doesNotFit }
        let cleared = state.board.clearArea(center: center)
        state.heldPower = nil
        _ = checkGameOver()
        return cleared
    }

    // MARK: Helpers

    private mutating func removePiece(at source: PieceSource) {
        switch source {
        case .tray(let i): state.tray[i] = nil
        case .keep:        state.keep = nil
        }
    }

    private mutating func refillTray() {
        state.tray = state.generator
            .makeTray(for: state.board, score: state.score, options: state.tower?.dealOptions ?? DealOptions())
            .map { Optional($0) }
    }

    /// Adds meter charge. Returns true if this filled the meter.
    private mutating func addCharge(_ amount: Int) -> Bool {
        guard amount > 0, !state.isChoosingPower else { return false }
        // While a power is held the meter keeps charging but waits at full.
        state.meter = min(state.rules.meterMax, state.meter + amount)
        if state.meter >= state.rules.meterMax, state.heldPower == nil {
            state.isChoosingPower = true
            return true
        }
        return false
    }

    /// Game over when no piece fits and no held power could open a move.
    /// On a tower floor, Glass Shield deals a fresh tray once instead.
    @discardableResult
    private mutating func checkGameOver() -> Bool {
        if state.tower?.isOver == true { state.isGameOver = false; return false }
        if isStuck(), var floor = state.tower, floor.rescuesLeft > 0 {
            floor.rescuesLeft -= 1
            state.tower = floor
            refillTray()
        }
        state.isGameOver = isStuck()
        return state.isGameOver
    }

    /// No piece fits and no held power could open a move.
    private func isStuck() -> Bool {
        if state.isChoosingPower { return false }
        let pieces = state.tray.compactMap { $0 } + [state.keep].compactMap { $0 }
        let board = state.board

        let anyFits = pieces.contains { board.fitsAnywhere($0.shape) }
        var rescued = false
        if !anyFits, let power = state.heldPower {
            switch power {
            case .recast, .flare:
                rescued = true
            case .turn:
                rescued = pieces.contains { piece in
                    PieceCatalog.uniqueRotations(of: piece.shape).contains { board.fitsAnywhere($0) }
                }
            }
        }
        return !anyFits && !rescued
    }
}
