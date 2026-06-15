import Testing
@testable import GameCore

@Suite("MatchClassifier")
struct MatchClassifierTests {

    private func horizontal(row: Int, cols: Range<Int>) -> Set<Position> {
        Set(cols.map { Position(row: row, col: $0) })
    }

    private func vertical(col: Int, rows: Range<Int>) -> Set<Position> {
        Set(rows.map { Position(row: $0, col: col) })
    }

    @Test("a plain run of three creates no special")
    func threeIsPlain() {
        let match = Match(type: .can, positions: horizontal(row: 0, cols: 0..<3))
        #expect(MatchClassifier.specialKind(for: match) == nil)
    }

    @Test("a horizontal run of four creates a horizontal striped piece")
    func horizontalFour() {
        let match = Match(type: .can, positions: horizontal(row: 2, cols: 1..<5))
        #expect(MatchClassifier.specialKind(for: match) == .stripedHorizontal)
    }

    @Test("a vertical run of four creates a vertical striped piece")
    func verticalFour() {
        let match = Match(type: .can, positions: vertical(col: 3, rows: 0..<4))
        #expect(MatchClassifier.specialKind(for: match) == .stripedVertical)
    }

    @Test("a straight run of five creates a colour bomb")
    func fiveIsColorBomb() {
        let match = Match(type: .fishbone, positions: horizontal(row: 1, cols: 0..<5))
        #expect(MatchClassifier.specialKind(for: match) == .colorBomb)
    }

    @Test("an intersecting (T/L) match creates a bomb")
    func intersectionIsBomb() {
        // Horizontal row 0 cols 0..2 plus vertical col 1 rows 0..2 → T-shape, 5 cells.
        var positions = horizontal(row: 0, cols: 0..<3)
        positions.formUnion(vertical(col: 1, rows: 0..<3))
        let match = Match(type: .orangePaw, positions: positions)
        #expect(MatchClassifier.specialKind(for: match) == .bomb)
    }
}
