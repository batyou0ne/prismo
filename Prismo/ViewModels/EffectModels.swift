import SwiftUI
import PrismoEngine

/// One glass shard flying out of a cleared cell.
struct Shard: Sendable {
    var origin: CGPoint
    var velocity: CGVector
    var color: PieceColor
    var size: CGFloat
    var spin: Double
    var rotation: Double
}

/// A burst of shards drawn by `ShardBurstView`, removed after `lifetime`.
struct ShardBurst: Identifiable, Sendable {
    let id = UUID()
    let createdAt: Date
    let shards: [Shard]
    static let lifetime: TimeInterval = 0.85
}

/// A bright sweep over a cleared row or column.
struct LineFlash: Identifiable, Sendable {
    let id = UUID()
    let line: Line
    let isHarmony: Bool
}

/// Floating text like "+240" or "HARMONY ×3".
struct ScorePopup: Identifiable, Sendable {
    enum Style: Sendable { case points, harmony, combo, perfect, best }
    let id = UUID()
    let text: String
    let position: CGPoint
    let style: Style
    let delay: Double
}
