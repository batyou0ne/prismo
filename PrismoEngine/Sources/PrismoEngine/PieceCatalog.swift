/// Every shape the generator can deal, with a base weight.
/// Rotations of a family share its weight equally.
public enum PieceCatalog {
    public struct Entry: Sendable {
        public let shape: PieceShape
        public let weight: Double
        /// Small shapes get rarer as the score climbs, big ones more common.
        public var isLarge: Bool { shape.cellCount >= 5 }
    }

    private static let families: [(name: String, pattern: [String], weight: Double)] = [
        ("Dot",     ["X"],                      3),
        ("Bar2",    ["XX"],                     5),
        ("Bar3",    ["XXX"],                    6),
        ("Bar4",    ["XXXX"],                   5),
        ("Bar5",    ["XXXXX"],                  3),
        ("Corner3", ["X.", "XX"],               6),
        ("Square",  ["XX", "XX"],               6),
        ("L4",      ["X.", "X.", "XX"],         7),
        ("J4",      [".X", ".X", "XX"],         7),
        ("T4",      ["XXX", ".X."],             6),
        ("S4",      [".XX", "XX."],             4),
        ("Z4",      ["XX.", ".XX"],             4),
        ("Corner5", ["X..", "X..", "XXX"],      3),
        ("Plus",    [".X.", "XXX", ".X."],      1.5),
    ]

    /// All distinct rotations of every family.
    public static let entries: [Entry] = {
        var result: [Entry] = []
        for family in families {
            let base = PieceShape(family: family.name, pattern: family.pattern)
            let rotations = uniqueRotations(of: base)
            let share = family.weight / Double(rotations.count)
            result += rotations.map { Entry(shape: $0, weight: share) }
        }
        return result
    }()

    public static func uniqueRotations(of shape: PieceShape) -> [PieceShape] {
        var seen: [PieceShape] = []
        var current = shape
        for _ in 0..<4 {
            if !seen.contains(where: { $0.cells == current.cells }) {
                seen.append(current)
            }
            current = current.rotatedClockwise()
        }
        return seen
    }

    public static func shape(named family: String) -> PieceShape? {
        entries.first { $0.shape.family == family }?.shape
    }
}
