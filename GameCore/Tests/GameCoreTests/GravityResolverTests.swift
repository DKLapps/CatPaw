import Testing
@testable import GameCore

@Suite("GravityResolver")
struct GravityResolverTests {

    let o = TileType.orangePaw
    let b = TileType.brownPaw
    let g = TileType.grayPaw

    @Test("a tile falls down into a hole beneath it")
    func tileFallsIntoHole() {
        let board = Board(grid: [
            [o],
            [nil],
            [b],
        ])

        let result = GravityResolver.applyGravity(to: board)

        #expect(result.tile(at: Position(row: 0, col: 0)) == nil)
        #expect(result.tile(at: Position(row: 1, col: 0))?.type == o)
        #expect(result.tile(at: Position(row: 2, col: 0))?.type == b)
    }

    @Test("multiple tiles compact to the bottom, holes rise to the top")
    func compactsToBottom() {
        let board = Board(grid: [
            [o],
            [nil],
            [b],
            [nil],
            [g],
        ])

        let result = GravityResolver.applyGravity(to: board)

        #expect(result.tile(at: Position(row: 0, col: 0)) == nil)
        #expect(result.tile(at: Position(row: 1, col: 0)) == nil)
        #expect(result.tile(at: Position(row: 2, col: 0))?.type == o)
        #expect(result.tile(at: Position(row: 3, col: 0))?.type == b)
        #expect(result.tile(at: Position(row: 4, col: 0))?.type == g)
    }

    @Test("columns fall independently")
    func columnsIndependent() {
        let board = Board(grid: [
            [o, nil],
            [nil, b],
            [nil, nil],
        ])

        let result = GravityResolver.applyGravity(to: board)

        // Column 0: single tile falls to the bottom.
        #expect(result.tile(at: Position(row: 2, col: 0))?.type == o)
        // Column 1: single tile falls to the bottom.
        #expect(result.tile(at: Position(row: 2, col: 1))?.type == b)
        // Everything above is empty.
        #expect(result.tile(at: Position(row: 0, col: 0)) == nil)
        #expect(result.tile(at: Position(row: 1, col: 1)) == nil)
    }

    @Test("refill fills every hole from the top using the provider")
    func refillFillsHoles() {
        let board = Board(grid: [
            [nil],
            [nil],
            [o],
        ])
        var provider = SequenceTileProvider(types: [b, g])

        let result = GravityResolver.refill(board, using: &provider)

        #expect(result.tile(at: Position(row: 0, col: 0))?.type == b)
        #expect(result.tile(at: Position(row: 1, col: 0))?.type == g)
        #expect(result.tile(at: Position(row: 2, col: 0))?.type == o)
    }
}
