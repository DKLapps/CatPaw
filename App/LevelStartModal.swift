import SwiftUI
import GameCore

/// The pre-level card: the level number, its goal(s), selectable pre-level
/// boosts, and PLAY. Selected boosts are returned to the caller, which consumes
/// them and applies them to the level.
struct LevelStartModal: View {
    let config: LevelConfig
    let levelIndex: Int
    var canPlay: Bool
    @ObservedObject var store: ProgressStore
    var onPlay: ([BoosterKind]) -> Void
    var onClose: () -> Void

    @State private var selected: Set<BoosterKind> = []

    private let preLevelBoosts: [BoosterKind] = [.extraMoves, .bombStart]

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
                    ForEach(preLevelBoosts, id: \.self) { boost in
                        boostSlot(boost)
                    }
                }

                Button {
                    onPlay(Array(selected))
                } label: {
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

    private func boostSlot(_ boost: BoosterKind) -> some View {
        let owned = store.boosterCount(boost)
        let isSelected = selected.contains(boost)
        return Button {
            guard owned > 0 else { return }
            if isSelected { selected.remove(boost) } else { selected.insert(boost) }
        } label: {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(red: 0.96, green: 0.82, blue: 0.45).opacity(owned > 0 ? 1 : 0.4))
                    .frame(width: 64, height: 64)
                    .overlay(Text(symbol(boost)).font(.system(size: 28)))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(Color(red: 0.40, green: 0.85, blue: 0.30), lineWidth: isSelected ? 4 : 0)
                    )
                if owned > 0 {
                    Text("\(owned)")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(4)
                        .background(Color(red: 0.90, green: 0.20, blue: 0.40), in: Circle())
                        .offset(x: 6, y: -6)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 14))
                        .foregroundStyle(.brown.opacity(0.7))
                        .offset(x: 4, y: -4)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(owned == 0)
    }

    private func symbol(_ boost: BoosterKind) -> String {
        switch boost {
        case .extraMoves: return config.isTimed ? "⏱" : "👟"
        case .bombStart: return "💣"
        default: return "❔"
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
