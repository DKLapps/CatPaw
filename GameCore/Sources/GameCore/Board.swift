/// The match-3 grid: a rectangular array of cells, each holding an optional tile.
///
/// An empty cell (`nil`) represents a hole produced by a clear before gravity
/// refills it. The board is a value type so the engine can compute moves on a
/// copy and hand the result to the renderer.
public struct Board: Equatable, Sendable {
    public let rows: Int
    public let cols: Int

    /// Row-major storage: `cells[row][col]`.
    private var cells: [[Tile?]]

    /// Creates a board from a grid of tile types. `nil` entries are empty cells.
    ///
    /// Rows must all share the same length; the grid is interpreted top-to-bottom.
    public init(grid: [[TileType?]]) {
        self.rows = grid.count
        self.cols = grid.first?.count ?? 0
        self.cells = grid.map { row in
            row.map { type in type.map { Tile(type: $0) } }
        }
    }

    /// Creates a board directly from a grid of optional tiles (internal use).
    init(cells: [[Tile?]]) {
        self.rows = cells.count
        self.cols = cells.first?.count ?? 0
        self.cells = cells
    }

    /// Row-major snapshot of the cells, for engine-side transforms.
    var rawCells: [[Tile?]] { cells }

    /// Returns the tile at `position`, or `nil` if the cell is empty or out of bounds.
    public func tile(at position: Position) -> Tile? {
        guard contains(position) else { return nil }
        return cells[position.row][position.col]
    }

    /// Whether `position` lies within the board bounds.
    public func contains(_ position: Position) -> Bool {
        position.row >= 0 && position.row < rows
            && position.col >= 0 && position.col < cols
    }

    /// Returns a copy with the tiles at `a` and `b` exchanged.
    func swapping(_ a: Position, _ b: Position) -> Board {
        var cells = self.cells
        let tmp = cells[a.row][a.col]
        cells[a.row][a.col] = cells[b.row][b.col]
        cells[b.row][b.col] = tmp
        return Board(cells: cells)
    }

    /// Returns a copy with the tile at `position` carrying `special`.
    /// No-op if the cell is out of bounds or empty.
    func placingSpecial(_ special: SpecialKind, at position: Position) -> Board {
        guard contains(position), var tile = cells[position.row][position.col] else { return self }
        tile.special = special
        var cells = self.cells
        cells[position.row][position.col] = tile
        return Board(cells: cells)
    }

    /// Returns a copy with every cell in `positions` emptied.
    func clearing(_ positions: Set<Position>) -> Board {
        var cells = self.cells
        for position in positions where contains(position) {
            cells[position.row][position.col] = nil
        }
        return Board(cells: cells)
    }
}
