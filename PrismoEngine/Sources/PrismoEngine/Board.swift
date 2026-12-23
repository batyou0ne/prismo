/// A full row or column on the board.
public enum Line: Hashable, Codable, Sendable {
    case row(Int)
    case column(Int)

    public func cells(size: Int) -> [GridPoint] {
        switch self {
        case .row(let r):    return (0..<size).map { GridPoint(row: r, col: $0) }
        case .column(let c): return (0..<size).map { GridPoint(row: $0, col: c) }
        }
    }
}

/// The square play field. Each cell is empty (nil) or holds a gem color.
public struct Board: Equatable, Codable, Sendable {
    public static let defaultSize = 8

    public let size: Int
    private var storage: [PieceColor?]

    public init(size: Int = Board.defaultSize) {
        self.size = size
        self.storage = Array(repeating: nil, count: size * size)
    }

    public func contains(_ p: GridPoint) -> Bool {
        p.row >= 0 && p.row < size && p.col >= 0 && p.col < size
    }

    public subscript(_ p: GridPoint) -> PieceColor? {
        get { storage[p.row * size + p.col] }
        set { storage[p.row * size + p.col] = newValue }
    }

    public subscript(row: Int, col: Int) -> PieceColor? {
        get { self[GridPoint(row: row, col: col)] }
        set { self[GridPoint(row: row, col: col)] = newValue }
    }

    public var isEmpty: Bool { storage.allSatisfy { $0 == nil } }
    public var filledCount: Int { storage.lazy.filter { $0 != nil }.count }

    // MARK: Placement

    /// True if every cell of `shape`, shifted by `origin`, is on the board and empty.
    public func canPlace(_ shape: PieceShape, at origin: GridPoint) -> Bool {
        shape.cells.allSatisfy { cell in
            let p = cell + origin
            return contains(p) && self[p] == nil
        }
    }

    /// Every origin where `shape` fits.
    public func validOrigins(for shape: PieceShape) -> [GridPoint] {
        guard shape.width <= size, shape.height <= size else { return [] }
        var result: [GridPoint] = []
        for r in 0...(size - shape.height) {
            for c in 0...(size - shape.width) {
                let origin = GridPoint(row: r, col: c)
                if canPlace(shape, at: origin) { result.append(origin) }
            }
        }
        return result
    }

    public func fitsAnywhere(_ shape: PieceShape) -> Bool {
        guard shape.width <= size, shape.height <= size else { return false }
        for r in 0...(size - shape.height) {
            for c in 0...(size - shape.width) where canPlace(shape, at: GridPoint(row: r, col: c)) {
                return true
            }
        }
        return false
    }

    /// Writes the piece's cells. Returns the board cells that were filled.
    /// Precondition: `canPlace(piece.shape, at: origin)`.
    @discardableResult
    public mutating func place(_ piece: Piece, at origin: GridPoint) -> [GridPoint] {
        precondition(canPlace(piece.shape, at: origin), "Invalid placement")
        let points = piece.shape.cells.map { $0 + origin }
        for p in points { self[p] = piece.color }
        return points
    }

    // MARK: Lines

    public func isComplete(_ line: Line) -> Bool {
        line.cells(size: size).allSatisfy { self[$0] != nil }
    }

    /// A complete line whose cells all share one color.
    /// - Parameters:
    ///   - tolerance: how many gems may differ from the main color (Mirror lens).
    ///   - banned: a main color that never counts as Harmony (Heavy Violet warden).
    public func isHarmony(_ line: Line, tolerance: Int = 0, excluding banned: PieceColor? = nil) -> Bool {
        let colors = line.cells(size: size).compactMap { self[$0] }
        guard colors.count == size else { return false }
        var counts: [PieceColor: Int] = [:]
        for color in colors { counts[color, default: 0] += 1 }
        guard let main = counts.max(by: { $0.value < $1.value }) else { return false }
        if let banned, main.key == banned { return false }
        return main.value >= size - max(0, tolerance)
    }

    /// Complete lines that clear under `rule`.
    public func completedLines(rule: LineRule = .all) -> [Line] {
        let rows = (0..<size).map(Line.row).filter(isComplete)
        let cols = (0..<size).map(Line.column).filter(isComplete)
        return (rows + cols).filter(rule.allows)
    }

    /// The lines that placing `shape` at `origin` would complete.
    /// Used by the view model to glow lines before the drop.
    public func linesCompleted(byPlacing shape: PieceShape, at origin: GridPoint, rule: LineRule = .all) -> [Line] {
        guard canPlace(shape, at: origin) else { return [] }
        var copy = self
        for cell in shape.cells { copy[cell + origin] = .coral }
        return copy.completedLines(rule: rule)
    }

    /// Empties the given lines. Cells where a row and column cross are cleared once.
    /// Returns the distinct cleared cells.
    @discardableResult
    public mutating func clear(_ lines: [Line]) -> Set<GridPoint> {
        var cleared = Set<GridPoint>()
        for line in lines {
            cleared.formUnion(line.cells(size: size))
        }
        for p in cleared { self[p] = nil }
        return cleared
    }

    /// Empties a square area centred on `center` (clipped to the board). Used by Flare.
    @discardableResult
    public mutating func clearArea(center: GridPoint, radius: Int = 1) -> Set<GridPoint> {
        var cleared = Set<GridPoint>()
        for r in (center.row - radius)...(center.row + radius) {
            for c in (center.col - radius)...(center.col + radius) {
                let p = GridPoint(row: r, col: c)
                if contains(p), self[p] != nil {
                    self[p] = nil
                    cleared.insert(p)
                }
            }
        }
        return cleared
    }
}
