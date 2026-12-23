import Foundation
import Testing
@testable import PrismoEngine

/// A tower floor state with the given board, tray, lenses and rules.
private func floorState(board: Board = Board(),
                        tray: [Piece?],
                        target: Int = 10_000,
                        limit: Int = 50,
                        lenses: [Lens] = [],
                        warden: Warden? = nil) -> GameState {
    var state = makeState(board: board, tray: tray)
    var rules = FloorRules(targetScore: target, pieceLimit: limit)
    warden?.apply(to: &rules)
    for lens in lenses { lens.apply(to: &rules, scoring: &state.rules) }
    state.tower = rules
    return state
}

/// Colors that never make a Harmony line: every color appears in a row of 8.
private func mixed(_ r: Int, _ c: Int) -> PieceColor {
    PieceColor.allCases[(r + c) % PieceColor.allCases.count]
}

/// Board where only single cells are free: two holes per row and column, none touching.
private func dotsOnlyBoard() -> Board {
    var board = Board()
    for r in 0..<8 { for c in 0..<8 where (r + c) % 4 != 0 { board[r, c] = mixed(r, c) } }
    return board
}

@Suite("Tower floor rules")
struct TowerFloorRuleTests {
    @Test func columnWardenIgnoresRows() throws {
        var board = Board()
        board.fillRow(0, color: .sky, except: [7])
        board.fillColumn(3, color: .coral, except: [0, 7])
        var engine = GameEngine(state: floorState(board: board, tray: [piece("Dot"), piece("Dot")],
                                                  warden: .columnWarden))
        let first = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(first.clearedLines.isEmpty)
        #expect(engine.state.board[0, 0] != nil)
        #expect(engine.previewLines(from: .tray(1), at: GridPoint(row: 7, col: 3)) == [.column(3)])
        let second = try engine.place(from: .tray(1), at: GridPoint(row: 7, col: 3))
        #expect(second.clearedLines == [.column(3)])
    }

    @Test func mirrorAllowsOneOffColorGem() {
        var board = Board()
        board.fillRow(0, color: .mint)
        board[0, 6] = .sky
        #expect(!board.isHarmony(.row(0)))
        #expect(board.isHarmony(.row(0), tolerance: 1))
        #expect(!board.isHarmony(.row(0), tolerance: 1, excluding: .mint))
    }

    @Test func heavyVioletLinesAreNeverHarmony() throws {
        var board = Board()
        board.fillRow(0, color: .violet, except: [7])
        var engine = GameEngine(state: floorState(board: board, tray: [piece("Dot", .violet), piece("Dot")],
                                                  warden: .heavyViolet))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(outcome.clearedLines == [.row(0)])
        #expect(outcome.harmonyLines.isEmpty)
    }

    @Test func heavyVioletDealsALargeVioletPiece() {
        var gen = PieceGenerator(seed: 11)
        let options = DealOptions(heavyColor: .violet)
        for _ in 0..<30 {
            let tray = gen.makeTray(for: Board(), score: 0, options: options)
            #expect(tray[0].color == .violet)
            #expect(tray[0].shape.cellCount >= 5)
        }
    }

    @Test func sandGrainDealsADotEveryTray() {
        var gen = PieceGenerator(seed: 12)
        for _ in 0..<30 {
            let tray = gen.makeTray(for: Board(), score: 0, options: DealOptions(dotEachTray: true))
            #expect(tray.last?.shape.cellCount == 1)
        }
    }

    @Test func reverseTideTurnsTrayAndSealsKeep() throws {
        var engine = GameEngine(state: floorState(tray: [piece("Dot"), piece("Bar3"), piece("L4")],
                                                  warden: .reverseTide))
        #expect(throws: MoveError.keepLocked) { try engine.keep(trayIndex: 1) }
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 4, col: 4))
        #expect(outcome.trayTurned)
        #expect(engine.state.tray[1]?.shape.height == 3)
        #expect(engine.state.tray[1]?.shape.width == 1)
    }

    @Test func reachingTheTargetClearsTheFloor() throws {
        var engine = GameEngine(state: floorState(tray: [piece("Square"), piece("Dot"), piece("Dot")],
                                                  target: 5, limit: 10))
        let first = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 0))
        #expect(first.floorStatus == .playing)
        #expect(!first.floorEnded)
        let second = try engine.place(from: .tray(1), at: GridPoint(row: 4, col: 4))
        #expect(second.floorStatus == .cleared)
        #expect(second.floorEnded)
        #expect(throws: MoveError.floorOver) {
            try engine.place(from: .tray(2), at: GridPoint(row: 6, col: 6))
        }
    }

    @Test func runningOutOfPiecesFailsTheFloor() throws {
        var engine = GameEngine(state: floorState(tray: [piece("Dot"), piece("Dot")], target: 1_000, limit: 1))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 0))
        #expect(outcome.floorStatus == .failed)
        #expect(engine.state.tower?.piecesLeft == 0)
        #expect(throws: MoveError.floorOver) { try engine.keep(trayIndex: 1) }
    }

    @Test func endingTheFloorCancelsAPowerChoice() throws {
        var board = Board()
        board.fillRow(0, color: .amber, except: [7])
        var state = floorState(board: board, tray: [piece("Dot", .amber), piece("Dot")], target: 100, limit: 10)
        state.meter = 90
        var engine = GameEngine(state: state)
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(outcome.floorStatus == .cleared)
        #expect(!outcome.meterFilled)
        #expect(!engine.state.isChoosingPower)
    }
}

