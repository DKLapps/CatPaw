import SwiftUI

/// The currency / lives bar shown on the map. Re-renders each second so the
/// lives countdown stays live.
struct TopBarView: View {
    @ObservedObject var store: ProgressStore
    var onShop: () -> Void = {}

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            HStack(spacing: 10) {
                chip(symbol: "🐾", text: "\(store.progress.wallet.coins)", plus: true)
                livesChip
                chip(symbol: "💎", text: "\(store.progress.wallet.gems)", plus: true)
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

    private func chip(symbol: String, text: String, plus: Bool = false) -> some View {
        Button(action: plus ? onShop : {}) {
            HStack(spacing: 5) {
                Text(symbol)
                Text(text).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(.white)
                if plus {
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Color(red: 0.55, green: 0.80, blue: 0.25))
                }
            }
            .padding(.horizontal, 12).padding(.vertical, 8)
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
