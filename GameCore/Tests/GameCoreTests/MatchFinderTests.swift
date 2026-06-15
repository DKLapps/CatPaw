import Testing
@testable import GameCore

@Suite("MatchFinder")
struct MatchFinderTests {

    // Short aliases for readable grids.
    let o = TileType.orangePaw
    let b = TileType.brownPaw
    let g = TileType.grayPaw

    /// Union of every matched position, ignoring how they group.
    private func matchedPositions(_ board: Board) -> Set<Position> {
        MatchFinder.findMatches(in: board)
            .reduce(into: Set<Position>()) { $0.formUnion($1.positions) }
    }

    @Test("detects a horizontal run of three")
    func horizontalThree() {
        let board = Board(grid: [
            [o, o, o],
            [b, g, b],
        ])

        let matches = MatchFinder.findMatches(in: board)
        #expect(matches.count == 1)
        #expect(matches.first?.type == o)
        #expect(matches.first?.positions == [
            Position(row: 0, col: 0),
            Position(row: 0, col: 1),
            Position(row: 0, col: 2),
        ])
    }

    @Test("detects a vertical run of three")
    func verticalThree() {
        let board = Board(grid: [
            [o, b],
            [o, g],
            [o, b],
        ])

        let matches = MatchFinder.findMatches(in: board)
        #expect(matches.count == 1)
        #expect(matches.first?.positions == [
            Position(row: 0, col: 0),
            Position(row: 1, col: 0),
            Position(row: 2, col: 0),
        ])
    }

    @Test("a run of four is a single match of four positions")
    func horizontalFour() {
        let board = Board(grid: [
            [o, o, o, o],
            [b, g, b, g],
        ])

        let matches = MatchFinder.findMatches(in: board)
        #expect(matches.count == 1)
        #expect(matches.first?.positions.count == 4)
    }

    @Test("no run of three yields no matches")
    func noMatch() {
        let board = Board(grid: [
            [o, b, o],
            [b, o, b],
            [o, b, o],
        ])

        #expect(MatchFinder.findMatches(in: board).isEmpty)
    }

    @Test("only runs of three or more count, not pairs")
    func pairsDoNotMatch() {
        let board = Board(grid: [
            [o, o, b],
            [b, g, b],
        ])

        #expect(MatchFinder.findMatches(in: board).isEmpty)
    }

    @Test("an intersecting horizontal and vertical run merge into one T-shaped match")
    func tShapeMerges() {
        // Horizontal run on row 0, vertical run down column 1, sharing (0,1).
        let board = Board(grid: [
            [o, o, o],
            [b, o, g],
            [g, o, b],
        ])

        let matches = MatchFinder.findMatches(in: board)
        #expect(matches.count == 1)
        #expect(matches.first?.positions == [
            Position(row: 0, col: 0),
            Position(row: 0, col: 1),
            Position(row: 0, col: 2),
            Position(row: 1, col: 1),
            Position(row: 2, col: 1),
        ])
    }

    @Test("two separate runs are two matches")
    func twoSeparateMatches() {
        let board = Board(grid: [
            [o, o, o],
            [b, g, b],
            [g, g, g],
        ])

        let matches = MatchFinder.findMatches(in: board)
        #expect(matches.count == 2)
        #expect(matchedPositions(board).count == 6)
    }
}
