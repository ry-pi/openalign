import SwiftUI

@main
struct OpenAlignApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(model.preferredScheme)
                .tint(Palette.green)
                .environment(\.openAlignAppearance, model.appearance)
                .environment(\.openAlignModern, model.isModern)
        }
    }
}
