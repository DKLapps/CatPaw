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

    let g = TileType.grayPaw

    /// A cyclic Latin square: every row and column holds all three types, so no
    /// single swap can line up three of a kind — a deadlock.
    private var deadlock: Board {
        Board(grid: [
            [o, b, g],
            [b, g, o],
            [g, o, b],
        ])
    }

    @Test("a deadlocked board reports no possible move")
    func deadlockReportsNoMove() {
        let engine = GameEngine(board: deadlock, provider: SequenceTileProvider(types: [o]))
        #expect(!engine.hasPossibleMove)
    }

    @Test("shuffleUntilPlayable breaks a deadlock into a playable, match-free board")
    func shuffleUntilPlayableBreaksDeadlock() {
        let engine = GameEngine(board: deadlock, provider: SequenceTileProvider(types: [o]))
        #expect(!engine.hasPossibleMove)

        var rng = SeededGenerator(seed: 7)
        let didShuffle = engine.shuffleUntilPlayable(using: &rng)

        #expect(didShuffle)
        #expect(engine.hasPossibleMove)
        #expect(MatchFinder.findMatches(in: engine.board).isEmpty)
    }

    @Test("shuffleUntilPlayable leaves an already-playable board untouched")
    func shuffleUntilPlayableNoOp() {
        let board = Board(grid: [
            [o, o, b, o],
            [b, g, b, g],
        ])
        let engine = GameEngine(board: board, provider: SequenceTileProvider(types: [o]))
        let before = engine.board

        var rng = SeededGenerator(seed: 1)
        let didShuffle = engine.shuffleUntilPlayable(using: &rng)

        #expect(!didShuffle)
        #expect(engine.board == before)
    }
}
