import SwiftUI

/// The currency / lives bar shown on the map. Re-renders each second so the
/// lives countdown stays live.
struct TopBarView: View {
    @ObservedObject var store: ProgressStore
    var onShop: () -> Void = {}
    var onSettings: () -> Void = {}

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            HStack(spacing: Theme.Spacing.sm) {
                chip(icon: "icon_coin", text: Self.short(store.progress.wallet.coins), plus: true)
                livesChip
                chip(icon: "icon_gem", text: Self.short(store.progress.wallet.gems), plus: true)
                Spacer(minLength: Theme.Spacing.xs)
                settingsButton
            }
        }
    }

    private var settingsButton: some View {
        Button(action: onSettings) {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 18))
                .foregroundStyle(Theme.textPrimary)
                .padding(Theme.Spacing.sm)
                .background(Theme.chipDark, in: Circle())
        }
        .buttonStyle(.plain)
    }

    private var livesChip: some View {
        let lives = store.currentLives
        let full = lives >= store.maxLives
        return HStack(spacing: Theme.Spacing.xs) {
            Image("icon_heart").resizable().scaledToFit().frame(width: 26, height: 26)
            Text("\(lives)")
                .font(Theme.TextStyle.callout).foregroundStyle(Theme.textPrimary)
            Text(full ? "Full" : timeString(store.timeUntilNextLife))
                .font(Theme.TextStyle.footnote)
                .foregroundStyle(Theme.textSecondary).monospacedDigit()
                .lineLimit(1).fixedSize(horizontal: true, vertical: false)
        }
        .pillChip(.dark)
    }

    private func chip(icon: String, text: String, plus: Bool = false) -> some View {
        Button(action: plus ? onShop : {}) {
            HStack(spacing: Theme.Spacing.xs) {
                Image(icon).resizable().scaledToFit().frame(width: 26, height: 26)
                Text(text).font(Theme.TextStyle.callout).foregroundStyle(Theme.textPrimary)
                    .lineLimit(1).fixedSize(horizontal: true, vertical: false)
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

    /// Compact currency label so big balances don't blow out the bar:
    /// 999 → "999", 12_300 → "12.3k", 9_900_000 → "9.9M".
    static func short(_ n: Int) -> String {
        if n < 1_000 { return "\(n)" }
        if n < 1_000_000 { return String(format: "%.1fk", floor(Double(n) / 100) / 10) }
        return String(format: "%.1fM", floor(Double(n) / 100_000) / 10)
    }
}

#Preview {
    ZStack(alignment: .top) {
        Theme.mapGreen.ignoresSafeArea()
        TopBarView(store: ProgressStore())
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.sm)
    }
}
