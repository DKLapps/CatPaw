import SwiftUI

/// The currency / lives bar shown on the map. Re-renders each second so the
/// lives countdown stays live.
struct TopBarView: View {
    @ObservedObject var store: ProgressStore
    var onShop: () -> Void = {}
    var onSettings: () -> Void = {}

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            HStack(spacing: 10) {
                chip(icon: "icon_coin", text: "\(store.progress.wallet.coins)", plus: true)
                livesChip
                chip(icon: "icon_gem", text: "\(store.progress.wallet.gems)", plus: true)
                Spacer()
                settingsButton
            }
        }
    }

    private var settingsButton: some View {
        Button(action: onSettings) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 18))
                .foregroundStyle(.white)
                .padding(9)
                .background(Theme.chipDark, in: Circle())
        }
        .buttonStyle(.plain)
    }

    private var livesChip: some View {
        let lives = store.currentLives
        let full = lives >= store.maxLives
        return HStack(spacing: 5) {
            Image("icon_heart").resizable().scaledToFit().frame(width: 26, height: 26)
            Text("\(lives)")
                .font(Theme.titan(15)).foregroundStyle(.white)
            Text(full ? "Full" : timeString(store.timeUntilNextLife))
                .font(Theme.titan(11))
                .foregroundStyle(.white.opacity(0.85)).monospacedDigit()
        }
        .pillChip(.dark)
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
            .pillChip(.dark)
        }
        .buttonStyle(.plain)
        .disabled(!plus)
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

#Preview {
    ZStack(alignment: .top) {
        Color(red: 0.36, green: 0.74, blue: 0.40).ignoresSafeArea()
        TopBarView(store: ProgressStore())
            .padding(.horizontal, 16)
            .padding(.top, 8)
    }
}
