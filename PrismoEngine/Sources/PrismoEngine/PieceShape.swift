/// A set of cells normalised so the top-left of its bounding box is (0,0).
public struct PieceShape: Hashable, Codable, Sendable {
    /// Stable name of the base shape, e.g. "L4". Rotations share the same family.
    public let family: String
    public let cells: [GridPoint]
    public let width: Int
    public let height: Int

    public init(family: String, cells: [GridPoint]) {
        let minRow = cells.map(\.row).min() ?? 0
        let minCol = cells.map(\.col).min() ?? 0
        let normalised = cells
            .map { GridPoint(row: $0.row - minRow, col: $0.col - minCol) }
            .sorted { ($0.row, $0.col) < ($1.row, $1.col) }
        self.family = family
        self.cells = normalised
        self.width = (normalised.map(\.col).max() ?? -1) + 1
        self.height = (normalised.map(\.row).max() ?? -1) + 1
    }

    /// Builds a shape from rows of text, where "X" is a filled cell.
    /// `PieceShape(family: "L3", pattern: ["X.", "XX"])`
    public init(family: String, pattern: [String]) {
        var cells: [GridPoint] = []
        for (r, line) in pattern.enumerated() {
            for (c, ch) in line.enumerated() where ch == "X" {
                cells.append(GridPoint(row: r, col: c))
            }
        }
        self.init(family: family, cells: cells)
    }

    public var cellCount: Int { cells.count }

    /// The same shape turned 90° clockwise.
    public func rotatedClockwise() -> PieceShape {
        // (r, c) -> (c, height - 1 - r)
        PieceShape(
            family: family,
            cells: cells.map { GridPoint(row: $0.col, col: height - 1 - $0.row) }
        )
    }
}
