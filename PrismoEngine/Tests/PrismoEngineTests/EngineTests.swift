import Foundation
import Testing
@testable import PrismoEngine

@Suite("Engine")
struct EngineTests {
    @Test func newGameHasThreePiecesAndIsAlive() {
        let engine = GameEngine(seed: 1)
        #expect(engine.state.tray.compactMap { $0 }.count == 3)
        #expect(!engine.state.isGameOver)
        #expect(engine.state.board.isEmpty)
    }

    @Test func sameSeedSameTray() {
        let a = GameEngine(seed: 99).state.tray.map { $0?.shape }
        let b = GameEngine(seed: 99).state.tray.map { $0?.shape }
        #expect(a == b)
    }

    @Test func placingEmptiesSlotAndScores() throws {
        var engine = GameEngine(state: makeState(tray: [piece("Square"), piece("Dot"), piece("Bar2")]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 0))
        #expect(outcome.placedCells.count == 4)
        #expect(engine.state.score == 4)
        #expect(engine.state.tray[0] == nil)
        #expect(!outcome.trayRefilled)
    }

    @Test func invalidPlacementThrows() {
        var engine = GameEngine(state: makeState(tray: [piece("Bar5"), nil, nil]))
        #expect(throws: MoveError.doesNotFit) {
            try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 6))
        }
        #expect(throws: MoveError.noPiece) {
            try engine.place(from: .tray(1), at: GridPoint(row: 0, col: 0))
        }
    }

    @Test func trayRefillsWhenEmpty() throws {
        var engine = GameEngine(state: makeState(tray: [piece("Dot"), nil, nil]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 4, col: 4))
        #expect(outcome.trayRefilled)
        #expect(engine.state.tray.compactMap { $0 }.count == 3)
    }

    @Test func harmonyClearChargesMeterAndTriples() throws {
        var board = Board()
        board.fillRow(0, color: .mint, except: [6, 7])
        board[5, 3] = .coral   // keeps the board from emptying (no perfect bonus)
        var engine = GameEngine(state: makeState(board: board, tray: [piece("Bar2", .mint), piece("Dot")]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 6))
        #expect(outcome.harmonyLines == [.row(0)])
        #expect(outcome.score.total == 2 + 240)
        #expect(engine.state.meter == 35)
        #expect(engine.state.streak == 1)
        #expect(outcome.clearedColors[GridPoint(row: 0, col: 0)] == .mint)
    }

    @Test func mixedLineIsNotHarmony() throws {
        var board = Board()
        board.fillRow(0, color: .mint, except: [6, 7])
        board[5, 3] = .coral
        var engine = GameEngine(state: makeState(board: board, tray: [piece("Bar2", .coral), piece("Dot")]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 6))
        #expect(outcome.harmonyLines.isEmpty)
        #expect(outcome.score.total == 2 + 80)
        #expect(engine.state.meter == 0)
    }

    @Test func perfectBoardBonus() throws {
        var board = Board()
        board.fillRow(5, color: .sky, except: [0])
        var engine = GameEngine(state: makeState(board: board, tray: [piece("Dot", .coral), piece("Dot")]))
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 5, col: 0))
        #expect(outcome.perfectBoard)
        #expect(outcome.score.perfectBonus == 500)
    }

    @Test func streakResetsAfterGrace() throws {
        var state = makeState(tray: [piece("Dot"), piece("Dot"), piece("Dot")])
        state.streak = 4
        var engine = GameEngine(state: state)
        try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 0))
        try engine.place(from: .tray(1), at: GridPoint(row: 2, col: 2))
        #expect(engine.state.streak == 4)
        let outcome = try engine.place(from: .tray(2), at: GridPoint(row: 4, col: 4))
        #expect(outcome.streakReset)
        #expect(engine.state.streak == 0)
    }

    @Test func fullMeterOffersPowerThenBlocksMoves() throws {
        var board = Board()
        board.fillRow(0, color: .amber, except: [7])
        var state = makeState(board: board, tray: [piece("Dot", .amber), piece("Dot")])
        state.meter = 80
        var engine = GameEngine(state: state)
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 7))
        #expect(outcome.meterFilled)
        #expect(engine.state.isChoosingPower)
        #expect(throws: MoveError.choosingPower) {
            try engine.place(from: .tray(1), at: GridPoint(row: 3, col: 3))
        }
        try engine.choosePower(.flare)
        #expect(engine.state.heldPower == .flare)
        #expect(engine.state.meter == 0)
    }

    @Test func keepSlot() throws {
        var engine = GameEngine(state: makeState(tray: [piece("Bar3"), piece("Dot"), piece("Square")]))
        try engine.keep(trayIndex: 0)
        #expect(engine.state.keep?.shape.family == "Bar3")
        #expect(engine.state.tray[0] == nil)
        #expect(throws: MoveError.keepOccupied) { try engine.keep(trayIndex: 1) }
        try engine.place(from: .keep, at: GridPoint(row: 0, col: 0))
        #expect(engine.state.keep == nil)
    }

    @Test func gameOverWhenNothingFits() throws {
        // Checkerboard: only single dots fit.
        var board = Board()
        for r in 0..<8 { for c in 0..<8 where (r + c) % 2 == 0 { board[r, c] = .violet } }
        board[0, 1] = .violet // leaves the board with no room for a Bar2 anywhere
        var engine = GameEngine(state: makeState(board: board, tray: [piece("Dot"), piece("Square"), piece("Bar2")]))
        // Fill an empty cell with the dot; the remaining pieces cannot fit.
        let empty = (0..<8).flatMap { r in (0..<8).map { GridPoint(row: r, col: $0) } }.first { engine.state.board[$0] == nil }!
        let outcome = try engine.place(from: .tray(0), at: empty)
        #expect(outcome.gameOver)
        #expect(engine.state.isGameOver)
    }

    @Test func heldRecastPreventsGameOver() throws {
        var board = Board()
        for r in 0..<8 { for c in 0..<8 where (r + c) % 2 == 0 { board[r, c] = .violet } }
        var state = makeState(board: board, tray: [piece("Dot"), piece("Square"), piece("Bar2")])
        state.heldPower = .recast
        var engine = GameEngine(state: state)
        let outcome = try engine.place(from: .tray(0), at: GridPoint(row: 0, col: 1))
        #expect(!outcome.gameOver)
    }

    @Test func turnRotatesPiece() throws {
        var state = makeState(tray: [piece("Bar3"), nil, nil])
        state.heldPower = .turn
        var engine = GameEngine(state: state)
        try engine.useTurn(on: .tray(0))
        #expect(engine.state.tray[0]?.shape.height == 3)
        #expect(engine.state.heldPower == nil)
    }

    @Test func stateRoundTripsThroughJSON() throws {
        let engine = GameEngine(seed: 7)
        let data = try JSONEncoder().encode(engine.state)
        let decoded = try JSONDecoder().decode(GameState.self, from: data)
        #expect(decoded == engine.state)
    }
}

