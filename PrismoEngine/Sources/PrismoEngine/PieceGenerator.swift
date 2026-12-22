import Foundation

/// Deals trays of pieces. Fair by design: every new tray has at least
/// one piece that fits the current board, when any shape can fit at all.
public struct PieceGenerator: Codable, Sendable, Equatable {
    public var rng: SeededRandom
    public var traySize: Int
    /// Rerolls before falling back to a guaranteed-fit piece.
    public var maxAttempts = 12

    public init(seed: UInt64, traySize: Int = 3) {
        self.rng = SeededRandom(seed: seed)
        self.traySize = traySize
    }

    /// Weight of a catalog entry at a given score. Big shapes get more common over time.
    static func weight(of entry: PieceCatalog.Entry, score: Int) -> Double {
        let pressure = min(1.0, Double(score) / 5_000)   // 0 → 1 over the first 5k points
        if entry.isLarge { return entry.weight * (1 + pressure) }
        if entry.shape.cellCount <= 2 { return entry.weight * (1 - 0.5 * pressure) }
        return entry.weight
    }

    mutating func randomShape(score: Int, from entries: [PieceCatalog.Entry] = PieceCatalog.entries) -> PieceShape {
        let weights = entries.map { Self.weight(of: $0, score: score) }
        let total = weights.reduce(0, +)
        var roll = Double.random(in: 0..<total, using: &rng)
        for (entry, w) in zip(entries, weights) {
            if roll < w { return entry.shape }
            roll -= w
        }
        return entries[entries.count - 1].shape
    }

    mutating func randomColor() -> PieceColor {
        PieceColor.allCases.randomElement(using: &rng)!
    }

    /// A new tray for this board.
    public mutating func makeTray(for board: Board, score: Int) -> [Piece] {
        var tray: [Piece] = []
        for _ in 0..<maxAttempts {
            tray = (0..<traySize).map { _ in Piece(shape: randomShape(score: score), color: randomColor()) }
            if tray.contains(where: { board.fitsAnywhere($0.shape) }) { return tray }
        }
        // Fallback: swap the first piece for a random shape that does fit.
        let fitting = PieceCatalog.entries.filter { board.fitsAnywhere($0.shape) }
        if !fitting.isEmpty {
            tray[0] = Piece(shape: randomShape(score: score, from: fitting), color: randomColor())
        }
        return tray
    }

    /// A single fresh piece (used by Recast and tests).
    public mutating func makePiece(score: Int) -> Piece {
        Piece(shape: randomShape(score: score), color: randomColor())
    }
}
