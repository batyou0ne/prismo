import SwiftUI

@main
struct PrismoApp: App {
    @State private var app = AppModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(app)
                .preferredColorScheme(.dark)
                .statusBarHidden(false)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { app.saveCurrent() }
        }
    }
}
