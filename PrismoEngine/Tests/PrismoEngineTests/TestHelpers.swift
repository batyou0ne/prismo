@testable import PrismoEngine

extension Board {
    /// Fills every cell of a row except the given columns.
    mutating func fillRow(_ row: Int, color: PieceColor, except skip: Set<Int> = []) {
        for c in 0..<size where !skip.contains(c) { self[row, c] = color }
    }

    mutating func fillColumn(_ col: Int, color: PieceColor, except skip: Set<Int> = []) {
        for r in 0..<size where !skip.contains(r) { self[r, col] = color }
    }
}

func piece(_ family: String, _ color: PieceColor = .sky) -> Piece {
    Piece(shape: PieceCatalog.shape(named: family)!, color: color)
}

/// A state with an empty tray and keep, ready for a test to set up.
func makeState(board: Board = Board(), tray: [Piece?]) -> GameState {
    var s = GameState(seed: 42)
    s.board = board
    s.tray = tray
    s.keep = nil
    return s
}
