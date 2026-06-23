import SwiftUI
import SpriteKit
import GameCore

/// Live HUD + result state, kept in its own object so that frequent HUD updates
/// re-render only the header/overlay — never the `SpriteView`. Re-presenting the
/// scene would reset the board and look like the whole grid refreshing.
final class GameUIModel: ObservableObject {
    @Published var hud = LevelHUDState()
    @Published var finish: LevelFinish?
}

/// Plays one level: the SpriteKit board plus the goal/moves HUD and the
/// win/lose modal. Result and exit are reported to the router.
struct GameView: View {
    let config: LevelConfig
    let levelIndex: Int
    // Plain reference (not @ObservedObject) so store changes don't re-render the
    // SpriteView; only the booster bar subview observes it.
    let store: ProgressStore
    var nextLevelAvailable: Bool
    var onResult: (LevelFinish) -> Void
    var onNextLevel: () -> Void
    /// The explicit Home button — returns to the room hub.
    var onHome: () -> Void
    /// Quitting via the top-left close button.
    var onClose: () -> Void

    @State private var scene: GameScene
    // Bumped on replay to force SpriteView to recreate and present the fresh
    // scene — SwiftUI's SpriteView does not re-present a new scene on a plain
    // parameter change, so a replay would otherwise keep the finished board.
    @State private var sceneID = 0
    // Plain @State (not @StateObject): this view stores the model but does NOT
    // subscribe to it, so HUD changes don't re-render the SpriteView.
    @State private var ui = GameUIModel()

    init(config: LevelConfig, levelIndex: Int, store: ProgressStore,
         boosts: [BoosterKind] = [], nextLevelAvailable: Bool,
         onResult: @escaping (LevelFinish) -> Void,
         onNextLevel: @escaping () -> Void,
         onHome: @escaping () -> Void,
         onClose: @escaping () -> Void) {
        self.config = config
        self.levelIndex = levelIndex
        self.store = store
        self.nextLevelAvailable = nextLevelAvailable
        self.onResult = onResult
        self.onNextLevel = onNextLevel
        self.onHome = onHome
        self.onClose = onClose
        _scene = State(initialValue: GameScene(config: config, boosts: boosts))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Frosted backdrop: blur + a soft scrim so the level art reads as
                // mood/colour behind the board instead of competing with the tiles.
                // The black base keeps the blurred edges dark (a subtle vignette)
                // rather than showing through as a faded border.
                ZStack {
                    Color.black
                    Image(backgroundName)
                        .resizable()
                        .scaledToFill()
                        .blur(radius: 16)
                    Color.black.opacity(0.25)
                }
                .ignoresSafeArea()

                SpriteView(scene: scene, options: [.allowsTransparency])
                    .id(sceneID)
                    .ignoresSafeArea()

                GameHeader(ui: ui, onClose: onClose)

                BoosterBar(
                    store: store,
                    onHammer: { if store.boosterCount(.hammer) > 0 { scene.armHammer() } },
                    onShuffle: { if store.boosterCount(.shuffle) > 0 { scene.requestShuffle() } }
                )

                ResultOverlay(
                    ui: ui,
                    nextLevelAvailable: nextLevelAvailable,
                    onNext: onNextLevel,
                    onReplay: replay,
                    onHome: onHome
                )
            }
            .onAppear {
                scene.size = geo.size
                scene.scaleMode = .resizeFill
                wire(scene)
            }
        }
    }

    /// One of the three level backgrounds, cycled by level so each level keeps a
    /// consistent scene (1→bg1, 2→bg2, 3→bg3, 4→bg1, …).
    private var backgroundName: String {
        "level_bg\((max(1, levelIndex) - 1) % 3 + 1)"
    }

    private func wire(_ scene: GameScene) {
        scene.onHUD = { [ui] state in ui.hud = state }
        scene.onFinish = { [ui] result in
            ui.finish = result
            onResult(result)
        }
        scene.onBoosterUsed = { [store] kind in store.useBooster(kind) }
    }

    private func replay() {
        let fresh = GameScene(config: config)
        fresh.size = scene.size
        fresh.scaleMode = .resizeFill
        wire(fresh)
        ui.finish = nil
        scene = fresh
        sceneID += 1
    }
}

/// The top goal/moves HUD — re-renders on HUD changes only.
private struct GameHeader: View {
    @ObservedObject var ui: GameUIModel
    var onClose: () -> Void

