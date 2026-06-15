/// A single piece occupying a board cell: its `type` plus any `special` power-up.
public struct Tile: Equatable, Sendable {
    public var type: TileType
    public var special: SpecialKind

    public init(type: TileType, special: SpecialKind = .none) {
        self.type = type
        self.special = special
    }

    /// Whether this tile carries a power-up.
    public var isSpecial: Bool { special != .none }
}
