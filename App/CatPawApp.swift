import SwiftUI

@main
struct CatPawApp: App {
    init() {
        FontRegistrar.registerAll()
    }

    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}
