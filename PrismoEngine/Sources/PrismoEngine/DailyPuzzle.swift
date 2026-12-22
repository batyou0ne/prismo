/// Daily Prism: everyone gets the same starting board and the same piece
/// sequence for a given day, plus a target score to beat.
public struct DailyPuzzle: Codable, Sendable, Equatable {
    public let year: Int
    public let month: Int
    public let day: Int
    public let seed: UInt64
    public let targetScore: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
        self.seed = SeededRandom.dailySeed(year: year, month: month, day: day)
        var rng = SeededRandom(seed: seed)
        self.targetScore = 1_500 + Int(rng.next() % 6) * 250   // 1500…2750
    }

    /// "2026-12-22", used as a storage key.
    public var id: String {
        func pad(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        return "\(year)-\(pad(month))-\(pad(day))"
    }

    /// A scattered starting board with no complete lines and room to play.
    public func startingBoard(size: Int = Board.defaultSize) -> Board {
        var rng = SeededRandom(seed: seed ^ 0xD1CE)
        var board = Board(size: size)
        let target = 14 + Int(rng.next() % 6)   // 14…19 filled cells
        var attempts = 0
        while board.filledCount < target, attempts < 500 {
            attempts += 1
            let p = GridPoint(row: Int(rng.next() % UInt64(size)), col: Int(rng.next() % UInt64(size)))
            guard board[p] == nil else { continue }
            board[p] = PieceColor.allCases.randomElement(using: &rng)
            if !board.completedLines().isEmpty { board[p] = nil }
        }
        return board
    }

    public func makeState(bestScore: Int = 0) -> GameState {
        var state = GameState(seed: seed, bestScore: bestScore)
        state.board = startingBoard()
        var gen = PieceGenerator(seed: seed)
        state.tray = gen.makeTray(for: state.board, score: 0).map { Optional($0) }
        state.generator = gen
        return state
    }
}
