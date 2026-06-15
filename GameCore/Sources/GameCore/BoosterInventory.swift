/// The in-game boosters a player can use during a level.
public enum BoosterKind: String, Codable, CaseIterable, Sendable {
    /// Removes a single tapped tile (triggering it if special).
    case hammer
    /// Rearranges the board into a new match-free layout.
    case shuffle
}

/// How many of each booster the player owns.
public struct BoosterInventory: Codable, Equatable, Sendable {
    private var counts: [BoosterKind: Int]

    public init(counts: [BoosterKind: Int] = [:]) {
        self.counts = counts
    }

    public func count(_ kind: BoosterKind) -> Int {
        counts[kind] ?? 0
    }

    public mutating func add(_ kind: BoosterKind, _ amount: Int = 1) {
        counts[kind, default: 0] += amount
    }

    /// Consumes one of `kind`. Returns whether one was available.
    public mutating func use(_ kind: BoosterKind) -> Bool {
        guard count(kind) > 0 else { return false }
        counts[kind, default: 0] -= 1
        return true
    }

    /// The boosters a new player starts with.
    public static var starter: BoosterInventory {
        BoosterInventory(counts: [.hammer: 3, .shuffle: 3])
    }
}
