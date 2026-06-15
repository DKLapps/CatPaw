import Testing
import Foundation
@testable import GameCore

@Suite("PlayerProgress")
struct PlayerProgressTests {

    private let t0 = Date(timeIntervalSince1970: 1_000_000)

    @Test("a new game starts with full lives and level 1 unlocked")
    func newGame() {
        let progress = PlayerProgress.newGame(now: t0)
        #expect(progress.lives.count == 5)
        #expect(progress.highestUnlocked == 1)
        #expect(progress.totalStars == 0)
        #expect(progress.wallet.coins == 0)
    }

    @Test("winning a level records stars, unlocks the next and awards coins")
    func recordWin() {
        var progress = PlayerProgress.newGame(now: t0)
        progress.recordWin(level: 1, stars: 2, coinReward: 100)
        #expect(progress.stars(for: 1) == 2)
        #expect(progress.highestUnlocked == 2)
        #expect(progress.wallet.coins == 100)
    }

    @Test("replaying keeps the best star count")
    func keepsBestStars() {
        var progress = PlayerProgress.newGame(now: t0)
        progress.recordWin(level: 1, stars: 3, coinReward: 100)
        progress.recordWin(level: 1, stars: 1, coinReward: 100)
        #expect(progress.stars(for: 1) == 3)
    }

    @Test("does not lock a level that is already unlocked further")
    func unlockNeverRegresses() {
        var progress = PlayerProgress.newGame(now: t0)
        progress.recordWin(level: 1, stars: 1, coinReward: 0)
        progress.recordWin(level: 2, stars: 1, coinReward: 0)
        progress.recordWin(level: 1, stars: 1, coinReward: 0) // replay earlier level
        #expect(progress.highestUnlocked == 3)
    }

    @Test("round-trips through Codable")
    func codableRoundTrip() throws {
        var progress = PlayerProgress.newGame(now: t0)
        progress.recordWin(level: 1, stars: 2, coinReward: 250)
        progress.recordWin(level: 2, stars: 3, coinReward: 250)

        let data = try JSONEncoder().encode(progress)
        let restored = try JSONDecoder().decode(PlayerProgress.self, from: data)

        #expect(restored == progress)
        #expect(restored.stars(for: 2) == 3)
        #expect(restored.wallet.coins == 500)
    }

    @Test("a save predating boosters decodes with the starter inventory")
    func backwardCompatibleBoosters() throws {
        let legacy = """
        {
          "wallet": { "coins": 120, "gems": 4 },
          "lives": { "count": 5, "lastRefill": 0 },
          "levelStars": { "1": 3 },
          "highestUnlocked": 2
        }
        """
        let restored = try JSONDecoder().decode(PlayerProgress.self, from: Data(legacy.utf8))
        #expect(restored.boosters == .starter)
        #expect(restored.wallet.coins == 120)
    }
}
