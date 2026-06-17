import SwiftUI
import StoreKit
import GameCore

/// The shop: buy boosters with coins, refill lives with gems, and buy gems with
/// real money (StoreKit). Soft-currency purchases work fully; gem packs require
/// the bundled StoreKit configuration (or App Store Connect in production).
struct ShopView: View {
    @ObservedObject var store: ProgressStore
    @StateObject private var storeKit = StoreKitManager()
    var onClose: () -> Void

    var body: some View {
        ZStack {
            ScreenBackground()

            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(spacing: Theme.Spacing.xl) {
                        boostersSection
                        livesSection
                        gemsSection
                    }
                    .padding(Theme.Spacing.xl)
                }
            }
        }
        .onAppear {
            storeKit.onGrantGems = { store.grantGems($0) }
            Task { await storeKit.load() }
        }
    }

    private var header: some View {
        HStack {
            Text("Shop")
                .font(Theme.TextStyle.titleSmall)
                .foregroundStyle(Theme.textPrimary)
            Spacer()
            balance(symbol: "icon_coin", value: store.progress.wallet.coins)
            balance(symbol: "icon_gem", value: store.progress.wallet.gems)
            CloseButton(action: onClose)
        }
        .padding(.horizontal, Theme.Spacing.lg).padding(.top, Theme.Spacing.md).padding(.bottom, Theme.Spacing.sm)
    }

    private func balance(symbol: String, value: Int) -> some View {
        HStack(spacing: Theme.Spacing.xs) {
            SymbolIcon(symbol: symbol, size: 20)
            Text("\(value)").font(Theme.TextStyle.caption).foregroundStyle(Theme.textPrimary)
        }
        .pillChip(.strong)
    }

    // MARK: Boosters

    private var boostersSection: some View {
        section("Boosters") {
            row(symbol: "🔨", title: "Hammer", subtitle: "Own \(store.boosterCount(.hammer))",
                price: "🐾 \(store.boosterPrice(.hammer))",
                enabled: store.progress.wallet.coins >= store.boosterPrice(.hammer)) {
                store.buyBooster(.hammer)
            }
            row(symbol: "🔀", title: "Shuffle", subtitle: "Own \(store.boosterCount(.shuffle))",
                price: "🐾 \(store.boosterPrice(.shuffle))",
                enabled: store.progress.wallet.coins >= store.boosterPrice(.shuffle)) {
                store.buyBooster(.shuffle)
            }
        }
    }

    // MARK: Lives

    private var livesSection: some View {
        let full = store.currentLives >= store.maxLives
        return section("Lives") {
            row(symbol: "icon_heart", title: "Refill lives",
                subtitle: full ? "Already full" : "\(store.currentLives)/\(store.maxLives)",
                price: "💎 \(store.livesRefillPrice)",
                enabled: !full && store.progress.wallet.gems >= store.livesRefillPrice) {
                store.refillLives()
            }
        }
    }

    // MARK: Gems (StoreKit)

    private var gemsSection: some View {
        section("Gems") {
            if storeKit.products.isEmpty {
                Text("Gem packs unavailable")
                    .font(Theme.TextStyle.captionSmall)
                    .foregroundStyle(Theme.textSecondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach(storeKit.products, id: \.id) { product in
                    row(symbol: "icon_gem", title: product.displayName,
                        subtitle: "+\(storeKit.gems(for: product)) gems",
                        price: product.displayPrice, enabled: true) {
                        Task { await storeKit.purchase(product) }
                    }
                }
            }
        }
    }

    // MARK: Building blocks

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.md) {
            Text(title)
                .font(Theme.TextStyle.subheading)
                .foregroundStyle(Theme.textPrimary)
            content()
        }
    }

    private func row(symbol: String, title: String, subtitle: String,
                     price: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: Theme.Spacing.md) {
            SymbolIcon(symbol: symbol, size: 30)
            VStack(alignment: .leading, spacing: Theme.Spacing.xs) {
                Text(title).font(Theme.TextStyle.callout).foregroundStyle(Theme.textPrimary)
                Text(subtitle).font(Theme.TextStyle.footnote).foregroundStyle(Theme.textSecondary)
            }
            Spacer()
            Button {
                AudioManager.shared.play(.button)
                HapticManager.shared.play(.button)
                action()
            } label: {
                Text(price)
                    .font(Theme.TextStyle.caption)
                    .foregroundStyle(Theme.textPrimary)
                    .padding(.horizontal, Theme.Spacing.lg).padding(.vertical, Theme.Spacing.sm)
                    .background(Theme.buyGreen.opacity(enabled ? 1 : Theme.Opacity.disabled), in: Capsule())
            }
            .disabled(!enabled)
        }
        .padding(Theme.Spacing.lg)
        .surfaceCard()
    }
}

#Preview {
    ShopView(store: ProgressStore(), onClose: {})
}
