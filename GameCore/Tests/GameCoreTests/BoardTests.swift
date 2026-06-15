import Testing
@testable import GameCore

@Suite("Board model")
struct BoardTests {

    @Test("board returns the tile placed at a position")
    func tileAtPosition() {
        let board = Board(grid: [
            [.orangePaw, .brownPaw],
            [.fishbone, .can],
        ])

        #expect(board.rows == 2)
        #expect(board.cols == 2)
        #expect(board.tile(at: Position(row: 0, col: 0))?.type == .orangePaw)
        #expect(board.tile(at: Position(row: 0, col: 1))?.type == .brownPaw)
        #expect(board.tile(at: Position(row: 1, col: 0))?.type == .fishbone)
        #expect(board.tile(at: Position(row: 1, col: 1))?.type == .can)
    }

    @Test("an empty cell returns no tile")
    func emptyCell() {
        let board = Board(grid: [
            [.orangePaw, nil],
        ])

        #expect(board.tile(at: Position(row: 0, col: 0))?.type == .orangePaw)
        #expect(board.tile(at: Position(row: 0, col: 1)) == nil)
    }

    @Test("positions out of bounds return no tile")
    func outOfBounds() {
        let board = Board(grid: [[.can]])

        #expect(board.tile(at: Position(row: 5, col: 5)) == nil)
        #expect(board.tile(at: Position(row: -1, col: 0)) == nil)
    }
}
