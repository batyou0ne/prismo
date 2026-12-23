// The Broken Prism Tower: a roguelite climb of 12 floors in 3 acts.
// Each floor is a fresh 8×8 board with a score target and a piece limit.
// Between floors the player takes one of three lenses that bend the rules
// for the rest of the run. The last floor of every act is a Warden that
// breaks one rule of the board.

/// The guardian at the end of each act.
public enum Warden: String, Codable, CaseIterable, Sendable {
    /// Act 1: only columns clear, rows never do.
    case columnWarden
    /// Act 2: every tray brings a large violet piece, and violet lines are never Harmony.
    case heavyViolet
    /// Act 3: the tray turns after every placement and the Keep slot is sealed.
    case reverseTide

    public func apply(to floor: inout FloorRules) {
        switch self {
        case .columnWarden:
            floor.lineRule = .columnsOnly
        case .heavyViolet:
            floor.heavyColor = .violet
            floor.noHarmonyColor = .violet
        case .reverseTide:
            floor.turnTrayAfterPlacement = true
            floor.keepLocked = true
        }
    }
}

/// One floor of the tower.
public struct TowerFloor: Sendable, Equatable {
    /// 1-based floor number.
    public let number: Int
    /// 1-based act number.
    public let act: Int
    public let targetScore: Int
    public let pieceLimit: Int
    public let warden: Warden?

    public var isWarden: Bool { warden != nil }

    /// The floor's rules before any lens.
    public var baseRules: FloorRules {
        var rules = FloorRules(targetScore: targetScore, pieceLimit: pieceLimit)
        warden?.apply(to: &rules)
        return rules
    }
}

/// The layout of the tower. All balancing numbers for floors live here.
public enum TowerPlan {
    public static let floorsPerAct = 4
    public static let actCount = 3
    /// Lenses offered between floors.
    public static let lensChoices = 3

    public static let floors: [TowerFloor] = [
        // Act 1: Glass Steps
        TowerFloor(number: 1, act: 1, targetScore: 250, pieceLimit: 14, warden: nil),
        TowerFloor(number: 2, act: 1, targetScore: 350, pieceLimit: 15, warden: nil),
        TowerFloor(number: 3, act: 1, targetScore: 450, pieceLimit: 16, warden: nil),
        TowerFloor(number: 4, act: 1, targetScore: 400, pieceLimit: 18, warden: .columnWarden),
        // Act 2: Violet Gallery
        TowerFloor(number: 5, act: 2, targetScore: 550, pieceLimit: 16, warden: nil),
        TowerFloor(number: 6, act: 2, targetScore: 650, pieceLimit: 17, warden: nil),
        TowerFloor(number: 7, act: 2, targetScore: 750, pieceLimit: 18, warden: nil),
        TowerFloor(number: 8, act: 2, targetScore: 700, pieceLimit: 18, warden: .heavyViolet),
        // Act 3: Reverse Light
        TowerFloor(number: 9, act: 3, targetScore: 850, pieceLimit: 17, warden: nil),
        TowerFloor(number: 10, act: 3, targetScore: 950, pieceLimit: 18, warden: nil),
        TowerFloor(number: 11, act: 3, targetScore: 1_050, pieceLimit: 19, warden: nil),
        TowerFloor(number: 12, act: 3, targetScore: 950, pieceLimit: 20, warden: .reverseTide),
    ]
}

public enum TowerError: Error, Equatable, Sendable {
    case notChoosingLens
    case lensNotOffered
    case notPlaying
}

/// One climb. Codable, so a run survives the app closing mid-floor.
public struct TowerRun: Codable, Sendable, Equatable {
    public enum Phase: Codable, Sendable, Equatable {
        /// Waiting for the player to take one of these lenses.
        case choosingLens([Lens])
        case playing
        case won
        case lost
    }

    public let seed: UInt64
    /// Index into `TowerPlan.floors` of the floor being played or offered next.
    public private(set) var floorIndex = 0
    public private(set) var floorsCleared = 0
    public private(set) var lenses: [Lens] = []
    /// Score of every floor played, the failed one included.
    public private(set) var floorScores: [Int] = []
    public private(set) var phase: Phase
    /// The floor in progress. Kept in sync by the app after every move.
    public private(set) var floorState: GameState?
    /// Lenses this run may offer (the ones unlocked when it started).
    public let pool: [Lens]
    private var rng: SeededRandom

    public init(seed: UInt64, unlocked: [Lens]) {
        self.seed = seed
        self.pool = unlocked
        self.rng = SeededRandom(seed: seed ^ 0x1E45_7E45)
        self.phase = .playing
        offerLenses()
    }

    // MARK: Queries

    public var floor: TowerFloor {
        TowerPlan.floors[min(floorIndex, TowerPlan.floors.count - 1)]
    }

    public var totalScore: Int { floorScores.reduce(0, +) }
    public var isOver: Bool { phase == .won || phase == .lost }

