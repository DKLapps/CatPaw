/// A small, seedable pseudo-random generator (SplitMix64).
///
/// Gives the game reproducible randomness: the same seed yields the same board
/// and refills, which makes levels replayable and the engine deterministic
/// under test. Not cryptographically secure — that isn't needed here.
public struct SeededGenerator: RandomNumberGenerator, Sendable {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed
    }

    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
