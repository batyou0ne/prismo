import SwiftUI
import PrismoEngine

struct BoardView: View {
    let model: GameViewModel

    var body: some View {
        let board = model.state.board
        GeometryReader { geo in
            let cell = geo.size.width / CGFloat(board.size)
            let tile = max(1, cell - Metrics.tileInset * 2)
            ZStack(alignment: .topLeading) {
                GridLines(size: board.size)
                    .stroke(Palette.cellLine, lineWidth: 1)

                // Lines that would clear: soft glow under the tiles.
                if let drag = model.drag {
                    ForEach(drag.lines, id: \.self) { line in
                        lineRect(line, cell: cell, boardSize: board.size)
                            .fill(Palette.color(for: drag.piece.color).opacity(0.22))
                            .overlay(lineRect(line, cell: cell, boardSize: board.size)
                                .stroke(Palette.color(for: drag.piece.color).opacity(0.7), lineWidth: 1.5))
                    }
                }

                // Placed gems.
                ForEach(0..<(board.size * board.size), id: \.self) { index in
                    let p = GridPoint(row: index / board.size, col: index % board.size)
                    if let color = board[p] {
                        GemTile(color: color, size: tile)
                            .scaleEffect(model.poppedCells.contains(p) ? 1.08 : 1)
                            .position(x: (CGFloat(p.col) + 0.5) * cell, y: (CGFloat(p.row) + 0.5) * cell)
                            .transition(.scale(scale: 0.4).combined(with: .opacity))
                    }
                }

                // Ghost preview where the piece will land.
                if let drag = model.drag, let origin = drag.origin {
                    ForEach(drag.piece.shape.cells, id: \.self) { c in
                        GemTile(color: drag.piece.color, size: tile, isGhost: true)
                            .position(x: (CGFloat(c.col + origin.col) + 0.5) * cell,
                                      y: (CGFloat(c.row + origin.row) + 0.5) * cell)
                    }
                }

                // Sweep over cleared lines.
                ForEach(model.flashes) { flash in
                    LineFlashView(isHarmony: flash.isHarmony)
                        .frame(width: lineSize(flash.line, cell: cell, boardSize: board.size).width,
                               height: lineSize(flash.line, cell: cell, boardSize: board.size).height)
                        .position(lineCenter(flash.line, cell: cell, boardSize: board.size))
                        .transition(.opacity)
                }

                if model.interaction == .flareTargeting {
                    FlareTargetHint()
                }
            }
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: model.poppedCells)
        }
        .aspectRatio(1, contentMode: .fit)
        .contentShape(Rectangle())
        .onGeometryChange(for: CGRect.self) { proxy in
            proxy.frame(in: .named(GameSpace.name))
        } action: { frame in
            model.boardFrame = frame
        }
        .onTapGesture(coordinateSpace: .named(GameSpace.name)) { location in
            model.boardTapped(at: location)
        }
        .padding(Metrics.boardPadding)
        .background(
            RoundedRectangle(cornerRadius: Metrics.boardCorner, style: .continuous)
                .fill(Palette.boardFill)
                .background(.ultraThinMaterial.opacity(0.35),
                            in: RoundedRectangle(cornerRadius: Metrics.boardCorner, style: .continuous))
        )
        .overlay(
            RoundedRectangle(cornerRadius: Metrics.boardCorner, style: .continuous)
                .stroke(model.interaction == .flareTargeting ? Palette.accent.opacity(0.8) : Palette.boardStroke,
                        lineWidth: model.interaction == .flareTargeting ? 2 : 1)
        )
        .keyframeAnimator(initialValue: 0.0, trigger: model.shakeBoard) { content, x in
            content.offset(x: x)
        } keyframes: { _ in
            KeyframeTrack {
                CubicKeyframe(7, duration: 0.05)
                CubicKeyframe(-6, duration: 0.07)
                CubicKeyframe(4, duration: 0.07)
                CubicKeyframe(0, duration: 0.08)
            }
        }
    }

    private func lineSize(_ line: Line, cell: CGFloat, boardSize: Int) -> CGSize {
        switch line {
        case .row:    CGSize(width: cell * CGFloat(boardSize), height: cell)
        case .column: CGSize(width: cell, height: cell * CGFloat(boardSize))
        }
    }

    private func lineCenter(_ line: Line, cell: CGFloat, boardSize: Int) -> CGPoint {
        let full = cell * CGFloat(boardSize)
        switch line {
        case .row(let r):    return CGPoint(x: full / 2, y: (CGFloat(r) + 0.5) * cell)
        case .column(let c): return CGPoint(x: (CGFloat(c) + 0.5) * cell, y: full / 2)
        }
    }

    private func lineRect(_ line: Line, cell: CGFloat, boardSize: Int) -> some Shape {
        let size = lineSize(line, cell: cell, boardSize: boardSize)
        let center = lineCenter(line, cell: cell, boardSize: boardSize)
        let rect = CGRect(x: center.x - size.width / 2, y: center.y - size.height / 2,
                          width: size.width, height: size.height)
        return RoundedRectangle(cornerRadius: cell * 0.2, style: .continuous)
            .path(in: rect)
    }
}

/// Hairline cell grid.
struct GridLines: Shape {
    let size: Int

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let step = rect.width / CGFloat(size)
        for i in 1..<size {
            let v = CGFloat(i) * step
            path.move(to: CGPoint(x: v, y: 0)); path.addLine(to: CGPoint(x: v, y: rect.height))
            path.move(to: CGPoint(x: 0, y: v)); path.addLine(to: CGPoint(x: rect.width, y: v))
        }
        return path
    }
}

/// Bright band that sweeps across a cleared line.
struct LineFlashView: View {
    let isHarmony: Bool
    @State private var sweep: CGFloat = -1

    var body: some View {
        GeometryReader { geo in
            let horizontal = geo.size.width >= geo.size.height
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(isHarmony ? AnyShapeStyle(Palette.prismGradient)
                                    : AnyShapeStyle(Color.white))
                    .opacity(isHarmony ? 0.75 : 0.45)
                LinearGradient(colors: [.clear, .white.opacity(0.95), .clear],
                               startPoint: horizontal ? .leading : .top,
                               endPoint: horizontal ? .trailing : .bottom)
                    .frame(width: horizontal ? geo.size.width * 0.35 : geo.size.width,
                           height: horizontal ? geo.size.height : geo.size.height * 0.35)
                    .offset(x: horizontal ? sweep * geo.size.width : 0,
                            y: horizontal ? 0 : sweep * geo.size.height)
            }
            .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            .blendMode(.plusLighter)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.35)) { sweep = 1 }
        }
        .allowsHitTesting(false)
    }
}

/// Pulsing border while Flare waits for a target.
struct FlareTargetHint: View {
    @State private var pulse = false

    var body: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(Palette.accent.opacity(pulse ? 0.10 : 0.02))
            .onAppear {
                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) { pulse = true }
            }
            .allowsHitTesting(false)
    }
}