    /// Wardens beaten in this run, in order.
    public var wardensDefeated: [Warden] {
        TowerPlan.floors.prefix(floorsCleared).compactMap(\.warden)
    }

    public var lensOptions: [Lens] {
        if case .choosingLens(let options) = phase { return options }
        return []
    }

    // MARK: Actions

    /// Takes one of the offered lenses and starts the next floor.
    public mutating func choose(_ lens: Lens) throws(TowerError) {
        guard case .choosingLens(let options) = phase else { throw .notChoosingLens }
        guard options.contains(lens) else { throw .lensNotOffered }
        lenses.append(lens)
        startFloor()
    }

    /// Stores the latest state of the floor in progress (for saving).
    public mutating func update(_ state: GameState) {
        guard phase == .playing else { return }
        floorState = state
    }

    /// Reads a floor's state and moves the run on if the floor is over.
    /// Returns the floor's result, or nil if it is still being played.
    @discardableResult
    public mutating func finishFloor(with state: GameState) -> FloorStatus? {
        guard phase == .playing else { return nil }
        let status: FloorStatus
        if state.tower?.status == .cleared {
            status = .cleared
        } else if state.tower?.status == .failed || state.isGameOver {
            status = .failed
        } else {
            floorState = state
            return nil
        }

        floorScores.append(state.score)
        floorState = nil
        if status == .cleared {
            floorsCleared += 1
            if floorsCleared >= TowerPlan.floors.count {
                phase = .won
            } else {
                floorIndex += 1
                offerLenses()
            }
        } else {
            phase = .lost
        }
        return status
    }

    /// Gives up the run. The current floor's score still counts.
    public mutating func abandon() {
        guard !isOver else { return }
        if phase == .playing, let state = floorState { floorScores.append(state.score) }
        floorState = nil
        phase = .lost
    }

    // MARK: Floors

    /// A fresh state for the current floor, with every lens applied.
    public func makeFloorState() -> GameState {
        let floorSeed = seed &+ UInt64(floorIndex + 1) &* 0x9E37_79B9_7F4A_7C15
        var state = GameState(seed: floorSeed, bestScore: 0)
        var rules = floor.baseRules
        for lens in lenses {
            lens.apply(to: &rules, scoring: &state.rules)
        }
        state.tower = rules
        if lenses.contains(.lightSeed) {
            state.meter = state.rules.meterMax / 2
        }
        if !rules.dealOptions.isPlain {
            state.tray = state.generator
                .makeTray(for: state.board, score: 0, options: rules.dealOptions)
                .map { Optional($0) }
        }
        return state
    }

    private mutating func startFloor() {
        floorState = makeFloorState()
        phase = .playing
    }

    private mutating func offerLenses() {
        let available = pool.filter { !lenses.contains($0) }
        let options = Array(available.shuffled(using: &rng).prefix(TowerPlan.lensChoices))
        if options.isEmpty {
            startFloor()
        } else {
            phase = .choosingLens(options)
        }
    }
}

/// What the tower remembers between runs.
public struct TowerProgress: Codable, Sendable, Equatable {
    public static let startingLensCount = 8

    public var runs = 0
    public var wins = 0
    /// Most floors cleared in one run.
    public var bestFloor = 0
    public var bestTotal = 0
    public var unlockedLensCount = TowerProgress.startingLensCount
    /// Journal pages found, one for each Warden beaten for the first time (0…3).
    public var journalPages = 0

    public init() {}

    public var unlockedLenses: [Lens] {
        Array(Lens.allCases.prefix(min(unlockedLensCount, Lens.allCases.count)))
    }

    public struct Reward: Sendable, Equatable {
        public var newLenses: [Lens] = []
        /// 0-based indices of journal pages found in this run.
        public var newPages: [Int] = []
        public var newBestFloor = false
        public var newBestTotal = false
    }

    /// Records a finished run. Every run unlocks one lens, plus one for each Warden beaten.
    public mutating func record(_ run: TowerRun) -> Reward {
        var reward = Reward()
        runs += 1
        if run.phase == .won { wins += 1 }

        if run.floorsCleared > bestFloor {
            reward.newBestFloor = bestFloor > 0
            bestFloor = run.floorsCleared
        }
        if run.totalScore > bestTotal {
            reward.newBestTotal = bestTotal > 0
            bestTotal = run.totalScore
        }

        let pages = min(Warden.allCases.count, run.wardensDefeated.count)
        if pages > journalPages {
            reward.newPages = Array(journalPages..<pages)
            journalPages = pages
        }

        let before = min(unlockedLensCount, Lens.allCases.count)
        let after = min(Lens.allCases.count, before + 1 + run.wardensDefeated.count)
        unlockedLensCount = after
        reward.newLenses = Array(Lens.allCases[before..<after])
        return reward
    }
}
