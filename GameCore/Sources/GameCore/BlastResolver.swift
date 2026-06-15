/// Expands a set of triggered positions into every cell they clear, applying
/// each special tile's effect and chaining through any specials caught in a blast.
public enum BlastResolver {

    /// Starting from `triggered` (e.g. the cells of a match), returns the full
    /// set of cleared positions once every special among them has fired and any
    /// specials those blasts hit have fired in turn.
    public static func resolve(triggered: Set<Position>, in board: Board) -> Set<Position> {
        var cleared = Set<Position>()
        var queue = Array(triggered)

        while let position = queue.popLast() {
            guard board.contains(position), !cleared.contains(position) else { continue }
            cleared.insert(position)

            guard let tile = board.tile(at: position), tile.isSpecial else { continue }
            for target in blastTargets(of: tile, at: position, in: board) where !cleared.contains(target) {
                queue.append(target)
            }
        }

        return cleared
    }

    /// The cells a single special tile clears when it fires.
    private static func blastTargets(of tile: Tile, at position: Position, in board: Board) -> [Position] {
        switch tile.special {
        case .none:
            return []
        case .stripedHorizontal:
            return (0..<board.cols).map { Position(row: position.row, col: $0) }
        case .stripedVertical:
            return (0..<board.rows).map { Position(row: $0, col: position.col) }
        case .bomb:
            var targets: [Position] = []
            for row in (position.row - 1)...(position.row + 1) {
                for col in (position.col - 1)...(position.col + 1) {
                    let target = Position(row: row, col: col)
                    if board.contains(target) { targets.append(target) }
                }
            }
            return targets
        case .colorBomb:
            var targets: [Position] = []
            for row in 0..<board.rows {
                for col in 0..<board.cols {
                    let target = Position(row: row, col: col)
                    if board.tile(at: target)?.type == tile.type { targets.append(target) }
                }
            }
            return targets
        }
    }
}
