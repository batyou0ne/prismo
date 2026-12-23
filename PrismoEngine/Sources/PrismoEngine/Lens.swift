/// Passive rule changers collected during a tower run.
/// Case order is the unlock order: the first `TowerProgress.startingLensCount`
/// are open from the start, the rest unlock run by run.
/// Names and descriptions live in the app (`LensText`), so the engine stays UI-free.
public enum Lens: String, Codable, CaseIterable, Sendable {
    /// +25 points for every cleared line.
    case spark
    /// +40 points for every cleared line that holds an amber gem.
    case amber
    /// The streak survives 5 placements without a clear instead of 3.
    case patience
    /// Clearing 2 or more lines at once multiplies clear points by 1.3.
    case twinLight
    /// +3 pieces on every floor.
    case deepBreath
    /// Every tray holds a single-cell piece.
    case sandGrain
    /// The Prism meter charges 50% faster.
    case quickPrism
    /// Every floor starts with the Prism meter half full.
    case lightSeed
    /// A line with one off-color gem still counts as Harmony.
    case mirror
    /// Every Harmony line gives one extra piece.
    case prismHeart
    /// +60 points for a cleared line that holds all five colors.
    case rainbow
    /// The streak grows faster (+0.3 a step) and caps at ×4.
    case wildfire
    /// The perfect-board bonus is tripled.
    case crystal
    /// +20 points for placing a piece of five cells or more.
    case heavyHand
    /// Harmony lines score 4× instead of 3×.
    case goldenRatio
    /// Once per floor, a tray with no move is replaced instead of ending the run.
    case glassShield

    /// Applies this lens to a floor before it starts.
    public func apply(to floor: inout FloorRules, scoring rules: inout ScoringRules) {
        switch self {
        case .spark:
            floor.bonusPerLine += 25
        case .amber:
            floor.amberLineBonus += 40
        case .patience:
            rules.streakGrace = max(rules.streakGrace, 5)
        case .twinLight:
            floor.multiLineBoost *= 1.3
        case .deepBreath:
            floor.pieceLimit += 3
        case .sandGrain:
            floor.dotEachTray = true
        case .quickPrism:
            rules.meterPerHarmonyLine = Int((Double(rules.meterPerHarmonyLine) * 1.5).rounded())
            rules.meterPerExtraLine = Int((Double(rules.meterPerExtraLine) * 1.5).rounded())
        case .lightSeed:
            break   // Sets the starting meter; see `TowerRun.makeFloorState()`.
        case .mirror:
            floor.harmonyTolerance = max(floor.harmonyTolerance, 1)
        case .prismHeart:
            floor.piecesPerHarmony += 1
        case .rainbow:
            floor.rainbowLineBonus += 60
        case .wildfire:
            rules.streakStep = max(rules.streakStep, 0.3)
            rules.streakCap = max(rules.streakCap, 4)
        case .crystal:
            rules.perfectBoardBonus *= 3
        case .heavyHand:
            floor.largePieceBonus += 20
        case .goldenRatio:
            rules.harmonyBonusPerLineFactor = max(rules.harmonyBonusPerLineFactor, 3)
        case .glassShield:
            floor.rescuesLeft += 1
        }
    }
}