@Suite("Generator")
struct GeneratorTests {
    @Test func trayAlwaysHasAFittingPieceWhenPossible() {
        var gen = PieceGenerator(seed: 3)
        var board = Board()
        // Leave exactly one empty cell.
        for r in 0..<8 { for c in 0..<8 { board[r, c] = .sky } }
        board[4, 4] = nil
        for _ in 0..<50 {
            let tray = gen.makeTray(for: board, score: 0)
            #expect(tray.contains { board.fitsAnywhere($0.shape) })
        }
    }
}

@Suite("Daily")
struct DailyTests {
    @Test func sameDaySameBoard() {
        let a = DailyPuzzle(year: 2026, month: 12, day: 22)
        let b = DailyPuzzle(year: 2026, month: 12, day: 22)
        #expect(a.startingBoard() == b.startingBoard())
        #expect(a.makeState().tray.map { $0?.shape } == b.makeState().tray.map { $0?.shape })
        #expect(a.id == "2026-12-22")
    }

    @Test func differentDaysDiffer() {
        let a = DailyPuzzle(year: 2026, month: 12, day: 22)
        let b = DailyPuzzle(year: 2026, month: 12, day: 23)
        #expect(a.seed != b.seed)
    }

    @Test func startingBoardHasNoCompleteLines() {
        for d in 1...28 {
            let board = DailyPuzzle(year: 2027, month: 2, day: d).startingBoard()
            #expect(board.completedLines().isEmpty)
            #expect(board.filledCount >= 10)
        }
    }
}
