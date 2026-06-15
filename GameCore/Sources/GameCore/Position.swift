/// A grid coordinate on the board.
///
/// `row` increases downward (row 0 is the top), `col` increases to the right.
/// Gravity therefore pulls tiles toward *higher* row indices.
public struct Position: Hashable, Sendable, Codable {
    public let row: Int
    public let col: Int

    public init(row: Int, col: Int) {
        self.row = row
        self.col = col
    }
}
