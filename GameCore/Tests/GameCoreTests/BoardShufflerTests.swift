import Testing
@testable import GameCore

@Suite("BoardShuffler")
struct BoardShufflerTests {

    private func typeCounts(_ board: Board) -> [TileType: Int] {
        var counts: [TileType: Int] = [:]
        for row in 0..<board.rows {
            for col in 0..<board.cols {
                if let type = board.tile(at: Position(row: row, col: col))?.type {
                    counts[type, default: 0] += 1
                }
            }
        }
        return counts
    }

    @Test("shuffling preserves the multiset of tile types")
    func preservesMultiset() {
        var rng = SeededGenerator(seed: 3)
        let board = BoardGenerator.generate(rows: 6, cols: 6, allowed: TileType.allCases, rng: &rng)

        var shuffleRNG = SeededGenerator(seed: 10)
        let shuffled = BoardShuffler.shuffled(board, using: &shuffleRNG)

        #expect(typeCounts(shuffled) == typeCounts(board))
    }

    @Test("shuffling leaves no pre-existing matches")
    func noInitialMatches() {
        var rng = SeededGenerator(seed: 8)
        let board = BoardGenerator.generate(rows: 6, cols: 6, allowed: TileType.allCases, rng: &rng)

        for seed in UInt64(0)..<10 {
            var shuffleRNG = SeededGenerator(seed: seed)
            let shuffled = BoardShuffler.shuffled(board, using: &shuffleRNG)
            #expect(MatchFinder.findMatches(in: shuffled).isEmpty, "seed \(seed) left a match")
        }
    }
}
