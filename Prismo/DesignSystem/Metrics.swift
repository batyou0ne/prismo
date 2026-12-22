import CoreGraphics

enum Metrics {
    static let sideMargin: CGFloat = 16
    static let boardCorner: CGFloat = 14
    static let boardPadding: CGFloat = 6
    /// Gap between a tile and its cell edge.
    static let tileInset: CGFloat = 1.5
    static let tileCornerRatio: CGFloat = 0.2
    /// Tray pieces are drawn at this fraction of board size.
    static let trayScale: CGFloat = 0.6
    /// The dragged piece floats this many cells above the finger.
    static let liftCells: CGFloat = 1.6
}

/// Name of the shared coordinate space used by drag and drop.
enum GameSpace {
    static let name = "game"
}
