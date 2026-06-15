import Testing
@testable import GameCore

@Suite("BoardGenerator")
struct BoardGeneratorTests {

    @Test("fills a board of the requested size")
    func correctSize() {
        var rng = SeededGenerator(seed: 1)
        let board = BoardGenerator.generate(rows: 6, cols: 6, allowed: TileType.allCases, rng: &rng)

        #expect(board.rows == 6)
        #expect(board.cols == 6)
    }

    @Test("uses only allowed types and leaves no empty cells")
    func onlyAllowedTypesNoHoles() {
        let allowed: [TileType] = [.orangePaw, .fishbone, .can]
        var rng = SeededGenerator(seed: 5)
        let board = BoardGenerator.generate(rows: 6, cols: 6, allowed: allowed, rng: &rng)

        for row in 0..<board.rows {
            for col in 0..<board.cols {
                let tile = board.tile(at: Position(row: row, col: col))
                #expect(tile != nil)
                if let type = tile?.type {
                    #expect(allowed.contains(type))
                }
            }
        }
    }

    @Test("a generated board has no pre-existing matches")
    func noInitialMatches() {
        // Try several seeds; none should start with a match.
        for seed in UInt64(0)..<25 {
            var rng = SeededGenerator(seed: seed)
            let board = BoardGenerator.generate(rows: 6, cols: 6, allowed: TileType.allCases, rng: &rng)
            #expect(MatchFinder.findMatches(in: board).isEmpty, "seed \(seed) produced an initial match")
        }
    }

    @Test("is deterministic for a given seed")
    func deterministic() {
        var a = SeededGenerator(seed: 123)
        var b = SeededGenerator(seed: 123)
        let boardA = BoardGenerator.generate(rows: 6, cols: 6, allowed: TileType.allCases, rng: &a)
        let boardB = BoardGenerator.generate(rows: 6, cols: 6, allowed: TileType.allCases, rng: &b)

        #expect(boardA == boardB)
    }
}
