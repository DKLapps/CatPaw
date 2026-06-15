import SwiftUI
import GameCore

/// Top-level navigation: splash → level map (with the start modal) → a level.
struct RootView: View {
    @StateObject private var store = ProgressStore()
    @State private var screen: Screen = .splash
    @State private var pendingLevel: Int?

    private enum Screen: Equatable {
        case splash
        case map
        case playing(levelIndex: Int)
    }

    var body: some View {
        switch screen {
        case .splash:
            SplashView(
                onPlay: { screen = .map },
                onRestore: { store.restore(); screen = .map }
            )

        case .map:
            ZStack {
                LevelMapView(store: store) { level in
                    pendingLevel = level
                }
                if let level = pendingLevel {
                    LevelStartModal(
                        config: LevelLoader.load(levelName(playable(level))),
                        levelIndex: level,
                        canPlay: store.canPlay,
                        onPlay: {
                            pendingLevel = nil
                            screen = .playing(levelIndex: playable(level))
                        },
                        onClose: { pendingLevel = nil }
                    )
                    .transition(.opacity)
                }
            }
            .animation(.snappy, value: pendingLevel)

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
                onClose: { screen = .map }
            )
            .id(levelIndex)
        }
    }

    /// Only level 1 ships today; clamp until more levels are authored.
    private func playable(_ index: Int) -> Int { min(index, 1) }

    private func levelName(_ index: Int) -> String {
        String(format: "level_%03d", index)
    }
}
