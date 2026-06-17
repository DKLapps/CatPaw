/// One iteration of match resolution: a set of tiles cleared together, the
/// points they earned, and the board after gravity and refill settled.
///
/// A swap can produce several steps when refilled tiles form new matches
/// (a cascade). The renderer animates the steps in order.
public struct ResolutionStep: Equatable, Sendable {
    public let cleared: Set<Position>
    /// How many tiles of each type this step removed — drives "collect N" goals.
    public let clearedByType: [TileType: Int]
    public let scoreGained: Int
    public let boardAfter: Board

    public init(
        cleared: Set<Position>,
        clearedByType: [TileType: Int],
        scoreGained: Int,
        boardAfter: Board
    ) {
        self.cleared = cleared
        self.clearedByType = clearedByType
        self.scoreGained = scoreGained
        self.boardAfter = boardAfter
    }
}

/// The outcome of an attempted swap.
public enum SwapResult: Equatable, Sendable {
    /// The swap was rejected: tiles weren't adjacent, or it formed no match.
    /// The board is left unchanged.
    case invalid
    /// The swap resolved into one or more cascade steps.
    case resolved(steps: [ResolutionStep])
}

/// Drives a single match-3 board: validates swaps and resolves the resulting
/// clears, gravity, refills and cascades, accumulating score.
///
/// Generic over its `TileProvider` so randomness stays injectable and the whole
/// engine is deterministic under test.
public final class GameEngine<P: TileProvider> {
    public private(set) var board: Board
    public private(set) var score: Int = 0
    private var provider: P

    /// Points one tile earns per cascade depth (depth 1 = first clear).
    private let pointsPerTile = 10

    /// Hard limit on cascade iterations, guarding against a frozen game if a
    /// degenerate board/provider keeps producing matches. Real cascades are tiny.
    private let maxCascadeDepth = 64

    public init(board: Board, provider: P) {
        self.board = board
        self.provider = provider
    }

    /// Attempts to swap the tiles at `a` and `b`.
    ///
    /// Returns `.invalid` (board unchanged) if the positions aren't orthogonally
    /// adjacent or the swap forms no match. Otherwise applies the swap and
    /// resolves every resulting cascade, returning the ordered steps.
    public func attemptSwap(_ a: Position, _ b: Position) -> SwapResult {
        guard areAdjacent(a, b) else { return .invalid }

        let swapped = board.swapping(a, b)
        guard !MatchFinder.findMatches(in: swapped).isEmpty else { return .invalid }

        board = swapped
        return .resolved(steps: resolveCascades(swapPositions: [a, b]))
    }

    /// Repeatedly clears matches, applies gravity and refills until the board
    /// is stable, returning one step per cascade depth.
    ///
    /// `swapPositions` are the player's two swapped cells; on the first iteration
    /// a created special is placed on whichever of them lies in the match.
    private func resolveCascades(swapPositions: [Position], startDepth: Int = 0) -> [ResolutionStep] {
        var steps: [ResolutionStep] = []
        var depth = startDepth
        var preferredCreation: [Position] = swapPositions

        while depth < maxCascadeDepth {
            let matches = MatchFinder.findMatches(in: board)
            guard !matches.isEmpty else { break }
            depth += 1

            // Specials to create from over-length / intersecting matches.
            var creations: [(position: Position, kind: SpecialKind)] = []
            var createdPositions = Set<Position>()
            for match in matches {
                guard let kind = MatchClassifier.specialKind(for: match) else { continue }
                let position = creationPosition(for: match, preferring: preferredCreation)
                creations.append((position, kind))
                createdPositions.insert(position)
            }

            // Matched cells, plus the blast of any special already on the board
            // that got caught in a match (it activates and chains).
            let matched = matches.reduce(into: Set<Position>()) { $0.formUnion($1.positions) }
            let triggered = matched.filter { board.tile(at: $0)?.isSpecial == true }
            var cleared = matched.union(BlastResolver.resolve(triggered: triggered, in: board))
            // Newly created specials survive instead of clearing.
            cleared.subtract(createdPositions)

            steps.append(applyClear(cleared, creations: creations, depth: depth))
            preferredCreation = [] // swap cells only matter for the first clear
        }

        return steps
    }

    /// Clears `cleared`, places any `creations`, applies gravity + refill, scores
    /// the step (scaled by cascade `depth`), and returns the resulting step.
    private func applyClear(
        _ cleared: Set<Position>,
        creations: [(position: Position, kind: SpecialKind)] = [],
        depth: Int
    ) -> ResolutionStep {
        let gained = cleared.count * pointsPerTile * depth
        score += gained

        var clearedByType: [TileType: Int] = [:]
        for position in cleared {
            if let type = board.tile(at: position)?.type {
                clearedByType[type, default: 0] += 1
            }
        }

        var next = board.clearing(cleared)
        for creation in creations {
            next = next.placingSpecial(creation.kind, at: creation.position)
        }
        next = GravityResolver.refill(GravityResolver.applyGravity(to: next), using: &provider)
        board = next

        return ResolutionStep(
            cleared: cleared,
            clearedByType: clearedByType,
            scoreGained: gained,
            boardAfter: board
        )
    }

    // MARK: Boosters

    /// Hammer booster: removes the tile at `position` (triggering it if special),
    /// then resolves any cascade. Returns the animation steps (empty if no tile).
    public func removeTile(at position: Position) -> [ResolutionStep] {
        guard board.tile(at: position) != nil else { return [] }
        let cleared = BlastResolver.resolve(triggered: [position], in: board)
        let first = applyClear(cleared, depth: 1)
        return [first] + resolveCascades(swapPositions: [], startDepth: 1)
    }

    /// Shuffle booster: rearranges the board's tiles into a match-free layout.
    public func shuffle<R: RandomNumberGenerator>(using rng: inout R) {
        board = BoardShuffler.shuffled(board, using: &rng)
    }

    /// Whether the current board has any legal swap (false means deadlocked).
    public var hasPossibleMove: Bool {
        MoveFinder.hasPossibleMove(in: board)
    }

    /// Breaks a deadlock: if the board has no legal move, reshuffles until it
    /// has one (and no standing matches). Returns whether a reshuffle happened.
    @discardableResult
    public func shuffleUntilPlayable<R: RandomNumberGenerator>(using rng: inout R) -> Bool {
        guard !hasPossibleMove else { return false }
        // Cap attempts so a degenerate board (too few tile types to ever yield a
        // move) can't loop forever; we keep the last shuffle regardless.
        for _ in 0..<32 {
            board = BoardShuffler.shuffled(board, using: &rng)
            if hasPossibleMove { break }
        }
        return true
    }

    /// Places a special piece on the board (e.g. a pre-level boost's starting bomb).
    public func placeSpecial(_ kind: SpecialKind, at position: Position) {
        board = board.placingSpecial(kind, at: position)
    }

    /// Chooses where a match's special piece is placed: the player's swap cell
    /// when it's part of the match, otherwise a deterministic cell.
    private func creationPosition(for match: Match, preferring preferred: [Position]) -> Position {
        if let swap = preferred.first(where: { match.positions.contains($0) }) {
            return swap
        }
        return match.positions.min { lhs, rhs in
            (lhs.row, lhs.col) < (rhs.row, rhs.col)
        }!
    }

    /// Whether two positions are orthogonally adjacent (share an edge).
    private func areAdjacent(_ a: Position, _ b: Position) -> Bool {
        abs(a.row - b.row) + abs(a.col - b.col) == 1
    }
}
