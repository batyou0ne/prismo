/// All scoring numbers in one place, so balancing never touches game logic.
public struct ScoringRules: Codable, Sendable, Equatable {
    public var pointsPerPlacedCell = 1
    public var pointsPerClearedCell = 10
    /// Extra points per Harmony line on top of its normal value: 2 × 80 makes a pure line worth 3×.
    public var harmonyBonusPerLineFactor = 2
    public var perfectBoardBonus = 500

    public var streakStep = 0.2
    public var streakCap = 3.0
    /// Placements in a row without a clear before the streak resets.
    public var streakGrace = 3

    public var meterMax = 100
    public var meterPerHarmonyLine = 35
    public var meterPerExtraLine = 15

    public init() {}

    /// 1 line ×1, 2 lines ×1.5, 3 lines ×2, 4+ lines ×3.
    public func multiLineMultiplier(lines: Int) -> Double {
        switch lines {
        case ...1: return 1
        case 2:    return 1.5
        case 3:    return 2
        default:   return 3
        }
    }

    /// Streak 1 → ×1.0, 2 → ×1.2, 3 → ×1.4 … capped.
    public func streakMultiplier(streak: Int) -> Double {
        guard streak > 1 else { return 1 }
        return min(streakCap, 1 + streakStep * Double(streak - 1))
    }
}

/// The breakdown of one placement's points, so the UI can show where they came from.
public struct ScoreBreakdown: Codable, Sendable, Equatable {
    public var placement = 0
    public var clearBase = 0
    public var harmonyBonus = 0
    public var multiLineMultiplier = 1.0
    public var streakMultiplier = 1.0
    public var perfectBonus = 0
    /// Tower lenses: flat points and a multiplier on the clear points.
    public var lensBonus = 0
    public var lensMultiplier = 1.0

    public init() {}

    public var clearTotal: Int {
        Int((Double(clearBase + harmonyBonus) * multiLineMultiplier * streakMultiplier * lensMultiplier).rounded())
    }

    public var total: Int { placement + clearTotal + perfectBonus + lensBonus }
}

extension ScoringRules {
    /// Pure function: points for one placement.
    /// - Parameters:
    ///   - placedCells: cells the piece covered.
    ///   - clearedCells: distinct cells removed by line clears.
    ///   - lines: number of lines cleared.
    ///   - harmonyLines: how many of those lines were a single color.
    ///   - streak: the streak value *after* this placement.
    ///   - boardEmptied: true if the board is empty after clearing.
    public func score(placedCells: Int,
                      clearedCells: Int,
                      lines: Int,
                      harmonyLines: Int,
                      streak: Int,
                      boardEmptied: Bool,
                      boardSize: Int) -> ScoreBreakdown {
        var b = ScoreBreakdown()
        b.placement = placedCells * pointsPerPlacedCell
        guard lines > 0 else { return b }
        b.clearBase = clearedCells * pointsPerClearedCell
        b.harmonyBonus = harmonyLines * harmonyBonusPerLineFactor * boardSize * pointsPerClearedCell
        b.multiLineMultiplier = multiLineMultiplier(lines: lines)
        b.streakMultiplier = streakMultiplier(streak: streak)
        b.perfectBonus = boardEmptied ? perfectBoardBonus : 0
        return b
    }
}
