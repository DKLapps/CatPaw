/// Decides which special piece, if any, a match produces, based on its shape.
///
/// - straight run of 4 → striped (oriented along the run)
/// - straight run of 5+ → colour bomb
/// - non-collinear (T/L/cross) → bomb
/// - plain run of 3 → no special
public enum MatchClassifier {

    public static func specialKind(for match: Match) -> SpecialKind? {
        let positions = match.positions
        guard positions.count >= 4 else { return nil }

        let rows = Set(positions.map(\.row))
        let cols = Set(positions.map(\.col))

        if rows.count == 1 {
            return positions.count >= 5 ? .colorBomb : .stripedHorizontal
        }
        if cols.count == 1 {
            return positions.count >= 5 ? .colorBomb : .stripedVertical
        }
        // Both a horizontal and a vertical extent → an intersection.
        return .bomb
    }
}
