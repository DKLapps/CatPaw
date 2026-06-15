import SwiftUI
import SpriteKit
import GameCore

/// Plays one level: the SpriteKit board plus the goal/moves HUD and the
/// win/lose modal. Result and exit are reported to the router.
struct GameView: View {
    let config: LevelConfig
    let levelIndex: Int
    var onResult: (LevelFinish) -> Void
    var onClose: () -> Void

    @State private var scene: GameScene
    @State private var hud = LevelHUDState()
    @State private var finish: LevelFinish?

    init(config: LevelConfig, levelIndex: Int,
         onResult: @escaping (LevelFinish) -> Void, onClose: @escaping () -> Void) {
        self.config = config
        self.levelIndex = levelIndex
        self.onResult = onResult
        self.onClose = onClose
        _scene = State(initialValue: GameScene(config: config))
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

                VStack { header; Spacer() }

                if let finish {
                    ResultModal(finish: finish, onReplay: replay, onHome: onClose)
                        .transition(.scale.combined(with: .opacity))
                }
            }
            .onAppear {
                scene.size = geo.size
                scene.scaleMode = .resizeFill
                wire(scene)
            }
        }
        .animation(.snappy, value: finish?.id)
    }

    private var header: some View {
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
                ForEach(hud.goals) { goal in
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
            badge(symbol: "👟", value: "\(hud.movesRemaining)")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func badge(symbol: String, value: String) -> some View {
        HStack(spacing: 5) {
            Text(symbol)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .monospacedDigit().foregroundStyle(.white)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.white.opacity(0.18), in: Capsule())
    }

    private func wire(_ scene: GameScene) {
        scene.onHUD = { hud = $0 }
        scene.onFinish = { result in
            finish = result
            onResult(result)
        }
    }

    private func replay() {
        let fresh = GameScene(config: config)
        fresh.size = scene.size
        fresh.scaleMode = .resizeFill
        wire(fresh)
        finish = nil
        scene = fresh
    }
}

/// Win/lose card with stars, score, replay and home.
private struct ResultModal: View {
    let finish: LevelFinish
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

                Button(action: onReplay) {
                    Text(finish.didWin ? "PLAY AGAIN" : "RETRY")
                        .font(.system(size: 19, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 13)
                        .background(Color(red: 0.55, green: 0.80, blue: 0.25), in: Capsule())
                }
                Button("Home", action: onHome)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.85))
            }
            .padding(26)
            .frame(maxWidth: 320)
            .background(Color(red: 0.45, green: 0.28, blue: 0.66), in: RoundedRectangle(cornerRadius: 28))
            .padding(.horizontal, 32)
        }
    }
}
