import SwiftUI
import UIKit

@main
struct CatPawApp: App {
    init() {
        FontRegistrar.registerAll()
        AudioManager.shared.startMusic()
        // The level map is the only scroll view; kill the rubber-band overscroll
        // so you never see the flat background past the map edges.
        UIScrollView.appearance().bounces = false
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
