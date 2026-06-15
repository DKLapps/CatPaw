import SwiftUI

/// The currency / lives bar shown on the map. Re-renders each second so the
/// lives countdown stays live.
struct TopBarView: View {
    @ObservedObject var store: ProgressStore
    var onShop: () -> Void = {}

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            HStack(spacing: 10) {
                chip(icon: "icon_coin", text: "\(store.progress.wallet.coins)", plus: true)
                livesChip
                chip(icon: "icon_gem", text: "\(store.progress.wallet.gems)", plus: true)
                Spacer()
            }
        }
    }

    private var livesChip: some View {
        let lives = store.currentLives
        let full = lives >= store.maxLives
        return HStack(spacing: 5) {
            Image("icon_heart").resizable().scaledToFit().frame(width: 26, height: 26)
            Text("\(lives)")
                .font(Theme.titan(15)).foregroundStyle(.white)
            Text(full ? "Full" : timeString(store.timeUntilNextLife))
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85)).monospacedDigit()
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.black.opacity(0.18), in: Capsule())
    }

    private func chip(icon: String, text: String, plus: Bool = false) -> some View {
        Button(action: plus ? onShop : {}) {
            HStack(spacing: 5) {
                Image(icon).resizable().scaledToFit().frame(width: 26, height: 26)
                Text(text).font(Theme.titan(15)).foregroundStyle(.white)
                if plus {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.playTop)
                }
            }
            .padding(.horizontal, 10).padding(.vertical, 6)
            .background(.black.opacity(0.18), in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!plus)
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
