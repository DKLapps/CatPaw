/// A group of three or more same-typed tiles that clear together.
///
/// Intersecting horizontal and vertical runs of the same type merge into one
/// match (e.g. a T or L shape), so `positions` can describe more than a single line.
public struct Match: Equatable, Sendable {
    public let type: TileType
    public let positions: Set<Position>

    public init(type: TileType, positions: Set<Position>) {
        self.type = type
        self.positions = positions
    }
}
