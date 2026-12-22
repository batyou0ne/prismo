import Testing
@testable import PrismoEngine

@Suite("Scoring")
struct ScoringTests {
    let rules = ScoringRules()

    @Test func placementOnly() {
        let s = rules.score(placedCells: 4, clearedCells: 0, lines: 0, harmonyLines: 0, streak: 0, boardEmptied: false, boardSize: 8)
        #expect(s.total == 4)
    }

    @Test func singleLineIsEighty() {
        let s = rules.score(placedCells: 3, clearedCells: 8, lines: 1, harmonyLines: 0, streak: 1, boardEmptied: false, boardSize: 8)
        #expect(s.clearTotal == 80)
        #expect(s.total == 83)
    }

    @Test func harmonyLineIsTriple() {
        let s = rules.score(placedCells: 0, clearedCells: 8, lines: 1, harmonyLines: 1, streak: 1, boardEmptied: false, boardSize: 8)
        #expect(s.clearTotal == 240)
    }

    @Test func multiLineAndStreak() {
        // 2 crossing lines = 15 cells = 150, ×1.5 lines, ×1.2 streak 2
        let s = rules.score(placedCells: 0, clearedCells: 15, lines: 2, harmonyLines: 0, streak: 2, boardEmptied: false, boardSize: 8)
        #expect(s.clearTotal == 270)
    }

    @Test func streakCaps() {
        #expect(rules.streakMultiplier(streak: 1) == 1)
        #expect(rules.streakMultiplier(streak: 50) == 3)
    }
}
