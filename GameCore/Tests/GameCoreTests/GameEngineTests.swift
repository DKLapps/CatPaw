import Testing
@testable import GameCore

@Suite("GameEngine")
struct GameEngineTests {

    let o = TileType.orangePaw
    let b = TileType.brownPaw
    let g = TileType.grayPaw

    /// A board with no pre-existing matches where swapping (2,0)<->(2,1)
    /// completes a vertical run of three in column 0.
    private var primedBoard: Board {
        Board(grid: [
            [o, b, o],
            [o, g, g],
            [b, o, b],
        ])
    }

    @Test("swapping non-adjacent tiles is invalid and leaves the board unchanged")
    func nonAdjacentIsInvalid() {
        let provider = SequenceTileProvider(types: [o])
        let engine = GameEngine(board: primedBoard, provider: provider)
        let before = engine.board

        let result = engine.attemptSwap(Position(row: 0, col: 0), Position(row: 2, col: 2))

        #expect(result == .invalid)
        #expect(engine.board == before)
        #expect(engine.score == 0)
    }

    @Test("a swap that forms no match is invalid and reverts the board")
    func noMatchReverts() {
        let provider = SequenceTileProvider(types: [o])
        let engine = GameEngine(board: primedBoard, provider: provider)
        let before = engine.board

        // Swapping the two top-left tiles forms no run.
        let result = engine.attemptSwap(Position(row: 0, col: 0), Position(row: 0, col: 1))

        #expect(result == .invalid)
        #expect(engine.board == before)
        #expect(engine.score == 0)
    }

    @Test("a swap forming a three-match clears those tiles and scores them")
    func swapClearsAndScores() {
        // Refill chosen so no further cascade occurs.
        let provider = SequenceTileProvider(types: [g, o, o])
        let engine = GameEngine(board: primedBoard, provider: provider)

        let result = engine.attemptSwap(Position(row: 2, col: 0), Position(row: 2, col: 1))

        guard case let .resolved(steps) = result else {
            Issue.record("expected a resolved swap, got \(result)")
            return
        }
        #expect(steps.count == 1)
        #expect(steps[0].cleared == [
            Position(row: 0, col: 0),
            Position(row: 1, col: 0),
            Position(row: 2, col: 0),
        ])
        #expect(steps[0].scoreGained == 30)
        #expect(engine.score == 30)
    }

    @Test("a resolution step reports how many of each type it cleared")
    func stepReportsClearedTypes() {
        let provider = SequenceTileProvider(types: [g, o, o])
        let engine = GameEngine(board: primedBoard, provider: provider)

        let result = engine.attemptSwap(Position(row: 2, col: 0), Position(row: 2, col: 1))

        guard case let .resolved(steps) = result else {
            Issue.record("expected resolved, got \(result)")
            return
        }
        #expect(steps[0].clearedByType == [.orangePaw: 3])
    }

    @Test("a refill that forms a new match cascades and accumulates score")
    func cascadeResolvesAutomatically() {
        // First refill of column 0 makes row 1 a three-match (cascade);
        // the second refill is chosen to settle without further matches.
        let provider = SequenceTileProvider(types: [o, g, o, b, o, b])
        let engine = GameEngine(board: primedBoard, provider: provider)

        let result = engine.attemptSwap(Position(row: 2, col: 0), Position(row: 2, col: 1))

        guard case let .resolved(steps) = result else {
            Issue.record("expected a resolved swap, got \(result)")
            return
        }
        #expect(steps.count == 2)
        #expect(steps[0].cleared.count == 3)
        #expect(steps[1].cleared == [
            Position(row: 1, col: 0),
            Position(row: 1, col: 1),
            Position(row: 1, col: 2),
        ])
        // Step 1: 3 * 10 * 1, step 2: 3 * 10 * 2.
        #expect(steps[0].scoreGained == 30)
        #expect(steps[1].scoreGained == 60)
        #expect(engine.score == 90)
    }
}

/// Deterministic tile source for tests: yields the given types in order, cycling.
struct SequenceTileProvider: TileProvider {
    var types: [TileType]
    private var index = 0

    init(types: [TileType]) { self.types = types }

    mutating func nextTile(forColumn column: Int) -> TileType {
        defer { index += 1 }
        return types[index % types.count]
    }
}
