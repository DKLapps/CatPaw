import Testing
import Foundation
@testable import GameCore

@Suite("LevelConfig decoding")
struct LevelConfigTests {

    private let json = """
    {
      "rows": 6,
      "cols": 6,
      "allowedTypes": ["orangePaw", "brownPaw", "grayPaw", "fishbone", "can"],
      "limit": { "kind": "moves", "value": 25 },
      "goals": [
        { "type": "collect", "tile": "orangePaw", "count": 30 },
        { "type": "clearIce" }
      ],
      "ice": [ { "row": 5, "col": 0 }, { "row": 5, "col": 1 } ],
      "starThresholds": [1000, 2000, 3000]
    }
    """

    private func decoded() throws -> LevelConfig {
        try JSONDecoder().decode(LevelConfig.self, from: Data(json.utf8))
    }

    @Test("decodes board size and allowed types")
    func sizeAndTypes() throws {
        let config = try decoded()
        #expect(config.rows == 6)
        #expect(config.cols == 6)
        #expect(config.allowedTypes == [.orangePaw, .brownPaw, .grayPaw, .fishbone, .can])
    }

    @Test("decodes a move limit")
    func moveLimit() throws {
        let config = try decoded()
        #expect(config.limit == .moves(25))
    }

    @Test("decodes a time limit")
    func timeLimit() throws {
        let timed = """
        { "rows": 6, "cols": 6, "allowedTypes": ["can"],
          "limit": { "kind": "time", "value": 90 },
          "goals": [], "ice": [], "starThresholds": [] }
        """
        let config = try JSONDecoder().decode(LevelConfig.self, from: Data(timed.utf8))
        #expect(config.limit == .time(90))
    }

    @Test("decodes collect and clear-ice goals")
    func goals() throws {
        let config = try decoded()
        #expect(config.goals == [.collect(.orangePaw, count: 30), .clearIce])
    }

    @Test("decodes ice positions and star thresholds")
    func iceAndStars() throws {
        let config = try decoded()
        #expect(config.ice == [Position(row: 5, col: 0), Position(row: 5, col: 1)])
        #expect(config.starThresholds == [1000, 2000, 3000])
    }
}
