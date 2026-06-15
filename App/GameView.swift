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
    var onClose: () -> Void

    @State private var scene: GameScene
    // Plain @State (not @StateObject): this view stores the model but does NOT
    // subscribe to it, so HUD changes don't re-render the SpriteView.
    @State private var ui = GameUIModel()

    init(config: LevelConfig, levelIndex: Int, store: ProgressStore,
         boosts: [BoosterKind] = [], nextLevelAvailable: Bool,
         onResult: @escaping (LevelFinish) -> Void,
         onNextLevel: @escaping () -> Void,
         onClose: @escaping () -> Void) {
        self.config = config
        self.levelIndex = levelIndex
        self.store = store
        self.nextLevelAvailable = nextLevelAvailable
        self.onResult = onResult
        self.onNextLevel = onNextLevel
        self.onClose = onClose
        _scene = State(initialValue: GameScene(config: config, boosts: boosts))
    }

    var body: some View {
        GeometryReader { geo in
            ZStack {
                LinearGradient(
                    colors: [Color(red: 0.42, green: 0.24, blue: 0.62),
                             Color(red: 0.30, green: 0.16, blue: 0.48)],
                    startPoint: .top, endPoint: .bottom
                )
                .ignoresSafeArea()

                SpriteView(scene: scene, options: [.allowsTransparency])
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
                    onHome: onClose
                )
            }
            .onAppear {
                scene.size = geo.size
                scene.scaleMode = .resizeFill
                wire(scene)
            }
        }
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
    }
}

/// The top goal/moves HUD — re-renders on HUD changes only.
private struct GameHeader: View {
    @ObservedObject var ui: GameUIModel
    var onClose: () -> Void

    var body: some View {
        VStack {
            HStack(alignment: .top) {
                Button(action: onClose) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.white.opacity(0.18), in: Circle())
                }
                Spacer()
                HStack(spacing: 8) {
                    ForEach(ui.hud.goals) { goal in
                        HStack(spacing: 4) {
                            Text(goal.symbol)
                            Text(goal.isDone ? "✓" : "\(goal.current)/\(goal.target)")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(goal.isDone ? .green : .white)
                        }
                        .padding(.horizontal, 8).padding(.vertical, 6)
                        .background(.white.opacity(0.15), in: Capsule())
                    }
                }
                Spacer()
                HStack(spacing: 5) {
                    Text(ui.hud.isTimed ? "⏱" : "👟")
                    Text(ui.hud.isTimed ? timeString(ui.hud.timeRemaining) : "\(ui.hud.movesRemaining)")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .monospacedDigit().foregroundStyle(.white)
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(.white.opacity(0.18), in: Capsule())
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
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
            HStack(spacing: 18) {
                button(symbol: "🔨", count: store.boosterCount(.hammer), action: onHammer)
                button(symbol: "🔀", count: store.boosterCount(.shuffle), action: onShuffle)
            }
            .padding(.bottom, 28)
        }
    }

    private func button(symbol: String, count: Int, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color(red: 0.96, green: 0.82, blue: 0.45).opacity(count > 0 ? 1 : 0.4))
                    .frame(width: 64, height: 64)
                    .overlay(Text(symbol).font(.system(size: 30)))
                Text("\(count)")
                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(5)
                    .background(Color(red: 0.90, green: 0.20, blue: 0.40), in: Circle())
                    .offset(x: 8, y: -8)
            }
        }
        .disabled(count == 0)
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
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(finish.didWin ? "WELL DONE!" : "TRY AGAIN")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)

                if finish.didWin {
                    HStack(spacing: 10) {
                        ForEach(0..<3, id: \.self) { i in
                            Image(systemName: i < finish.stars ? "star.fill" : "star")
                                .font(.system(size: 34))
                                .foregroundStyle(i < finish.stars ? .yellow : .white.opacity(0.35))
                        }
                    }
                }

                VStack(spacing: 4) {
                    Text("Your score").font(.system(size: 15, design: .rounded)).foregroundStyle(.white.opacity(0.8))
                    Text("\(finish.score)")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(.yellow)
                }

                if finish.didWin {
                    primaryButton(nextLevelAvailable ? "NEXT LEVEL" : "BACK TO MAP",
                                  action: nextLevelAvailable ? onNext : onHome)
                    HStack(spacing: 18) {
                        secondaryButton("Play Again", action: onReplay)
                        secondaryButton("Home", action: onHome)
                    }
                } else {
                    primaryButton("RETRY", action: onReplay)
                    secondaryButton("Home", action: onHome)
                }
            }
            .padding(26)
            .frame(maxWidth: 320)
            .background(Color(red: 0.45, green: 0.28, blue: 0.66), in: RoundedRectangle(cornerRadius: 28))
            .padding(.horizontal, 32)
        }
    }

    private func primaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 19, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity).padding(.vertical, 13)
                .background(Color(red: 0.55, green: 0.80, blue: 0.25), in: Capsule())
        }
    }

    private func secondaryButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.9))
                .padding(.horizontal, 18).padding(.vertical, 9)
                .overlay(Capsule().stroke(.white.opacity(0.4), lineWidth: 1.5))
        }
    }
}
