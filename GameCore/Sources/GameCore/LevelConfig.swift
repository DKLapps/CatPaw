import Foundation

/// How a level is bounded: a fixed number of moves, or a countdown of seconds.
public enum LevelLimit: Equatable, Sendable {
    case moves(Int)
    case time(TimeInterval)
}

extension LevelLimit: Codable {
    private enum CodingKeys: String, CodingKey { case kind, value }
    private enum Kind: String, Codable { case moves, time }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(Kind.self, forKey: .kind)
        let value = try container.decode(Double.self, forKey: .value)
        switch kind {
        case .moves: self = .moves(Int(value))
        case .time: self = .time(value)
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .moves(count):
            try container.encode(Kind.moves, forKey: .kind)
            try container.encode(Double(count), forKey: .value)
        case let .time(seconds):
            try container.encode(Kind.time, forKey: .kind)
            try container.encode(seconds, forKey: .value)
        }
    }
}

/// A win condition for a level.
public enum LevelGoal: Equatable, Sendable {
    /// Collect at least `count` tiles of `tile`.
    case collect(TileType, count: Int)
    /// Clear every ice cell on the board.
    case clearIce
}

extension LevelGoal: Codable {
    private enum CodingKeys: String, CodingKey { case type, tile, count }
    private enum Kind: String, Codable { case collect, clearIce }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        switch try container.decode(Kind.self, forKey: .type) {
        case .collect:
            let tile = try container.decode(TileType.self, forKey: .tile)
            let count = try container.decode(Int.self, forKey: .count)
            self = .collect(tile, count: count)
        case .clearIce:
            self = .clearIce
        }
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case let .collect(tile, count):
            try container.encode(Kind.collect, forKey: .type)
            try container.encode(tile, forKey: .tile)
            try container.encode(count, forKey: .count)
        case .clearIce:
            try container.encode(Kind.clearIce, forKey: .type)
        }
    }
}

/// Everything that defines a single level — authored as JSON in the bundle so
/// levels can be tuned without recompiling.
public struct LevelConfig: Codable, Equatable, Sendable {
    public let rows: Int
    public let cols: Int
    public let allowedTypes: [TileType]
    public let limit: LevelLimit
    public let goals: [LevelGoal]
    /// Cells that start covered in ice (one layer each).
    public let ice: [Position]
    /// Score needed for 1, 2 and 3 stars, ascending.
    public let starThresholds: [Int]

    public init(
        rows: Int,
        cols: Int,
        allowedTypes: [TileType],
        limit: LevelLimit,
        goals: [LevelGoal],
        ice: [Position],
        starThresholds: [Int]
    ) {
        self.rows = rows
        self.cols = cols
        self.allowedTypes = allowedTypes
        self.limit = limit
        self.goals = goals
        self.ice = ice
        self.starThresholds = starThresholds
    }

    /// Whether this level is bounded by time rather than moves.
    public var isTimed: Bool {
        if case .time = limit { return true }
        return false
    }
}
