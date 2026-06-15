/// Builds a starting board that has no pre-existing matches.
///
/// Each cell is filled left-to-right, top-to-bottom, excluding any type that
/// would complete a run of three with the two cells already placed to its left
/// or above. That alone guarantees no horizontal or vertical match exists.
public enum BoardGenerator {

    public static func generate<RNG: RandomNumberGenerator>(
        rows: Int,
        cols: Int,
        allowed: [TileType],
        rng: inout RNG
    ) -> Board {
        precondition(!allowed.isEmpty, "BoardGenerator needs at least one allowed type")
        var grid = [[TileType?]](repeating: [TileType?](repeating: nil, count: cols), count: rows)

        for row in 0..<rows {
            for col in 0..<cols {
                let candidates = allowed.filter { type in
                    let runsLeft = col >= 2 && grid[row][col - 1] == type && grid[row][col - 2] == type
                    let runsUp = row >= 2 && grid[row - 1][col] == type && grid[row - 2][col] == type
                    return !runsLeft && !runsUp
                }
                // With >= 3 allowed types `candidates` is never empty, but fall
                // back to the full set defensively.
                let pool = candidates.isEmpty ? allowed : candidates
                grid[row][col] = pool[Int.random(in: 0..<pool.count, using: &rng)]
            }
        }

        return Board(grid: grid)
    }
}
