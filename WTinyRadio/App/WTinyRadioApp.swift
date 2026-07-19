import SwiftUI

@main
struct WTinyRadioApp: App {
    @StateObject private var model = AppModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(model)
                .preferredColorScheme(.dark)
                .task { model.start() }
        }
    }
}

