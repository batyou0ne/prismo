import SwiftUI
import PrismoEngine

struct GameScreen: View {
    let model: GameViewModel

    var body: some View {
        ZStack {
            VStack(spacing: 12) {
                ScoreHeader(model: model)
                PrismMeterView(model: model)
                BoardView(model: model)
                hint
                Spacer(minLength: 4)
                TrayView(model: model)
            }
            .padding(.horizontal, Metrics.sideMargin)
            .padding(.top, 4)
            .padding(.bottom, 8)

            // Effects share the "game" coordinate space with the board.
            ShardBurstView(bursts: model.bursts)
            ForEach(model.popups) { popup in
                ScorePopupView(popup: popup)
            }

            floatingPiece

            overlays
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .coordinateSpace(.named(GameSpace.name))
    }

    // MARK: Pieces

    @ViewBuilder private var floatingPiece: some View {
        if let drag = model.drag, model.cellSize > 0 {
            PieceView(piece: drag.piece, cell: model.cellSize)
                .scaleEffect(drag.overKeep ? 0.55 : drag.scale)
                .shadow(color: Palette.color(for: drag.piece.color).opacity(0.55), radius: 14, y: 8)
                .position(drag.center)
                .allowsHitTesting(false)
                .animation(.spring(response: 0.2, dampingFraction: 0.8), value: drag.overKeep)
        }
    }

    @ViewBuilder private var hint: some View {
        Group {
            switch model.interaction {
            case .turnSelecting: Text("Tap a piece to rotate it")
            case .flareTargeting: Text("Tap the board to clear a 3×3 area")
            case .idle: Text(" ")
            }
        }
        .font(Typography.label)
        .foregroundStyle(Palette.accent)
        .frame(height: 18)
    }

    // MARK: Overlays

    @ViewBuilder private var overlays: some View {
        if model.state.isChoosingPower && !model.showGameOver {
            PowerPickerView(model: model)
                .transition(.opacity.combined(with: .scale(scale: 0.95)))
        }
        if model.isPaused {
            PauseView(model: model)
                .transition(.opacity)
        }
        if model.showGameOver {
            GameOverView(model: model)
                .transition(.opacity.combined(with: .move(edge: .bottom)))
        }
    }
}
