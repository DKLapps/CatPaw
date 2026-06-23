import SwiftUI
import GameCore

/// Top-level navigation: splash → level map (with the start modal) → a level.
struct RootView: View {
    @StateObject private var store = ProgressStore()
    @State private var screen: Screen = .splash
    @State private var pendingLevel: Int?
    @State private var pendingBoosts: [BoosterKind] = []
    /// Which hub tab the home screen shows. Lifted here so leaving a level can
    /// land the player on the level map (the `.paw` path tab) rather than the
    /// default room.
    @State private var hubTab: HubTab = .home

    private enum Screen: Equatable {
        case splash
        case map
        case shop
        case playing(levelIndex: Int)
    }

    var body: some View {
        switch screen {
        case .splash:
            SplashView(
                onPlay: { AudioManager.shared.play(.button); HapticManager.shared.play(.button); screen = .map },
                onRestore: { AudioManager.shared.play(.button); HapticManager.shared.play(.button); store.restore(); screen = .map }
            )

        case .shop:
            ShopView(store: store, onClose: { screen = .map })

        case .map:
            ZStack {
                MainTabView(
                    store: store,
                    availableLevels: Self.availableLevels,
                    onShop: { AudioManager.shared.play(.button); HapticManager.shared.play(.button); screen = .shop },
                    onSelectLevel: { level in AudioManager.shared.play(.button); HapticManager.shared.play(.button); pendingLevel = level },
                    tab: $hubTab
                )
                if let level = pendingLevel {
                    LevelStartModal(
                        config: LevelLoader.load(levelName(level)),
                        levelIndex: level,
                        canPlay: store.canPlay,
                        store: store,
                        onPlay: { boosts in
                            AudioManager.shared.play(.button)
                            for boost in boosts { store.useBooster(boost) }
                            pendingBoosts = boosts
                            pendingLevel = nil
                            screen = .playing(levelIndex: level)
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
                store: store,
                boosts: pendingBoosts,
                nextLevelAvailable: levelIndex + 1 <= Self.availableLevels,
                onResult: { result in
                    if result.didWin {
                        store.recordWin(level: levelIndex, stars: result.stars)
                    } else {
                        store.recordLoss()
                    }
                },
                onNextLevel: {
                    // Return to the level-select map (the path tab); the just-won
                    // level's successor is now unlocked there for the player to pick.
                    pendingBoosts = []
                    hubTab = .paw
                    screen = .map
                },
                onHome: {
                    // The explicit Home button goes to the room hub.
                    pendingBoosts = []
                    hubTab = .home
                    screen = .map
                },
                onClose: {
                    // Quitting a level returns to the map it was launched from.
                    hubTab = .paw
                    screen = .map
                }
            )
            .id(levelIndex)
        }
    }

    /// Number of authored levels (level_001…level_010).
    static let availableLevels = 10

    private func levelName(_ index: Int) -> String {
        String(format: "level_%03d", index)
    }
}

#Preview {
    RootView()
}
