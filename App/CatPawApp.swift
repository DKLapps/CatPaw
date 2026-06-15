import SwiftUI

@main
struct CatPawApp: App {
    init() {
        FontRegistrar.registerAll()
        AudioManager.shared.startMusic()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
