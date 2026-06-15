import Foundation
import GameCore

/// Owns the player's saved state and persists it to disk as JSON.
///
/// Wraps `PlayerProgress` (pure model) with the app concerns: a clock for lives
/// regen, file I/O, and coin rewards. Lives are derived on read so they keep
/// regenerating while the app is open.
@MainActor
final class ProgressStore: ObservableObject {
    @Published private(set) var progress: PlayerProgress

    private let lives = LivesManager(maxLives: 5, regenInterval: 1800)
    private let fileURL: URL

    init() {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = dir.appendingPathComponent("progress.json")

        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode(PlayerProgress.self, from: data) {
            progress = saved
        } else {
            progress = .newGame(now: Date())
        }
    }

    // MARK: Derived lives

    var currentLives: Int { lives.current(progress.lives, now: Date()) }
    var maxLives: Int { lives.maxLives }
    var timeUntilNextLife: TimeInterval { lives.timeUntilNextLife(progress.lives, now: Date()) }
    var canPlay: Bool { currentLives > 0 }

    // MARK: Mutations

    /// Records a level win: best stars, next level unlocked, coins from stars.
    func recordWin(level: Int, stars: Int) {
        progress.recordWin(level: level, stars: stars, coinReward: stars * 50)
        save()
    }

    /// Spends a life after a loss.
    func recordLoss() {
        progress.lives = lives.lose(progress.lives, now: Date())
        save()
    }

    // MARK: Boosters

    func boosterCount(_ kind: BoosterKind) -> Int {
        progress.boosters.count(kind)
    }

    /// Consumes one booster if available; returns whether it succeeded.
    @discardableResult
    func useBooster(_ kind: BoosterKind) -> Bool {
        guard progress.boosters.use(kind) else { return false }
        save()
        return true
    }

    // MARK: Shop

    private let prices = ShopPrices.standard

    func boosterPrice(_ kind: BoosterKind) -> Int { prices.boosterCoinCost[kind] ?? 0 }
    var livesRefillPrice: Int { prices.livesRefillGemCost }

    @discardableResult
    func buyBooster(_ kind: BoosterKind) -> Bool {
        let ok = progress.buyBooster(kind, prices: prices)
        if ok { save() }
        return ok
    }

    @discardableResult
    func refillLives() -> Bool {
        guard currentLives < maxLives else { return false }
        let ok = progress.refillLives(prices: prices, maxLives: maxLives, now: Date())
        if ok { save() }
        return ok
    }

    /// Grants gems bought through StoreKit.
    func grantGems(_ amount: Int) {
        progress.wallet.earn(gems: amount)
        save()
    }

    /// Re-reads the saved file (the "Restore Progress" action).
    func restore() {
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode(PlayerProgress.self, from: data) {
            progress = saved
        }
    }

    private func save() {
        // Normalise lives to current before writing so the file reflects reality.
        progress.lives = lives.refreshed(progress.lives, now: Date())
        if let data = try? JSONEncoder().encode(progress) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }
}
