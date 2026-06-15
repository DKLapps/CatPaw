/// The power-up a tile can carry, earned by matching more than three in a line.
public enum SpecialKind: Equatable, Sendable {
    /// An ordinary tile with no special effect.
    case none
    /// Clears its entire row when triggered (made by a horizontal run of four).
    case stripedHorizontal
    /// Clears its entire column when triggered (made by a vertical run of four).
    case stripedVertical
    /// Clears the 3×3 block around it (made by an intersecting T/L match).
    case bomb
    /// Clears every tile of one type (made by a straight run of five).
    case colorBomb
}
