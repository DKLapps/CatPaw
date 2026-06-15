import Testing
@testable import GameCore

@Suite("GameEngine — boosters")
struct GameEngineBoosterTests {

    let o = TileType.orangePaw
    let b = TileType.brownPaw

    private var checker: Board {
        Board(grid: [
            [o, b, o],
            [b, o, b],
            [o, b, o],
        ])
    }

    @Test("the hammer removes a single tile and refills")
    func hammerRemovesTile() {
        let provider = SequenceTileProvider(types: [o])
        let engine = GameEngine(board: checker, provider: provider)

        let steps = engine.removeTile(at: Position(row: 0, col: 0))

        #expect(steps.count == 1)
        #expect(steps[0].cleared == [Position(row: 0, col: 0)])
        #expect(engine.score == 10)
    }

    @Test("hammering a special piece triggers its blast")
    func hammerTriggersSpecial() {
        let board = checker.placingSpecial(.stripedHorizontal, at: Position(row: 1, col: 1))
        let provider = SequenceTileProvider(types: [o, b])
        let engine = GameEngine(board: board, provider: provider)

        let steps = engine.removeTile(at: Position(row: 1, col: 1))

        // The striped piece clears its whole row.
        #expect(steps[0].cleared == [
            Position(row: 1, col: 0),
            Position(row: 1, col: 1),
            Position(row: 1, col: 2),
        ])
    }

    @Test("hammering an empty cell does nothing")
    func hammerEmptyCell() {
        let provider = SequenceTileProvider(types: [o])
        let engine = GameEngine(board: checker, provider: provider)

        let steps = engine.removeTile(at: Position(row: 9, col: 9))

        #expect(steps.isEmpty)
        #expect(engine.score == 0)
    }

    @Test("shuffle leaves the board match-free")
    func shuffleProducesNoMatches() {
        let provider = SequenceTileProvider(types: [o])
        let engine = GameEngine(board: checker, provider: provider)

        var rng = SeededGenerator(seed: 4)
        engine.shuffle(using: &rng)

        #expect(MatchFinder.findMatches(in: engine.board).isEmpty)
    }
}
