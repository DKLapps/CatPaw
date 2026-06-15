import Foundation

/// Where a level stands right now.
public enum LevelStatus: Equatable, Sendable {
    case playing
    case won
    case lost
}

/// Tracks a single play-through of a level: goal progress, the move/time limit,
/// accumulated score and the resulting win/lose status.
///
/// It sits beside the `GameEngine`: the caller feeds it each resolution step and
/// signals a consumed move (moves levels) or elapsed time (timed levels), then
/// reads `status` and `stars`.
public final class LevelSession {
    public let config: LevelConfig
    public private(set) var collected: [TileType: Int] = [:]
    public private(set) var iceRemaining: Set<Position>
    public private(set) var movesRemaining: Int
    public private(set) var timeRemaining: TimeInterval
    public private(set) var score: Int = 0

    public init(config: LevelConfig) {
        self.config = config
        self.iceRemaining = Set(config.ice)
        switch config.limit {
        case let .moves(count):
            movesRemaining = count
            timeRemaining = 0
        case let .time(seconds):
            movesRemaining = 0
            timeRemaining = seconds
        }
    }

    /// Folds one resolution step into goal progress, ice and score.
    public func apply(step: ResolutionStep) {
        for (type, count) in step.clearedByType {
            collected[type, default: 0] += count
        }
        iceRemaining.subtract(step.cleared)
        score += step.scoreGained
    }

    /// Spends one move (moves-limited levels only).
    public func consumeMove() {
        guard case .moves = config.limit else { return }
        movesRemaining = max(0, movesRemaining - 1)
    }

    /// Advances the countdown by `delta` seconds (timed levels only).
    public func tick(_ delta: TimeInterval) {
        guard case .time = config.limit else { return }
        timeRemaining = max(0, timeRemaining - delta)
    }

    /// Grants extra moves (moves levels only) — the extra-moves pre-level boost.
    public func addMoves(_ amount: Int) {
        guard case .moves = config.limit else { return }
        movesRemaining += amount
    }

    /// Grants extra seconds (timed levels only) — the extra-time pre-level boost.
    public func addTime(_ seconds: TimeInterval) {
        guard case .time = config.limit else { return }
        timeRemaining += seconds
    }

    /// Whether every goal is satisfied.
    public var goalsMet: Bool {
        config.goals.allSatisfy { goal in
            switch goal {
            case let .collect(type, count):
                return collected[type, default: 0] >= count
            case .clearIce:
                return iceRemaining.isEmpty
            }
        }
    }

    public var status: LevelStatus {
        if goalsMet { return .won }
        return limitExhausted ? .lost : .playing
    }

    /// Number of stars earned for the current score (thresholds ascending).
    public var stars: Int {
        min(3, config.starThresholds.filter { score >= $0 }.count)
    }

    private var limitExhausted: Bool {
        switch config.limit {
        case .moves: return movesRemaining == 0
        case .time: return timeRemaining <= 0
        }
    }
}
