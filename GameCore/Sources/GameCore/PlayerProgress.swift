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
    /// The currently displayed pet.
    public var activeCatId: String
    /// Cats the player owns.
    public var unlockedCats: Set<String>
    /// Decorations the player owns.
    public var unlockedDecorations: Set<String>
    /// The decoration equipped in each category slot.
    public var equippedDecorations: [DecorationCategory: String]

    public init(
        wallet: Wallet,
        lives: LivesState,
        levelStars: [Int: Int],
        highestUnlocked: Int,
        boosters: BoosterInventory,
        activeCatId: String = Catalog.standard.defaultCatId,
        unlockedCats: Set<String> = [Catalog.standard.defaultCatId],
        unlockedDecorations: Set<String> = Set(Catalog.standard.defaultEquipped.values),
        equippedDecorations: [DecorationCategory: String] = Catalog.standard.defaultEquipped
    ) {
        self.wallet = wallet
        self.lives = lives
        self.levelStars = levelStars
        self.highestUnlocked = highestUnlocked
        self.boosters = boosters
        self.activeCatId = activeCatId
        self.unlockedCats = unlockedCats
        self.unlockedDecorations = unlockedDecorations
        self.equippedDecorations = equippedDecorations
    }

    private enum CodingKeys: String, CodingKey {
        case wallet, lives, levelStars, highestUnlocked, boosters
        case activeCatId, unlockedCats, unlockedDecorations, equippedDecorations
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        wallet = try container.decode(Wallet.self, forKey: .wallet)
        lives = try container.decode(LivesState.self, forKey: .lives)
        levelStars = try container.decode([Int: Int].self, forKey: .levelStars)
        highestUnlocked = try container.decode(Int.self, forKey: .highestUnlocked)
        // Tolerate older saves that predate boosters.
        boosters = try container.decodeIfPresent(BoosterInventory.self, forKey: .boosters) ?? .starter
        // Tolerate saves that predate the character/room feature.
        let defaults = Catalog.standard
        activeCatId = try container.decodeIfPresent(String.self, forKey: .activeCatId)
            ?? defaults.defaultCatId
        unlockedCats = try container.decodeIfPresent(Set<String>.self, forKey: .unlockedCats)
            ?? [defaults.defaultCatId]
        unlockedDecorations = try container.decodeIfPresent(Set<String>.self, forKey: .unlockedDecorations)
            ?? Set(defaults.defaultEquipped.values)
        equippedDecorations = try container.decodeIfPresent([DecorationCategory: String].self, forKey: .equippedDecorations)
            ?? defaults.defaultEquipped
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
