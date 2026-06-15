import SwiftUI
import GameCore

/// The pre-level card: the level number, its goal(s), three (locked) boost
/// slots, and PLAY. Boosts are placeholders until the booster system lands.
struct LevelStartModal: View {
    let config: LevelConfig
    let levelIndex: Int
    var canPlay: Bool
    var onPlay: () -> Void
    var onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(spacing: 18) {
                Text("LEVEL \(levelIndex)")
                    .font(.system(size: 30, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 28).padding(.vertical, 8)
                    .background(Color(red: 0.90, green: 0.20, blue: 0.40), in: Capsule())

                Text("Your Goal")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                HStack(spacing: 12) {
                    ForEach(Array(goalChips.enumerated()), id: \.offset) { _, chip in
                        VStack(spacing: 4) {
                            Text(chip.symbol).font(.system(size: 34))
                            Text("\(chip.count)")
                                .font(.system(size: 18, weight: .heavy, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .frame(width: 72, height: 84)
                        .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
                    }
                }

                Text("Select boosts:")
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)

                HStack(spacing: 14) {
                    ForEach(0..<3, id: \.self) { _ in
                        ZStack {
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color(red: 0.96, green: 0.82, blue: 0.45))
                                .frame(width: 64, height: 64)
                            Image(systemName: "lock.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(.brown.opacity(0.7))
                        }
                    }
                }

                Button(action: onPlay) {
                    Text(canPlay ? "PLAY" : "NO LIVES")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .background(
                            Color(red: 0.55, green: 0.80, blue: 0.25).opacity(canPlay ? 1 : 0.5),
                            in: Capsule()
                        )
                }
                .disabled(!canPlay)
            }
            .padding(26)
            .frame(maxWidth: 340)
            .background(Color(red: 0.45, green: 0.28, blue: 0.66), in: RoundedRectangle(cornerRadius: 28))
            .overlay(alignment: .topTrailing) {
                Button(action: onClose) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 30))
                        .foregroundStyle(.white, Color(red: 0.90, green: 0.20, blue: 0.40))
                }
                .offset(x: 6, y: -6)
            }
            .padding(.horizontal, 28)
        }
    }

    private struct GoalDisplay { let symbol: String; let count: Int }

    private var goalChips: [GoalDisplay] {
        config.goals.map { goal in
            switch goal {
            case let .collect(type, count):
                return GoalDisplay(symbol: TileAppearance.glyph(for: type), count: count)
            case .clearIce:
                return GoalDisplay(symbol: "🧊", count: config.ice.count)
            }
        }
    }
}
