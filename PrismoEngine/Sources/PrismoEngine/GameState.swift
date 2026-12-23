/// The three powers a full Prism meter offers.
public enum Power: String, Codable, CaseIterable, Sendable {
    /// Rotate one tray piece 90°.
    case turn
    /// Replace the whole tray with new pieces.
    case recast
    /// Clear a 3×3 area.
    case flare
}

/// Where a piece is picked up from.
public enum PieceSource: Hashable, Codable, Sendable {
    case tray(Int)
    case keep
}

/// Everything needed to save and restore a run.
public struct GameState: Codable, Sendable, Equatable {
    public var board: Board
    /// Fixed slots; a placed piece leaves its slot empty (nil) until the tray refills.
    public var tray: [Piece?]
    public var keep: Piece?
    public var score: Int = 0
    public var bestScore: Int
    /// Consecutive placements that cleared at least one line.
    public var streak: Int = 0
    /// Placements in a row with no clear; resets the streak at `rules.streakGrace`.
    public var placementsWithoutClear: Int = 0
    public var meter: Int = 0
    /// A full meter waiting for the player to pick a power.
    public var isChoosingPower: Bool = false
    public var heldPower: Power?
    public var isGameOver: Bool = false
    public var moves: Int = 0
    public var generator: PieceGenerator
    public var rules: ScoringRules
    /// Set only on a Broken Prism Tower floor. Optional, so older saves still load.
    public var tower: FloorRules?

    public init(seed: UInt64, bestScore: Int = 0, rules: ScoringRules = ScoringRules(), boardSize: Int = Board.defaultSize) {
        self.board = Board(size: boardSize)
        self.generator = PieceGenerator(seed: seed)
        self.rules = rules
        self.bestScore = bestScore
        self.keep = nil
        self.tray = []
        self.tray = generator.makeTray(for: board, score: 0).map { Optional($0) }
    }

    public func piece(at source: PieceSource) -> Piece? {
        switch source {
        case .tray(let i): return tray.indices.contains(i) ? tray[i] : nil
        case .keep:        return keep
        }
    }

    public var meterProgress: Double { Double(meter) / Double(rules.meterMax) }
}