    var body: some View {
        VStack {
            HStack(alignment: .top) {
                CloseButton(action: onClose)
                Spacer()
                HStack(spacing: Theme.Spacing.sm) {
                    ForEach(ui.hud.goals) { goal in
                        HStack(spacing: Theme.Spacing.xs) {
                            SymbolIcon(symbol: goal.symbol, size: 22)
                            Text(goal.isDone ? "✓" : "\(goal.current)/\(goal.target)")
                                .font(Theme.TextStyle.captionSmall)
                                .foregroundStyle(goal.isDone ? Theme.success : Theme.textPrimary)
                        }
                        .pillChip(.strong)
                    }
                }
                Spacer()
                HStack(spacing: Theme.Spacing.xs) {
                    Text(ui.hud.isTimed ? "⏱" : "👟")
                    Text(ui.hud.isTimed ? timeString(ui.hud.timeRemaining) : "\(ui.hud.movesRemaining)")
                        .font(Theme.TextStyle.callout)
                        .monospacedDigit().foregroundStyle(Theme.textPrimary)
                }
                .pillChip(.strong)
            }
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.sm)
            Spacer()
        }
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

/// The in-game booster bar at the bottom — re-renders on inventory changes only.
private struct BoosterBar: View {
    @ObservedObject var store: ProgressStore
    var onHammer: () -> Void
    var onShuffle: () -> Void

    var body: some View {
        VStack {
            Spacer()
            HStack(spacing: Theme.Spacing.lg) {
                BoosterSlot(symbol: "🔨", count: store.boosterCount(.hammer)) {
                    HapticManager.shared.play(.button); onHammer()
                }
                BoosterSlot(symbol: "🔀", count: store.boosterCount(.shuffle)) {
                    HapticManager.shared.play(.button); onShuffle()
                }
            }
            .padding(.bottom, Theme.Spacing.xxl)
        }
    }
}

/// The win/lose modal layer — re-renders on result changes only.
private struct ResultOverlay: View {
    @ObservedObject var ui: GameUIModel
    var nextLevelAvailable: Bool
    var onNext: () -> Void
    var onReplay: () -> Void
    var onHome: () -> Void

    var body: some View {
        ZStack {
            if let finish = ui.finish {
                ResultModal(finish: finish, nextLevelAvailable: nextLevelAvailable,
                            onNext: onNext, onReplay: onReplay, onHome: onHome)
                    .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.snappy, value: ui.finish?.id)
    }
}

/// Win/lose card. On a win the primary action is Next Level (or Back to Map on
/// the last level) and Play Again is secondary; on a loss the primary is Retry.
private struct ResultModal: View {
    let finish: LevelFinish
    let nextLevelAvailable: Bool
    let onNext: () -> Void
    let onReplay: () -> Void
    let onHome: () -> Void

    var body: some View {
        ModalCard(maxWidth: 320, dismissOnBackdropTap: false) {
            Text(finish.didWin ? "WELL DONE!" : "TRY AGAIN")
                .font(Theme.TextStyle.title)
                .foregroundStyle(Theme.textPrimary)

            if finish.didWin {
                StarRow(filled: finish.stars)
            }

            VStack(spacing: Theme.Spacing.xs) {
                Text("Your score").font(Theme.TextStyle.captionSmall).foregroundStyle(Theme.textSecondary)
                Text("\(finish.score)")
                    .font(Theme.TextStyle.largeTitle)
                    .foregroundStyle(Theme.highlight)
            }

            if finish.didWin {
                // Both land on the level map (path); for the last level there is
                // simply no successor to pick yet.
                Button(nextLevelAvailable ? "NEXT LEVEL" : "BACK TO MAP",
                       action: onNext)
                    .buttonStyle(.primary)
                HStack(spacing: Theme.Spacing.lg) {
                    Button("Play Again", action: onReplay).buttonStyle(.secondary)
                    Button("Home", action: onHome).buttonStyle(.secondary)
                }
            } else {
                Button("RETRY", action: onReplay).buttonStyle(.primary)
                Button("Home", action: onHome).buttonStyle(.secondary)
            }
        }
    }
}

#Preview("Result — win") {
    ResultModal(
        finish: LevelFinish(didWin: true, stars: 2, score: 3450),
        nextLevelAvailable: true,
        onNext: {}, onReplay: {}, onHome: {}
    )
}

#Preview("Result — lose") {
    ResultModal(
        finish: LevelFinish(didWin: false, stars: 0, score: 1200),
        nextLevelAvailable: true,
        onNext: {}, onReplay: {}, onHome: {}
    )
}
