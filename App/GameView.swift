import SwiftUI
import SpriteKit
import GameCore

/// Hosts one level: the SpriteKit board plus the goal/moves HUD and the
/// win/lose modal. Level selection (the map) comes in a later stage.
struct GameView: View {
    private let config: LevelConfig
    @State private var scene: GameScene
    @State private var hud = LevelHUDState()
    @State private var finish: LevelFinish?

    init() {
        let config = LevelLoader.load("level_001")
        self.config = config
        _scene = State(initialValue: GameView.makeScene(config))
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

                VStack {
                    header
                    Spacer()
                }

                if let finish {
                    ResultModal(finish: finish, onReplay: replay)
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
            badge(symbol: "👟", value: "\(hud.movesRemaining)")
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
            badge(symbol: "🐾", value: "\(hud.score)")
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func badge(symbol: String, value: String) -> some View {
        HStack(spacing: 5) {
            Text(symbol)
            Text(value)
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.white.opacity(0.18), in: Capsule())
    }

    private func wire(_ scene: GameScene) {
        scene.onHUD = { hud = $0 }
        scene.onFinish = { finish = $0 }
    }

    private func replay() {
        let fresh = GameView.makeScene(config)
        fresh.size = scene.size
        fresh.scaleMode = .resizeFill
        wire(fresh)
        finish = nil
        scene = fresh
    }

    private static func makeScene(_ config: LevelConfig) -> GameScene {
        GameScene(config: config)
    }
}

/// Win/lose card with stars, score and a replay button.
private struct ResultModal: View {
    let finish: LevelFinish
    let onReplay: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 18) {
                Text(finish.didWin ? "WELL DONE!" : "TRY AGAIN")
                    .font(.system(size: 28, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)

                if finish.didWin {
                    HStack(spacing: 10) {
                        ForEach(0..<3, id: \.self) { i in
                            Image(systemName: i < finish.stars ? "star.fill" : "star")
                                .font(.system(size: 36))
                                .foregroundStyle(i < finish.stars ? .yellow : .white.opacity(0.35))
                        }
                    }
                }

                VStack(spacing: 4) {
                    Text("Your score").font(.system(size: 15, design: .rounded)).foregroundStyle(.white.opacity(0.8))
                    Text("\(finish.score)")
                        .font(.system(size: 32, weight: .bold, design: .rounded))
                        .foregroundStyle(.yellow)
                }

                Button(action: onReplay) {
                    Text(finish.didWin ? "PLAY AGAIN" : "RETRY")
                        .font(.system(size: 20, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(Color(red: 0.55, green: 0.80, blue: 0.25), in: Capsule())
                }
            }
            .padding(28)
            .frame(maxWidth: 320)
            .background(Color(red: 0.45, green: 0.28, blue: 0.66), in: RoundedRectangle(cornerRadius: 28))
            .padding(.horizontal, 32)
        }
    }
}

#Preview {
    GameView()
}