@Suite("Tower lenses")
struct LensTests {
    @Test func sparkAndAmberAddFlatPoints() throws {
        var board = Board()
        for c in 0..<7 { board[0, c] = c % 2 == 0 ? .amber : .sky }
        board[5, 3] = .coral   // keeps the board from emptying (no perfect bonus)
        var engine = GameEngine(state: floorState(board: board, tray: [piece("Dot", .sky), piece("Dot")],
                                                  lenses: [.spark, .amber]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(outcome.harmonyLines.isEmpty)
        #expect(outcome.score.lensBonus == 65)
        #expect(outcome.score.total == 1 + 80 + 65)
    }

    @Test func rainbowLineBonus() throws {
        var board = Board()
        for c in 0..<7 { board[0, c] = mixed(0, c) }
        board[5, 3] = .coral
        var engine = GameEngine(state: floorState(board: board, tray: [piece("Dot", .coral), piece("Dot")],
                                                  lenses: [.rainbow]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(outcome.score.total == 1 + 80 + 60)
    }

    @Test func twinLightBoostsMultiLineClears() throws {
        var board = Board()
        for r in 0..<2 { for c in 0..<7 { board[r, c] = mixed(r, c) } }
        board[5, 3] = .coral
        let vertical = piece("Bar2").rotatedClockwise()
        var engine = GameEngine(state: floorState(board: board, tray: [vertical, piece("Dot")],
                                                  lenses: [.twinLight]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(outcome.clearedLines.count == 2)
        // 160 × 1.5 (two lines) × 1.3 (Twin Light) = 312, plus 2 placed cells.
        #expect(outcome.score.total == 314)
    }

    @Test func prismHeartAddsAPiecePerHarmony() throws {
        var board = Board()
        board.fillRow(0, color: .mint, except: [7])
        var engine = GameEngine(state: floorState(board: board, tray: [piece("Dot", .mint), piece("Dot")],
                                                  limit: 5, lenses: [.prismHeart]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(outcome.extraPieces == 1)
        #expect(engine.state.tower?.pieceLimit == 6)
        #expect(engine.state.tower?.piecesLeft == 5)
    }

    @Test func glassShieldReplacesADeadTrayOnce() throws {
        var engine = GameEngine(state: floorState(board: dotsOnlyBoard(),
                                                  tray: [piece("Dot"), piece("Bar5"), piece("Bar5")],
                                                  lenses: [.glassShield]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 0))
        #expect(outcome.clearedLines.isEmpty)
        #expect(outcome.rescued)
        #expect(!outcome.gameOver)
        #expect(engine.state.tower?.rescuesLeft == 0)
        #expect(engine.state.tray.compactMap { $0 }.contains { engine.state.board.fitsAnywhere($0.shape) })
    }

    @Test func withoutGlassShieldTheSameTrayEndsTheFloor() throws {
        var engine = GameEngine(state: floorState(board: dotsOnlyBoard(),
                                                  tray: [piece("Dot"), piece("Bar5"), piece("Bar5")]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 0))
        #expect(!outcome.rescued)
        #expect(outcome.gameOver)
    }

    @Test func scoringLensesChangeTheRules() {
        var floor = FloorRules(targetScore: 100, pieceLimit: 10)
        var rules = ScoringRules()
        for lens in [Lens.patience, .quickPrism, .wildfire, .crystal, .goldenRatio, .deepBreath, .mirror] {
            lens.apply(to: &floor, scoring: &rules)
        }
        #expect(rules.streakGrace == 5)
        #expect(rules.meterPerHarmonyLine == 53)
        #expect(rules.meterPerExtraLine == 23)
        #expect(rules.streakCap == 4)
        #expect(rules.streakMultiplier(streak: 2) == 1.3)
        #expect(rules.perfectBoardBonus == 1_500)
        #expect(rules.harmonyBonusPerLineFactor == 3)
        #expect(floor.pieceLimit == 13)
        #expect(floor.harmonyTolerance == 1)
    }

    @Test func endlessGamesAreUntouched() throws {
        var board = Board()
        for c in 0..<7 { board[0, c] = c % 2 == 0 ? .amber : .sky }
        board[5, 3] = .coral
        var engine = GameEngine(state: makeState(board: board, tray: [piece("Dot", .sky), piece("Dot")]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(outcome.floorStatus == nil)
        #expect(outcome.score.lensBonus == 0)
        #expect(outcome.score.total == 81)
    }
}

/// Clears floors by marking them cleared, taking the first lens offered each time.
private func climb(_ run: inout TowerRun, floors: Int) throws {
    for _ in 0..<floors {
        if let lens = run.lensOptions.first { try run.choose(lens) }
        guard var state = run.floorState else {
            Issue.record("No floor to play")
            return
        }
        state.score = state.tower!.targetScore
        state.tower!.status = .cleared
        run.finishFloor(with: state)
    }
}

@Suite("Tower runs")
struct TowerRunTests {
    @Test func planHasTwelveFloorsWithAWardenEveryFourth() {
        #expect(TowerPlan.floors.count == TowerPlan.floorsPerAct * TowerPlan.actCount)
        let wardens = TowerPlan.floors.compactMap(\.warden)
        #expect(wardens == Warden.allCases)
        for (i, floor) in TowerPlan.floors.enumerated() {
            #expect(floor.number == i + 1)
            #expect(floor.isWarden == ((i + 1) % TowerPlan.floorsPerAct == 0))
        }
        #expect(TowerPlan.floors[3].baseRules.lineRule == .columnsOnly)
        #expect(TowerPlan.floors[7].baseRules.heavyColor == .violet)
        #expect(TowerPlan.floors[11].baseRules.keepLocked)
    }

    @Test func newRunOffersThreeUnlockedLenses() throws {
        let run = TowerRun(seed: 5, unlocked: TowerProgress().unlockedLenses)
        let options = run.lensOptions
        #expect(options.count == 3)
        #expect(Set(options).count == 3)
        #expect(options.allSatisfy { TowerProgress().unlockedLenses.contains($0) })
        #expect(run.floorState == nil)
    }

    @Test func sameSeedSameOffers() {
        let a = TowerRun(seed: 77, unlocked: Lens.allCases)
        let b = TowerRun(seed: 77, unlocked: Lens.allCases)
        #expect(a.lensOptions == b.lensOptions)
        #expect(a.makeFloorState().tray.map { $0?.shape } == b.makeFloorState().tray.map { $0?.shape })
    }

    @Test func choosingStartsTheFloor() throws {
        var run = TowerRun(seed: 5, unlocked: TowerProgress().unlockedLenses)
        #expect(throws: TowerError.lensNotOffered) { try run.choose(.glassShield) }
        let lens = run.lensOptions[0]
        try run.choose(lens)
        #expect(run.phase == .playing)
        #expect(run.lenses == [lens])
        let state = try #require(run.floorState)
        #expect(state.tower?.targetScore == 250)
        #expect(throws: TowerError.notChoosingLens) { try run.choose(lens) }
    }

    @Test func floorLensesApplyToTheNewFloor() throws {
        var run = TowerRun(seed: 9, unlocked: [.deepBreath])
        try run.choose(.deepBreath)
        #expect(run.floorState?.tower?.pieceLimit == TowerPlan.floors[0].pieceLimit + 3)

        var seeded = TowerRun(seed: 9, unlocked: [.lightSeed])
        try seeded.choose(.lightSeed)
        #expect(seeded.floorState?.meter == 50)
    }

    @Test func clearingAFloorOffersNewLenses() throws {
        var run = TowerRun(seed: 5, unlocked: TowerProgress().unlockedLenses)
        let first = run.lensOptions[0]
        try run.choose(first)
        var state = try #require(run.floorState)
        let stillPlaying = run.finishFloor(with: state)
        #expect(stillPlaying == nil)

        state.score = 300
        state.tower?.status = .cleared
        let result = run.finishFloor(with: state)
        #expect(result == .cleared)
        #expect(run.floorsCleared == 1)
        #expect(run.floor.number == 2)
        #expect(run.totalScore == 300)
        #expect(run.lensOptions.count == 3)
        #expect(!run.lensOptions.contains(first))
    }

    @Test func failingAFloorEndsTheRun() throws {
        var run = TowerRun(seed: 5, unlocked: TowerProgress().unlockedLenses)
        try run.choose(run.lensOptions[0])
        var state = try #require(run.floorState)
        state.score = 120
        state.tower?.status = .failed
        let result = run.finishFloor(with: state)
        #expect(result == .failed)
        #expect(run.phase == .lost)
        #expect(run.isOver)
        #expect(run.totalScore == 120)
        #expect(run.wardensDefeated.isEmpty)
    }

    @Test func gameOverAlsoFailsTheFloor() throws {
        var run = TowerRun(seed: 5, unlocked: TowerProgress().unlockedLenses)
        try run.choose(run.lensOptions[0])
        var state = try #require(run.floorState)
        state.isGameOver = true
        let result = run.finishFloor(with: state)
        #expect(result == .failed)
    }

    @Test func climbingAllTwelveFloorsWins() throws {
        var run = TowerRun(seed: 21, unlocked: Lens.allCases)
        try climb(&run, floors: TowerPlan.floors.count)
        #expect(run.phase == .won)
        #expect(run.floorsCleared == 12)
        #expect(run.lenses.count == 12)
        #expect(run.wardensDefeated == Warden.allCases)
    }

    @Test func runningOutOfLensesSkipsTheChoice() throws {
        var run = TowerRun(seed: 3, unlocked: [.spark])
        try climb(&run, floors: 1)
        #expect(run.phase == .playing)
        #expect(run.floorState != nil)
        #expect(run.floor.number == 2)
    }

    @Test func abandoningKeepsTheScore() throws {
        var run = TowerRun(seed: 5, unlocked: TowerProgress().unlockedLenses)
        try run.choose(run.lensOptions[0])
        var state = try #require(run.floorState)
        state.score = 42
        run.update(state)
        run.abandon()
        #expect(run.phase == .lost)
        #expect(run.totalScore == 42)
    }

    @Test func runRoundTripsThroughJSON() throws {
        var run = TowerRun(seed: 5, unlocked: TowerProgress().unlockedLenses)
        try run.choose(run.lensOptions[1])
        let data = try JSONEncoder().encode(run)
        let decoded = try JSONDecoder().decode(TowerRun.self, from: data)
        #expect(decoded == run)
    }

    @Test func endlessSavesCarryNoTowerKey() throws {
        let state = GameEngine(seed: 7).state
        let data = try JSONEncoder().encode(state)
        let text = try #require(String(data: data, encoding: .utf8))
        #expect(!text.contains("\"tower\""))
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        #expect(decoded.tower == nil)
    }
}

@Suite("Tower progress")
struct TowerProgressTests {
    @Test func everyRunUnlocksALens() throws {
        var progress = TowerProgress()
        var run = TowerRun(seed: 1, unlocked: progress.unlockedLenses)
        run.abandon()
        let reward = progress.record(run)
        #expect(reward.newLenses == [Lens.allCases[TowerProgress.startingLensCount]])
        #expect(reward.newPages.isEmpty)
        #expect(progress.runs == 1)
        #expect(progress.unlockedLenses.count == TowerProgress.startingLensCount + 1)
    }

    @Test func beatingAWardenGivesAPageAndAnExtraLens() throws {
        var progress = TowerProgress()
        var run = TowerRun(seed: 2, unlocked: progress.unlockedLenses)
        try climb(&run, floors: 4)
        run.abandon()
        let reward = progress.record(run)
        #expect(reward.newLenses.count == 2)
        #expect(reward.newPages == [0])
        #expect(progress.bestFloor == 4)
        #expect(progress.journalPages == 1)

        // The same page is not found twice.
        var again = TowerRun(seed: 3, unlocked: progress.unlockedLenses)
        try climb(&again, floors: 4)
        again.abandon()
        let second = progress.record(again)
        #expect(second.newPages.isEmpty)
    }

    @Test func unlocksStopAtTheLastLens() throws {
        var progress = TowerProgress()
        progress.unlockedLensCount = Lens.allCases.count
        var run = TowerRun(seed: 4, unlocked: progress.unlockedLenses)
        run.abandon()
        let reward = progress.record(run)
        #expect(reward.newLenses.isEmpty)
        #expect(progress.unlockedLenses == Lens.allCases)
    }
}
