import SwiftUI
import GameCore

/// Top-level navigation between the splash, home and a level.
struct RootView: View {
    @StateObject private var store = ProgressStore()
    @State private var screen: Screen = .splash

    private enum Screen: Equatable {
        case splash
        case home
        case playing(levelIndex: Int)
    }

    var body: some View {
        switch screen {
        case .splash:
            SplashView(
                onPlay: { screen = .home },
                onRestore: { store.restore(); screen = .home }
            )
        case .home:
            HomeView(store: store) {
                guard store.canPlay else { return }
                screen = .playing(levelIndex: playableLevel)
            }
        case let .playing(levelIndex):
            GameView(
                config: LevelLoader.load(levelName(levelIndex)),
                levelIndex: levelIndex,
                onResult: { result in
                    if result.didWin {
                        store.recordWin(level: levelIndex, stars: result.stars)
                    } else {
                        store.recordLoss()
                    }
                },
                onClose: { screen = .home }
            )
            .id(levelIndex)
        }
    }

    /// Only level 1 ships today; clamp until more levels are authored.
    private var playableLevel: Int { min(store.progress.highestUnlocked, 1) }

    private func levelName(_ index: Int) -> String {
        String(format: "level_%03d", index)
    }
}
