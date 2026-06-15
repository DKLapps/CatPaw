import Testing
@testable import GameCore

@Suite("GameEngine — special pieces")
struct GameEngineSpecialsTests {

    let o = TileType.orangePaw
    let b = TileType.brownPaw
    let g = TileType.grayPaw
    let w = TileType.whitePaw

    @Test("a four-in-a-row from a swap creates a striped piece at the swap cell")
    func swapMakesStriped() {
        // Swapping (1,2)<->(2,2) brings an orange paw up to complete row 1
        // as o,o,o,o — a horizontal four.
        let board = Board(grid: [
            [b, g, b, g],
            [o, o, g, o],
            [g, b, o, b],
        ])
        let provider = SequenceTileProvider(types: [w])
        let engine = GameEngine(board: board, provider: provider)

        let result = engine.attemptSwap(Position(row: 1, col: 2), Position(row: 2, col: 2))

        guard case let .resolved(steps) = result else {
            Issue.record("expected resolved, got \(result)")
            return
        }
        // The swap cell keeps a striped piece; the other three clear.
        let stripeCell = Position(row: 1, col: 2)
        #expect(engine.board.tile(at: stripeCell)?.special == .stripedHorizontal)
        #expect(engine.board.tile(at: stripeCell)?.type == o)
        #expect(steps[0].cleared == [
            Position(row: 1, col: 0),
            Position(row: 1, col: 1),
            Position(row: 1, col: 3),
        ])
    }

    @Test("matching an existing striped piece activates it, clearing its column")
    func matchingStripedActivatesIt() {
        // (2,0) already holds a vertical striped orange paw. Swapping (1,2)<->(2,2)
        // completes row 2 as o,o,o, which includes the striped piece and fires it.
        var board = Board(grid: [
            [g, b, g],
            [b, g, o],
            [o, o, b],
        ])
        board = board.placingSpecial(.stripedVertical, at: Position(row: 2, col: 0))
        // A varied refill avoids an incidental cascade so we can assert the first clear.
        let provider = SequenceTileProvider(types: [o, b, g])
        let engine = GameEngine(board: board, provider: provider)

        let result = engine.attemptSwap(Position(row: 1, col: 2), Position(row: 2, col: 2))

        guard case let .resolved(steps) = result else {
            Issue.record("expected resolved, got \(result)")
            return
        }
        // Row 2 (the match) plus all of column 0 (the striped blast) clear.
        #expect(steps[0].cleared == [
            Position(row: 2, col: 0), Position(row: 2, col: 1), Position(row: 2, col: 2),
            Position(row: 0, col: 0), Position(row: 1, col: 0),
        ])
        #expect(steps[0].scoreGained == 50)
    }

    @Test("a degenerate single-type refill terminates via the cascade cap")
    func cascadeCapPreventsInfiniteLoop() {
        // Swapping (2,0)<->(2,1) forms a match; a single-type refill would cascade
        // forever without the engine's safety cap. The call must return.
        let board = Board(grid: [
            [o, b, o],
            [o, g, g],
            [b, o, b],
        ])
        let provider = SequenceTileProvider(types: [o]) // degenerate: always orange
        let engine = GameEngine(board: board, provider: provider)

        let result = engine.attemptSwap(Position(row: 2, col: 0), Position(row: 2, col: 1))

        guard case let .resolved(steps) = result else {
            Issue.record("expected resolved, got \(result)")
            return
        }
        #expect(steps.count <= 64)
    }
}
