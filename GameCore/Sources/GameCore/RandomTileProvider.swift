/// Supplies random tiles drawn uniformly from an allowed set of types.
///
/// Generic over its random source so production can use the system generator
/// while tests inject a `SeededGenerator` for reproducibility.
public struct RandomTileProvider<RNG: RandomNumberGenerator>: TileProvider {
    private let allowed: [TileType]
    private var rng: RNG

    public init(allowed: [TileType], rng: RNG) {
        precondition(!allowed.isEmpty, "RandomTileProvider needs at least one allowed type")
        self.allowed = allowed
        self.rng = rng
    }

    public mutating func nextTile(forColumn column: Int) -> TileType {
        allowed[Int.random(in: 0..<allowed.count, using: &rng)]
    }
}

extension RandomTileProvider where RNG == SystemRandomNumberGenerator {
    /// Convenience for production use with the system random source.
    public init(allowed: [TileType]) {
        self.init(allowed: allowed, rng: SystemRandomNumberGenerator())
    }
}
