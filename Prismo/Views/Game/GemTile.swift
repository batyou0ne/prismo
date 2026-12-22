import SwiftUI
import PrismoEngine

/// One glass gem. Rounded, with an inner sheen and a bright rim, not a bevelled brick.
struct GemTile: View {
    let color: PieceColor
    let size: CGFloat
    var isGhost = false

    var body: some View {
        let radius = size * Metrics.tileCornerRatio
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        ZStack {
            shape.fill(LinearGradient(
                colors: [Palette.highlight(for: color), Palette.color(for: color), Palette.shade(for: color)],
                startPoint: .topLeading, endPoint: .bottomTrailing))
            // Glass sheen on the upper half.
            shape.inset(by: size * 0.12)
                .fill(LinearGradient(colors: [.white.opacity(0.42), .white.opacity(0)],
                                     startPoint: .top, endPoint: .center))
            shape.strokeBorder(.white.opacity(0.35), lineWidth: max(1, size * 0.04))
        }
        .frame(width: size, height: size)
        .opacity(isGhost ? 0.38 : 1)
    }
}

/// A whole piece drawn with gems, sized by `cell`.
struct PieceView: View {
    let piece: Piece
    let cell: CGFloat
    var isGhost = false

    var body: some View {
        let tile = max(1, cell - Metrics.tileInset * 2)
        ZStack(alignment: .topLeading) {
            ForEach(piece.shape.cells, id: \.self) { p in
                GemTile(color: piece.color, size: tile, isGhost: isGhost)
                    .position(x: (CGFloat(p.col) + 0.5) * cell, y: (CGFloat(p.row) + 0.5) * cell)
            }
        }
        .frame(width: CGFloat(piece.shape.width) * cell, height: CGFloat(piece.shape.height) * cell)
    }
}
