/// Detects whether a board still has a legal move — i.e. some orthogonally
/// adjacent swap that would form a match. A board with no possible move is a
/// deadlock, which the game breaks by reshuffling.
public enum MoveFinder {

    /// Returns true if at least one adjacent swap on `board` forms a match.
    ///
    /// Mirrors `GameEngine.attemptSwap`'s validity rule, so a `true` result means
    /// the player genuinely has a scoring swap available.
    public static func hasPossibleMove(in board: Board) -> Bool {
        for row in 0..<board.rows {
            for col in 0..<board.cols {
                let here = Position(row: row, col: col)
                guard board.tile(at: here) != nil else { continue }
                // Testing only the right and down neighbours covers every
                // adjacent pair exactly once.
                for neighbor in [Position(row: row, col: col + 1),
                                 Position(row: row + 1, col: col)] {
                    guard board.tile(at: neighbor) != nil else { continue }
                    if !MatchFinder.findMatches(in: board.swapping(here, neighbor)).isEmpty {
                        return true
                    }
                }
            }
        }
        return false
    }
}
