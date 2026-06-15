import Testing
@testable import GameCore

@Suite("BlastResolver")
struct BlastResolverTests {

    let o = TileType.orangePaw
    let b = TileType.brownPaw

    /// A 3×3 board of a checker pattern (no incidental matches relevant here).
    private var plain3x3: Board {
        Board(grid: [
            [o, b, o],
            [b, o, b],
            [o, b, o],
        ])
    }

    @Test("a horizontal striped piece clears its whole row")
    func stripedHorizontalClearsRow() {
        let board = plain3x3.placingSpecial(.stripedHorizontal, at: Position(row: 1, col: 1))

        let cleared = BlastResolver.resolve(triggered: [Position(row: 1, col: 1)], in: board)

        #expect(cleared == [
            Position(row: 1, col: 0),
            Position(row: 1, col: 1),
            Position(row: 1, col: 2),
        ])
    }

    @Test("a vertical striped piece clears its whole column")
    func stripedVerticalClearsColumn() {
        let board = plain3x3.placingSpecial(.stripedVertical, at: Position(row: 1, col: 2))

        let cleared = BlastResolver.resolve(triggered: [Position(row: 1, col: 2)], in: board)

        #expect(cleared == [
            Position(row: 0, col: 2),
            Position(row: 1, col: 2),
            Position(row: 2, col: 2),
        ])
    }

    @Test("a bomb clears the 3x3 block around it, clipped to the board")
    func bombClears3x3Clipped() {
        let board = plain3x3.placingSpecial(.bomb, at: Position(row: 0, col: 0))

        let cleared = BlastResolver.resolve(triggered: [Position(row: 0, col: 0)], in: board)

        #expect(cleared == [
            Position(row: 0, col: 0),
            Position(row: 0, col: 1),
            Position(row: 1, col: 0),
            Position(row: 1, col: 1),
        ])
    }

    @Test("a colour bomb clears every tile of its own type")
    func colorBombClearsType() {
        // Centre (1,1) is type o; all o's form a diagonal cross pattern.
        let board = plain3x3.placingSpecial(.colorBomb, at: Position(row: 1, col: 1))

        let cleared = BlastResolver.resolve(triggered: [Position(row: 1, col: 1)], in: board)

        #expect(cleared == [
            Position(row: 0, col: 0),
            Position(row: 0, col: 2),
            Position(row: 1, col: 1),
            Position(row: 2, col: 0),
            Position(row: 2, col: 2),
        ])
    }

    @Test("a blast that hits another special chains into it")
    func blastChainsThroughSpecials() {
        // Striped on row 1 sweeps the row, which contains a bomb at (1,2)
        // that then clears its own 3×3 block.
        var board = plain3x3.placingSpecial(.stripedHorizontal, at: Position(row: 1, col: 0))
        board = board.placingSpecial(.bomb, at: Position(row: 1, col: 2))

        let cleared = BlastResolver.resolve(triggered: [Position(row: 1, col: 0)], in: board)

        #expect(cleared == [
            Position(row: 1, col: 0), Position(row: 1, col: 1), Position(row: 1, col: 2),
            Position(row: 0, col: 1), Position(row: 0, col: 2),
            Position(row: 2, col: 1), Position(row: 2, col: 2),
        ])
    }
}
