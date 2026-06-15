import Foundation

/// Persisted lives state: the stored count and the anchor time from which the
/// next life accrues. `current` lives are derived from this plus the clock.
public struct LivesState: Codable, Equatable, Sendable {
    public var count: Int
    public var lastRefill: Date

    public init(count: Int, lastRefill: Date) {
        self.count = count
        self.lastRefill = lastRefill
    }
}

/// Pure lives logic: lives regenerate one per `regenInterval` up to `maxLives`.
///
/// All operations take an explicit `now`, so behaviour is deterministic and
/// testable; the app passes `Date()`.
public struct LivesManager: Sendable {
    public let maxLives: Int
    public let regenInterval: TimeInterval

    public init(maxLives: Int = 5, regenInterval: TimeInterval = 1800) {
        self.maxLives = maxLives
        self.regenInterval = regenInterval
    }

    /// Brings `state` up to date as of `now`, accruing any regenerated lives.
    public func refreshed(_ state: LivesState, now: Date) -> LivesState {
        if state.count >= maxLives {
            return LivesState(count: maxLives, lastRefill: now)
        }
        let elapsed = max(0, now.timeIntervalSince(state.lastRefill))
        let accrued = Int(elapsed / regenInterval)
        let newCount = min(maxLives, state.count + accrued)
        if newCount >= maxLives {
            return LivesState(count: maxLives, lastRefill: now)
        }
        let advanced = state.lastRefill.addingTimeInterval(Double(accrued) * regenInterval)
        return LivesState(count: newCount, lastRefill: advanced)
    }

    public func current(_ state: LivesState, now: Date) -> Int {
        refreshed(state, now: now).count
    }

    /// Spends one life (bringing the state up to date first).
    public func lose(_ state: LivesState, now: Date) -> LivesState {
        let r = refreshed(state, now: now)
        guard r.count > 0 else { return r }
        // Dropping from full starts the regen clock now; otherwise keep accruing.
        let anchor = r.count >= maxLives ? now : r.lastRefill
        return LivesState(count: r.count - 1, lastRefill: anchor)
    }

    /// Seconds until the next life, or 0 when already full.
    public func timeUntilNextLife(_ state: LivesState, now: Date) -> TimeInterval {
        let r = refreshed(state, now: now)
        guard r.count < maxLives else { return 0 }
        let intoCurrent = now.timeIntervalSince(r.lastRefill)
        return max(0, regenInterval - intoCurrent)
    }
}
