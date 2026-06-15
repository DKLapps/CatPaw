/// Finds all matches on a board: maximal horizontal and vertical runs of three
/// or more same-typed tiles, with intersecting runs merged into one match.
public enum MatchFinder {

    /// Returns every match currently on `board`. Order is unspecified.
    public static func findMatches(in board: Board) -> [Match] {
        var runs: [(type: TileType, positions: Set<Position>)] = []
        runs.append(contentsOf: lineRuns(in: board, horizontal: true))
        runs.append(contentsOf: lineRuns(in: board, horizontal: false))
        return merge(runs)
    }

    /// Collects maximal runs of length >= 3 along rows (horizontal) or columns.
    private static func lineRuns(
        in board: Board,
        horizontal: Bool
    ) -> [(type: TileType, positions: Set<Position>)] {
        let outer = horizontal ? board.rows : board.cols
        let inner = horizontal ? board.cols : board.rows
        var runs: [(type: TileType, positions: Set<Position>)] = []

        for o in 0..<outer {
            var runType: TileType?
            var runPositions: [Position] = []

            func flush() {
                if runPositions.count >= 3, let type = runType {
                    runs.append((type, Set(runPositions)))
                }
                runPositions.removeAll(keepingCapacity: true)
                runType = nil
            }

            for i in 0..<inner {
                let position = horizontal
                    ? Position(row: o, col: i)
                    : Position(row: i, col: o)
                let type = board.tile(at: position)?.type

                if type != nil, type == runType {
                    runPositions.append(position)
                } else {
                    flush()
                    if let type {
                        runType = type
                        runPositions = [position]
                    }
                }
            }
            flush()
        }
        return runs
    }

    /// Merges runs that share at least one position into single matches.
    private static func merge(
        _ runs: [(type: TileType, positions: Set<Position>)]
    ) -> [Match] {
        var groups: [(type: TileType, positions: Set<Position>)] = []

        for run in runs {
            if let index = groups.firstIndex(where: { !$0.positions.isDisjoint(with: run.positions) }) {
                groups[index].positions.formUnion(run.positions)
                // A later run might now bridge two existing groups; fold them in.
                var merged = true
                while merged {
                    merged = false
                    if let other = groups.firstIndex(where: { $0.positions != groups[index].positions
                        && !$0.positions.isDisjoint(with: groups[index].positions) }) {
                        groups[index].positions.formUnion(groups[other].positions)
                        groups.remove(at: other)
                        merged = true
                    }
                }
            } else {
                groups.append(run)
            }
        }

        return groups.map { Match(type: $0.type, positions: $0.positions) }
    }
}
