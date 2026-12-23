import SwiftUI

struct PauseView: View {
    let model: GameViewModel
    @Environment(AppModel.self) private var app

    var body: some View {
        OverlayCard {
            Text("Paused")
                .font(Typography.title)
                .foregroundStyle(Palette.textPrimary)
            Button("Resume") { withAnimation { model.togglePause() } }
                .buttonStyle(PrimaryButtonStyle())
            Button(model.isTower ? "Give up climb" : "Restart") { withAnimation { model.restart() } }
                .buttonStyle(GlassButtonStyle())
            Button("Settings") { app.showSettings = true }
                .buttonStyle(GlassButtonStyle())
            Button("Home") { app.goHome() }
                .buttonStyle(GlassButtonStyle())
        }
    }
}
