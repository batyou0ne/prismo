import SwiftUI

struct RootView: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        @Bindable var app = app
        ZStack {
            AuroraBackground(animated: !app.settings.reduceMotion)
                .ignoresSafeArea()

            switch app.screen {
            case .home:
                HomeScreen()
                    .transition(.opacity)
            case .game:
                if let game = app.game {
                    GameScreen(model: game)
                        .transition(.opacity)
                }
            case .tower:
                if let tower = app.tower {
                    TowerScreen(session: tower)
                        .transition(.opacity)
                }
            }
        }
        .sheet(isPresented: $app.showSettings, onDismiss: app.settingsChanged) {
            SettingsView()
                .presentationDetents([.medium])
                .presentationBackground(.ultraThinMaterial)
        }
    }
}
