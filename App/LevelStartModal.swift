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
        ModalCard(maxWidth: 340, showsClose: true, onClose: onClose) {
            Text("LEVEL \(levelIndex)")
                .font(Theme.TextStyle.largeTitle)
                .foregroundStyle(Theme.textPrimary)
                .padding(.horizontal, Theme.Spacing.xxl).padding(.vertical, Theme.Spacing.sm)
                .background(Theme.ribbonPink, in: Capsule())

            Text("Your Goal")
                .font(Theme.TextStyle.subheading)
                .foregroundStyle(Theme.textPrimary)

            HStack(spacing: Theme.Spacing.md) {
                ForEach(Array(goalChips.enumerated()), id: \.offset) { _, chip in
                    VStack(spacing: Theme.Spacing.xs) {
                        SymbolIcon(symbol: chip.symbol, size: 40)
                        Text("\(chip.count)")
                            .font(Theme.TextStyle.body)
                            .foregroundStyle(Theme.textPrimary)
                    }
                    .frame(width: 72, height: 84)
                    .surfaceCard(fill: Theme.surfaceStrong)
                }
            }

            Text("Select boosts:")
                .font(Theme.TextStyle.body)
                .foregroundStyle(Theme.textPrimary)

            HStack(spacing: Theme.Spacing.lg) {
                ForEach(preLevelBoosts, id: \.self) { boost in
                    boostSlot(boost)
                }
            }

            Button(canPlay ? "PLAY" : "NO LIVES") {
                HapticManager.shared.play(.button)
                onPlay(Array(selected))
            }
            .buttonStyle(.primary(.medium, isEnabled: canPlay))
            .disabled(!canPlay)
        }
    }

    private func boostSlot(_ boost: BoosterKind) -> some View {
        let owned = store.boosterCount(boost)
        let isSelected = selected.contains(boost)
        return BoosterSlot(
            symbol: symbol(boost),
            count: owned,
            isSelected: isSelected,
            showsLockWhenEmpty: true
        ) {
            HapticManager.shared.play(.button)
            if isSelected { selected.remove(boost) } else { selected.insert(boost) }
        }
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
                return GoalDisplay(symbol: TileAppearance.assetName(for: type), count: count)
            case .clearIce:
                return GoalDisplay(symbol: "🧊", count: config.ice.count)
            }
        }
    }
}

#Preview {
    ZStack {
        Theme.mapGreen.ignoresSafeArea()
        LevelStartModal(
            config: LevelConfig(
                rows: 6, cols: 6,
                allowedTypes: [.orangePaw, .brownPaw, .grayPaw],
                limit: .moves(20),
                goals: [.collect(.orangePaw, count: 15), .clearIce],
                ice: [Position(row: 5, col: 1)],
                starThresholds: [800, 2000, 4000]
            ),
            levelIndex: 3,
            canPlay: true,
            store: ProgressStore(),
            onPlay: { _ in },
            onClose: {}
        )
    }
}
