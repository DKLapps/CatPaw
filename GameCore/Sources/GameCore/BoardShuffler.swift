/// Rearranges a board's existing tiles into a new layout with no matches —
/// the "shuffle" booster. Preserves the exact multiset of tiles; only their
/// positions change.
public enum BoardShuffler {

    public static func shuffled<R: RandomNumberGenerator>(_ board: Board, using rng: inout R) -> Board {
        let occupied: [Position] = (0..<board.rows).flatMap { row in
            (0..<board.cols).map { Position(row: row, col: $0) }
        }.filter { board.tile(at: $0) != nil }

        let tiles = occupied.compactMap { board.tile(at: $0) }
        var best = board

        // Retry a handful of shuffles to land on a match-free arrangement.
        for _ in 0..<50 {
            var pool = tiles
            pool.shuffle(using: &rng)

            var cells: [[Tile?]] = Array(
                repeating: Array(repeating: nil, count: board.cols), count: board.rows)
            for (index, position) in occupied.enumerated() {
                cells[position.row][position.col] = pool[index]
            }

            let candidate = Board(cells: cells)
            if MatchFinder.findMatches(in: candidate).isEmpty {
                return candidate
            }
            best = candidate
        }
        return best
    }
}
