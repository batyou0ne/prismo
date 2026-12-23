import SwiftUI
import PrismoEngine

/// Three tray slots plus the Keep slot.
struct TrayView: View {
    let model: GameViewModel

    var body: some View {
        HStack(spacing: 10) {
            ForEach(0..<3, id: \.self) { index in
                PieceSlot(model: model, source: .tray(index))
                    .onGeometryChange(for: CGRect.self) { proxy in
                        proxy.frame(in: .named(GameSpace.name))
                    } action: { frame in
                        model.trayFrames[index] = frame
                    }
            }
            KeepSlot(model: model)
                .onGeometryChange(for: CGRect.self) { proxy in
                    proxy.frame(in: .named(GameSpace.name))
                } action: { frame in
                    model.keepFrame = frame
                }
        }
        .frame(height: 112)
    }
}

/// One draggable slot. Tap rotates it while Turn is selecting.
struct PieceSlot: View {
    let model: GameViewModel
    let source: PieceSource

    var body: some View {
        GeometryReader { geo in
            let piece = model.state.piece(at: source)
            let isDragged = model.drag?.source == source
            let selecting = model.interaction == .turnSelecting && piece != nil
            ZStack {
                if selecting {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Palette.accent.opacity(0.8), style: StrokeStyle(lineWidth: 1.5, dash: [5, 4]))
                }
                if let piece {
                    PieceView(piece: piece, cell: trayCell(for: piece, in: geo.size))
                        .opacity(isDragged ? 0 : 1)
                        .rotationEffect(.degrees(selecting ? 3 : 0))
                        .animation(selecting ? .easeInOut(duration: 0.18).repeatForever(autoreverses: true) : .default,
                                   value: selecting)
                        .transition(.scale(scale: 0.3).combined(with: .opacity))
                }
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .contentShape(Rectangle())
            .gesture(dragGesture, including: model.interaction == .idle ? .all : .subviews)
            .onTapGesture { model.trayTapped(source) }
            .opacity(piece != nil && !model.state.isGameOver && fits(piece!) ? 1 : 0.45)
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: model.state.piece(at: source)?.id)
    }

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(GameSpace.name))
            .onChanged { value in model.dragChanged(source: source, finger: value.location) }
            .onEnded { _ in model.dragEnded(source: source) }
    }

    /// Board-scale × 0.6, shrunk further if a long piece would not fit the slot.
    private func trayCell(for piece: Piece, in size: CGSize) -> CGFloat {
        let preferred = model.cellSize * Metrics.trayScale
        let fitW = size.width * 0.9 / CGFloat(piece.shape.width)
        let fitH = size.height * 0.9 / CGFloat(piece.shape.height)
        let cell = min(preferred > 0 ? preferred : 24, fitW, fitH)
        return max(8, cell)
    }

    private func fits(_ piece: Piece) -> Bool {
        model.state.board.fitsAnywhere(piece.shape)
    }
}

/// The Keep slot holds one piece for later.
struct KeepSlot: View {
    let model: GameViewModel

    var body: some View {
        let highlighted = model.drag?.overKeep == true
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(.white.opacity(highlighted ? 0.14 : 0.05))
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(highlighted ? Palette.accent : .white.opacity(0.22),
                        style: StrokeStyle(lineWidth: highlighted ? 2 : 1, dash: [6, 4]))
            if model.state.keep == nil {
                let sealed = model.state.tower?.keepLocked == true
                VStack(spacing: 4) {
                    Image(systemName: sealed ? "lock.fill" : "tray.and.arrow.down")
                        .font(.system(size: 18, weight: .semibold))
                    Text(sealed ? "SEALED" : "KEEP").font(Typography.caption)
                }
                .foregroundStyle(Palette.textSecondary.opacity(sealed ? 0.5 : 1))
            } else {
                PieceSlot(model: model, source: .keep)
                    .padding(6)
            }
        }
        .scaleEffect(highlighted ? 1.05 : 1)
        .animation(.spring(response: 0.25, dampingFraction: 0.7), value: highlighted)
    }
}
