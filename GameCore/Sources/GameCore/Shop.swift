import Foundation

/// Prices for everything bought with in-game currency.
public struct ShopPrices: Sendable {
    /// Coin cost to buy one of each booster.
    public var boosterCoinCost: [BoosterKind: Int]
    /// Gem cost to refill lives to full.
    public var livesRefillGemCost: Int

    public init(boosterCoinCost: [BoosterKind: Int], livesRefillGemCost: Int) {
        self.boosterCoinCost = boosterCoinCost
        self.livesRefillGemCost = livesRefillGemCost
    }

    public static let standard = ShopPrices(
        boosterCoinCost: [.hammer: 100, .shuffle: 150],
        livesRefillGemCost: 5
    )
}

extension PlayerProgress {
    /// Buys one `kind` booster for coins. Returns whether it succeeded.
    public mutating func buyBooster(_ kind: BoosterKind, prices: ShopPrices) -> Bool {
        guard let cost = prices.boosterCoinCost[kind], wallet.spend(coins: cost) else { return false }
        boosters.add(kind)
        return true
    }

    /// Refills lives to `maxLives` for gems. Returns whether it succeeded.
    public mutating func refillLives(prices: ShopPrices, maxLives: Int, now: Date) -> Bool {
        guard wallet.spend(gems: prices.livesRefillGemCost) else { return false }
        lives = LivesState(count: maxLives, lastRefill: now)
        return true
    }
}
