/// Resolves vertical gravity: existing tiles fall into holes below them, and
/// refilling tops up empty cells with fresh tiles from a provider.
///
/// Both steps are pure transforms on a `Board`, kept separate so each can be
/// tested and so the engine can animate "fall" and "spawn" distinctly.
public enum GravityResolver {

    /// Compacts each column so its tiles rest at the bottom, holes rising to the top.
    public static func applyGravity(to board: Board) -> Board {
        var cells = board.rawCells

        for col in 0..<board.cols {
            let existing = (0..<board.rows)
                .compactMap { row in cells[row][col] }
            let holes = board.rows - existing.count

            for row in 0..<holes {
                cells[row][col] = nil
            }
            for (offset, tile) in existing.enumerated() {
                cells[holes + offset][col] = tile
            }
        }

        return Board(cells: cells)
    }

    /// Fills every empty cell, top to bottom within each column, from `provider`.
    public static func refill<P: TileProvider>(_ board: Board, using provider: inout P) -> Board {
        var cells = board.rawCells

        for col in 0..<board.cols {
            for row in 0..<board.rows where cells[row][col] == nil {
                cells[row][col] = Tile(type: provider.nextTile(forColumn: col))
            }
        }

        return Board(cells: cells)
    }
}
