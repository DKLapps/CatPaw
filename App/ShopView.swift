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
            LinearGradient(
                colors: [Color(red: 0.42, green: 0.24, blue: 0.62),
                         Color(red: 0.30, green: 0.16, blue: 0.48)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                ScrollView {
                    VStack(spacing: 22) {
                        boostersSection
                        livesSection
                        gemsSection
                    }
                    .padding(20)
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
                .font(.system(size: 26, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            balance(symbol: "🐾", value: store.progress.wallet.coins)
            balance(symbol: "💎", value: store.progress.wallet.gems)
            Button(action: onClose) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 28))
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
        .padding(.horizontal, 18).padding(.top, 10).padding(.bottom, 6)
    }

    private func balance(symbol: String, value: Int) -> some View {
        HStack(spacing: 4) {
            Text(symbol)
            Text("\(value)").font(.system(size: 15, weight: .bold, design: .rounded)).foregroundStyle(.white)
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(.white.opacity(0.15), in: Capsule())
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
            row(symbol: "❤️", title: "Refill lives",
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
                    .font(.system(size: 14, design: .rounded))
                    .foregroundStyle(.white.opacity(0.7))
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ForEach(storeKit.products, id: \.id) { product in
                    row(symbol: "💎", title: product.displayName,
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
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 18, weight: .heavy, design: .rounded))
                .foregroundStyle(.white)
            content()
        }
    }

    private func row(symbol: String, title: String, subtitle: String,
                     price: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        HStack(spacing: 12) {
            Text(symbol).font(.system(size: 30))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Text(subtitle).font(.system(size: 12, design: .rounded)).foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
            Button(action: action) {
                Text(price)
                    .font(.system(size: 15, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(Color(red: 0.55, green: 0.80, blue: 0.25).opacity(enabled ? 1 : 0.4), in: Capsule())
            }
            .disabled(!enabled)
        }
        .padding(14)
        .background(.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 16))
    }
}
