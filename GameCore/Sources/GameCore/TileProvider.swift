/// Supplies fresh tile types to refill cleared cells.
///
/// The engine owns a provider so randomness stays out of the pure resolver,
/// keeping gravity and refill deterministic and testable. Production uses a
/// seeded random provider; tests use a fixed sequence.
public protocol TileProvider {
    mutating func nextTile(forColumn column: Int) -> TileType
}
