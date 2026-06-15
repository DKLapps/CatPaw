/// The boosters a player can own — used in-game or chosen before a level.
public enum BoosterKind: String, Codable, CaseIterable, Sendable {
    /// In-game: removes a single tapped tile (triggering it if special).
    case hammer
    /// In-game: rearranges the board into a new match-free layout.
    case shuffle
    /// Pre-level: grants extra moves (or seconds on a timed level).
    case extraMoves
    /// Pre-level: starts the board with a bomb piece.
    case bombStart

    /// Whether this booster is chosen before the level rather than used during it.
    public var isPreLevel: Bool {
        switch self {
        case .extraMoves, .bombStart: return true
        case .hammer, .shuffle: return false
        }
    }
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
        BoosterInventory(counts: [.hammer: 3, .shuffle: 3, .extraMoves: 2, .bombStart: 2])
    }
}
