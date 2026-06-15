import Foundation

/// The persisted player state: balances, lives, and per-level stars/unlocks.
public struct PlayerProgress: Codable, Equatable, Sendable {
    public var wallet: Wallet
    public var lives: LivesState
    /// Best stars earned per level index (1-based).
    public var levelStars: [Int: Int]
    /// Highest level index the player may play (1-based).
    public var highestUnlocked: Int

    public init(wallet: Wallet, lives: LivesState, levelStars: [Int: Int], highestUnlocked: Int) {
        self.wallet = wallet
        self.lives = lives
        self.levelStars = levelStars
        self.highestUnlocked = highestUnlocked
    }

    /// A fresh save: empty wallet, full lives, only level 1 unlocked.
    public static func newGame(now: Date, maxLives: Int = 5) -> PlayerProgress {
        PlayerProgress(
            wallet: Wallet(),
            lives: LivesState(count: maxLives, lastRefill: now),
            levelStars: [:],
            highestUnlocked: 1
        )
    }

    public func stars(for level: Int) -> Int {
        levelStars[level] ?? 0
    }

    public var totalStars: Int {
        levelStars.values.reduce(0, +)
    }

    /// Records a win: keeps the best star count, unlocks the next level, and
    /// credits the coin reward.
    public mutating func recordWin(level: Int, stars: Int, coinReward: Int) {
        levelStars[level] = max(levelStars[level] ?? 0, stars)
        highestUnlocked = max(highestUnlocked, level + 1)
        wallet.earn(coins: coinReward)
    }
}
