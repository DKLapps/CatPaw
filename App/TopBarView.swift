import SwiftUI

/// The currency / lives bar shown on the map. Re-renders each second so the
/// lives countdown stays live.
struct TopBarView: View {
    @ObservedObject var store: ProgressStore

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            HStack(spacing: 10) {
                chip(symbol: "🐾", text: "\(store.progress.wallet.coins)")
                livesChip
                chip(symbol: "💎", text: "\(store.progress.wallet.gems)")
                Spacer()
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(.black.opacity(0.18), in: Circle())
            }
        }
    }

    private var livesChip: some View {
        let lives = store.currentLives
        let full = lives >= store.maxLives
        return HStack(spacing: 5) {
            Text("❤️")
            Text("\(lives)")
                .font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(.white)
            Text(full ? "Full" : timeString(store.timeUntilNextLife))
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85)).monospacedDigit()
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.black.opacity(0.18), in: Capsule())
    }

    private func chip(symbol: String, text: String) -> some View {
        HStack(spacing: 5) {
            Text(symbol)
            Text(text).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(.white)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.black.opacity(0.18), in: Capsule())
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
