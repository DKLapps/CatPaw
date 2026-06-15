/// The player's two spendable balances: soft coins (🐾) and premium gems (💎).
public struct Wallet: Codable, Equatable, Sendable {
    public private(set) var coins: Int
    public private(set) var gems: Int

    public init(coins: Int = 0, gems: Int = 0) {
        self.coins = coins
        self.gems = gems
    }

    public mutating func earn(coins amount: Int) { coins += amount }
    public mutating func earn(gems amount: Int) { gems += amount }

    /// Deducts `amount` coins if affordable. Returns whether it succeeded.
    public mutating func spend(coins amount: Int) -> Bool {
        guard coins >= amount else { return false }
        coins -= amount
        return true
    }

    /// Deducts `amount` gems if affordable. Returns whether it succeeded.
    public mutating func spend(gems amount: Int) -> Bool {
        guard gems >= amount else { return false }
        gems -= amount
        return true
    }
}
