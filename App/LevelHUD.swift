import Foundation
import GameCore

/// A single goal shown in the gameplay HUD (e.g. "🐾 7/15" or "🧊 2/4").
struct GoalChip: Identifiable {
    let id = UUID()
    let symbol: String
    let current: Int
    let target: Int
    var isDone: Bool { current >= target }
}

/// Snapshot of the live level state the SpriteKit scene pushes to SwiftUI.
struct LevelHUDState {
    var movesRemaining: Int = 0
    var timeRemaining: TimeInterval = 0
    /// True for timed levels — the HUD shows a countdown instead of moves.
    var isTimed: Bool = false
    var goals: [GoalChip] = []
    var score: Int = 0
}

/// The end-of-level result driving the win/lose modal.
struct LevelFinish: Identifiable {
    let id = UUID()
    let didWin: Bool
    let stars: Int
    let score: Int
}
