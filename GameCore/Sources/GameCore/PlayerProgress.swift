import Foundation

/// The persisted player state: balances, lives, and per-level stars/unlocks.
public struct PlayerProgress: Codable, Equatable, Sendable {
    public var wallet: Wallet
    public var lives: LivesState
    /// Best stars earned per level index (1-based).
    public var levelStars: [Int: Int]
    /// Highest level index the player may play (1-based).
    public var highestUnlocked: Int
    /// Owned in-game boosters.
    public var boosters: BoosterInventory

    public init(
        wallet: Wallet,
        lives: LivesState,
        levelStars: [Int: Int],
        highestUnlocked: Int,
        boosters: BoosterInventory
    ) {
        self.wallet = wallet
        self.lives = lives
        self.levelStars = levelStars
        self.highestUnlocked = highestUnlocked
        self.boosters = boosters
    }

    private enum CodingKeys: String, CodingKey {
        case wallet, lives, levelStars, highestUnlocked, boosters
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        wallet = try container.decode(Wallet.self, forKey: .wallet)
        lives = try container.decode(LivesState.self, forKey: .lives)
        levelStars = try container.decode([Int: Int].self, forKey: .levelStars)
        highestUnlocked = try container.decode(Int.self, forKey: .highestUnlocked)
        // Tolerate older saves that predate boosters.
        boosters = try container.decodeIfPresent(BoosterInventory.self, forKey: .boosters) ?? .starter
    }

    /// A fresh save: empty wallet, full lives, only level 1 unlocked.
    public static func newGame(now: Date, maxLives: Int = 5) -> PlayerProgress {
        PlayerProgress(
            wallet: Wallet(),
            lives: LivesState(count: maxLives, lastRefill: now),
            levelStars: [:],
            highestUnlocked: 1,
            boosters: .starter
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
