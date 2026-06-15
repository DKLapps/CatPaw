import Testing
import Foundation
@testable import GameCore

@Suite("LevelSession")
struct LevelSessionTests {

    private let dummyBoard = Board(grid: [[.can]])

    private func step(
        cleared: Set<Position> = [],
        byType: [TileType: Int] = [:],
        score: Int = 0
    ) -> ResolutionStep {
        ResolutionStep(cleared: cleared, clearedByType: byType, scoreGained: score, boardAfter: dummyBoard)
    }

    private func config(
        limit: LevelLimit,
        goals: [LevelGoal],
        ice: [Position] = [],
        stars: [Int] = []
    ) -> LevelConfig {
        LevelConfig(rows: 6, cols: 6, allowedTypes: [.orangePaw, .can],
                    limit: limit, goals: goals, ice: ice, starThresholds: stars)
    }

    @Test("collecting enough tiles meets a collect goal and wins")
    func collectGoalWins() {
        let session = LevelSession(config: config(limit: .moves(10), goals: [.collect(.orangePaw, count: 3)]))

        #expect(session.status == .playing)
        session.apply(step: step(byType: [.orangePaw: 2]))
        #expect(session.status == .playing)
        session.apply(step: step(byType: [.orangePaw: 1]))
        #expect(session.collected[.orangePaw] == 3)
        #expect(session.status == .won)
    }

    @Test("clearing all ice meets a clear-ice goal")
    func clearIceGoal() {
        let ice = [Position(row: 0, col: 0), Position(row: 0, col: 1)]
        let session = LevelSession(config: config(limit: .moves(10), goals: [.clearIce], ice: ice))

        session.apply(step: step(cleared: [Position(row: 0, col: 0)]))
        #expect(session.iceRemaining.count == 1)
        #expect(session.status == .playing)

        session.apply(step: step(cleared: [Position(row: 0, col: 1)]))
        #expect(session.iceRemaining.isEmpty)
        #expect(session.status == .won)
    }

    @Test("running out of moves with goals unmet loses")
    func outOfMovesLoses() {
        let session = LevelSession(config: config(limit: .moves(1), goals: [.collect(.orangePaw, count: 99)]))

        session.consumeMove()
        #expect(session.movesRemaining == 0)
        #expect(session.status == .lost)
    }

    @Test("meeting the goal on the final move still wins")
    func goalOnLastMoveWins() {
        let session = LevelSession(config: config(limit: .moves(1), goals: [.collect(.orangePaw, count: 3)]))

        session.apply(step: step(byType: [.orangePaw: 3]))
        session.consumeMove()
        #expect(session.movesRemaining == 0)
        #expect(session.status == .won)
    }

    @Test("time running out with goals unmet loses")
    func timeOutLoses() {
        let session = LevelSession(config: config(limit: .time(10), goals: [.collect(.orangePaw, count: 99)]))

        session.tick(4)
        #expect(session.status == .playing)
        session.tick(6)
        #expect(session.timeRemaining == 0)
        #expect(session.status == .lost)
    }

    @Test("stars are awarded by score thresholds")
    func starsByScore() {
        let session = LevelSession(config: config(limit: .moves(10), goals: [], stars: [100, 200, 300]))

        #expect(session.stars == 0)
        session.apply(step: step(score: 150))
        #expect(session.stars == 1)
        session.apply(step: step(score: 100)) // total 250
        #expect(session.stars == 2)
        session.apply(step: step(score: 100)) // total 350
        #expect(session.stars == 3)
    }
}
