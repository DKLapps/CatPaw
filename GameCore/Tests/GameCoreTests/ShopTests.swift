import Testing
import Foundation
@testable import GameCore

@Suite("Shop purchases")
struct ShopTests {

    private let t0 = Date(timeIntervalSince1970: 1_000_000)
    private let prices = ShopPrices.standard

    private func progress(coins: Int = 0, gems: Int = 0, lives: Int = 5) -> PlayerProgress {
        PlayerProgress(
            wallet: Wallet(coins: coins, gems: gems),
            lives: LivesState(count: lives, lastRefill: Date(timeIntervalSince1970: 0)),
            levelStars: [:],
            highestUnlocked: 1,
            boosters: BoosterInventory()
        )
    }

    @Test("buying a booster spends coins and adds it to the inventory")
    func buyBooster() {
        var p = progress(coins: 500)
        let cost = prices.boosterCoinCost[.hammer]!

        #expect(p.buyBooster(.hammer, prices: prices) == true)
        #expect(p.wallet.coins == 500 - cost)
        #expect(p.boosters.count(.hammer) == 1)
    }

    @Test("buying a booster fails when coins are insufficient")
    func buyBoosterPoor() {
        var p = progress(coins: 10)

        #expect(p.buyBooster(.hammer, prices: prices) == false)
        #expect(p.wallet.coins == 10)
        #expect(p.boosters.count(.hammer) == 0)
    }

    @Test("refilling lives spends gems and tops up to full")
    func refillLives() {
        var p = progress(gems: 20, lives: 1)

        #expect(p.refillLives(prices: prices, maxLives: 5, now: t0) == true)
        #expect(p.wallet.gems == 20 - prices.livesRefillGemCost)
        #expect(p.lives.count == 5)
    }

    @Test("refilling lives fails when gems are insufficient")
    func refillLivesPoor() {
        var p = progress(gems: 0, lives: 1)

        #expect(p.refillLives(prices: prices, maxLives: 5, now: t0) == false)
        #expect(p.lives.count == 1)
    }
}
