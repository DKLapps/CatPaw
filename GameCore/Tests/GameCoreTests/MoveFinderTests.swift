import Testing
@testable import GameCore

@Suite("MoveFinder")
struct MoveFinderTests {

    let o = TileType.orangePaw
    let b = TileType.brownPaw
    let g = TileType.grayPaw

    @Test("a horizontal swap that forms a run counts as a move")
    func horizontalSwapMove() {
        // Swapping (0,2) and (0,3) makes row 0 → o,o,o,b.
        let board = Board(grid: [
            [o, o, b, o],
            [b, g, b, g],
        ])
        #expect(MoveFinder.hasPossibleMove(in: board))
    }

    @Test("a vertical swap that forms a run counts as a move")
    func verticalSwapMove() {
        // Swapping (0,2) and (1,2) makes row 0 → o,o,o.
        let board = Board(grid: [
            [o, o, b],
            [g, b, o],
        ])
        #expect(MoveFinder.hasPossibleMove(in: board))
    }

    @Test("a cyclic Latin-square board is a deadlock with no possible move")
    func deadlockHasNoMove() {
        let board = Board(grid: [
            [o, b, g],
            [b, g, o],
            [g, o, b],
        ])
        #expect(!MoveFinder.hasPossibleMove(in: board))
    }
}
