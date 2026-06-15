import Testing
import Foundation
@testable import GameCore

@Suite("Pre-level boosts")
struct PreLevelBoostTests {

    @Test("booster kinds are categorised as in-game or pre-level")
    func categories() {
        #expect(BoosterKind.hammer.isPreLevel == false)
        #expect(BoosterKind.shuffle.isPreLevel == false)
        #expect(BoosterKind.extraMoves.isPreLevel == true)
        #expect(BoosterKind.bombStart.isPreLevel == true)
    }

    private func movesConfig() -> LevelConfig {
        LevelConfig(rows: 6, cols: 6, allowedTypes: [.can],
                    limit: .moves(10), goals: [], ice: [], starThresholds: [])
    }

    private func timeConfig() -> LevelConfig {
        LevelConfig(rows: 6, cols: 6, allowedTypes: [.can],
                    limit: .time(60), goals: [], ice: [], starThresholds: [])
    }

    @Test("addMoves grants moves on a moves level and is a no-op on a timed level")
    func addMoves() {
        let movesSession = LevelSession(config: movesConfig())
        movesSession.addMoves(5)
        #expect(movesSession.movesRemaining == 15)

        let timeSession = LevelSession(config: timeConfig())
        timeSession.addMoves(5)
        #expect(timeSession.movesRemaining == 0)
    }

    @Test("addTime grants seconds on a timed level and is a no-op on a moves level")
    func addTime() {
        let timeSession = LevelSession(config: timeConfig())
        timeSession.addTime(15)
        #expect(timeSession.timeRemaining == 75)

        let movesSession = LevelSession(config: movesConfig())
        movesSession.addTime(15)
        #expect(movesSession.timeRemaining == 0)
    }

    @Test("placeSpecial puts a special piece on the board")
    func placeSpecial() {
        let board = Board(grid: [
            [.orangePaw, .brownPaw],
            [.grayPaw, .can],
        ])
        let provider = SequenceTileProvider(types: [.can])
        let engine = GameEngine(board: board, provider: provider)

        engine.placeSpecial(.bomb, at: Position(row: 0, col: 0))

        #expect(engine.board.tile(at: Position(row: 0, col: 0))?.special == .bomb)
    }
}
