import Testing
import Foundation
@testable import GameCore

@Suite("LivesManager (time-based regen)")
struct LivesManagerTests {

    private let manager = LivesManager(maxLives: 5, regenInterval: 1800)
    private let t0 = Date(timeIntervalSince1970: 1_000_000)
    private func at(_ offset: TimeInterval) -> Date { t0.addingTimeInterval(offset) }

    @Test("full lives never regenerate")
    func fullStays() {
        let state = LivesState(count: 5, lastRefill: t0)
        #expect(manager.current(state, now: at(100_000)) == 5)
    }

    @Test("losing a life from full starts the regen timer")
    func loseFromFull() {
        let state = LivesState(count: 5, lastRefill: t0)
        let after = manager.lose(state, now: t0)
        #expect(after.count == 4)
        #expect(manager.timeUntilNextLife(after, now: t0) == 1800)
    }

    @Test("one life regenerates after exactly one interval")
    func regenAfterInterval() {
        let state = LivesState(count: 4, lastRefill: t0)
        #expect(manager.current(state, now: at(1800)) == 5)
    }

    @Test("a partial interval does not add a life")
    func partialNoRegen() {
        let state = LivesState(count: 4, lastRefill: t0)
        #expect(manager.current(state, now: at(1799)) == 4)
    }

    @Test("multiple intervals accrue multiple lives, capped at max")
    func multipleCapped() {
        let state = LivesState(count: 2, lastRefill: t0)
        #expect(manager.current(state, now: at(1800 * 10)) == 5)
    }

    @Test("the regen anchor advances by whole consumed intervals")
    func anchorAdvances() {
        let state = LivesState(count: 2, lastRefill: t0)
        // 1.5 intervals → one life accrued, half an interval left toward the next.
        let refreshed = manager.refreshed(state, now: at(2700))
        #expect(refreshed.count == 3)
        #expect(manager.timeUntilNextLife(refreshed, now: at(2700)) == 900)
    }

    @Test("losing below an empty pool stays at zero")
    func loseAtZero() {
        let state = LivesState(count: 0, lastRefill: t0)
        let after = manager.lose(state, now: at(10))
        #expect(after.count == 0)
    }
}
