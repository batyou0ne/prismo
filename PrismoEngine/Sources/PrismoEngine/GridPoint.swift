/// A cell position on the board. Row 0 is the top row, column 0 the left column.
public struct GridPoint: Hashable, Codable, Sendable, CustomStringConvertible {
    public var row: Int
    public var col: Int

    public init(row: Int, col: Int) {
        self.row = row
        self.col = col
    }

    public static func + (lhs: GridPoint, rhs: GridPoint) -> GridPoint {
        GridPoint(row: lhs.row + rhs.row, col: lhs.col + rhs.col)
    }

    public var description: String { "(\(row),\(col))" }
}
