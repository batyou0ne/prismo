/// Which completed lines clear. Wardens change this.
public enum LineRule: String, Codable, Sendable {
    case all
    case columnsOnly
    case rowsOnly

    public func allows(_ line: Line) -> Bool {
        switch (self, line) {
        case (.all, _): return true
        case (.columnsOnly, .column(_)): return true
        case (.rowsOnly, .row(_)): return true
        default: return false
        }
    }
}

/// Where one tower floor stands.
public enum FloorStatus: String, Codable, Sendable {
    case playing
    case cleared
    case failed
}

/// Extra instructions for the piece dealer on a tower floor.
public struct DealOptions: Codable, Sendable, Equatable {
    /// Every tray holds one single-cell piece (Sand Grain lens).
    public var dotEachTray = false
    /// Every tray holds one large piece of this color (Heavy Violet warden).
    public var heavyColor: PieceColor?

    public init(dotEachTray: Bool = false, heavyColor: PieceColor? = nil) {
        self.dotEachTray = dotEachTray
        self.heavyColor = heavyColor
    }

    public var isPlain: Bool { !dotEachTray && heavyColor == nil }
}

/// The rules of one tower floor. Carried inside `GameState.tower`,
/// so the normal engine applies them and a saved floor restores exactly.
/// Endless and Daily games have `tower == nil` and play as before.
public struct FloorRules: Codable, Sendable, Equatable {
    // Goal
    public var targetScore: Int
    public var pieceLimit: Int
    public var piecesUsed = 0
    public var status: FloorStatus = .playing

    // Warden rules
    public var lineRule: LineRule = .all
    /// Lines whose main color is this one never count as Harmony.
    public var noHarmonyColor: PieceColor?
    /// Each tray brings one large piece of this color.
    public var heavyColor: PieceColor?
    /// After every placement the pieces left in the tray turn 90° clockwise.
    public var turnTrayAfterPlacement = false
    public var keepLocked = false

    // Lens effects
    /// How many off-color gems a line may hold and still be Harmony.
    public var harmonyTolerance = 0
    public var bonusPerLine = 0
    /// Bonus for each cleared line that holds at least one amber gem.
    public var amberLineBonus = 0
    /// Bonus for each cleared line that holds all five colors.
    public var rainbowLineBonus = 0
    /// Multiplies the clear points when two or more lines clear at once.
    public var multiLineBoost = 1.0
    /// Extra pieces granted for each Harmony line.
    public var piecesPerHarmony = 0
    public var dotEachTray = false
    /// Bonus for placing a piece of five cells or more.
    public var largePieceBonus = 0
    /// Times this floor can deal a fresh tray instead of ending the run.
    public var rescuesLeft = 0

    public init(targetScore: Int, pieceLimit: Int) {
        self.targetScore = targetScore
        self.pieceLimit = pieceLimit
    }

    public var piecesLeft: Int { max(0, pieceLimit - piecesUsed) }
    public var isOver: Bool { status != .playing }

    public var dealOptions: DealOptions {
        DealOptions(dotEachTray: dotEachTray, heavyColor: heavyColor)
    }

    /// Flat lens points for one placement.
    public func lensBonus(placedCells: Int, lines: Int, amberLines: Int, rainbowLines: Int) -> Int {
        var bonus = placedCells >= 5 ? largePieceBonus : 0
        guard lines > 0 else { return bonus }
        bonus += lines * bonusPerLine
        bonus += amberLines * amberLineBonus
        bonus += rainbowLines * rainbowLineBonus
        return bonus
    }

    /// Lens multiplier on the clear points for one placement.
    public func lensMultiplier(lines: Int) -> Double {
        lines >= 2 ? multiLineBoost : 1
    }
}
