/// A small, fast, seedable random generator (SplitMix64).
/// Codable, so a saved run deals the same pieces after relaunch,
/// and Daily Prism gives every player the same sequence.
public struct SeededRandom: RandomNumberGenerator, Codable, Sendable, Equatable {
    public private(set) var state: UInt64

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

    /// Daily seed, e.g. 2026-12-22 → 20261222, mixed so nearby days differ a lot.
    public static func dailySeed(year: Int, month: Int, day: Int) -> UInt64 {
        var g = SeededRandom(seed: UInt64(year * 10_000 + month * 100 + day))
        return g.next()
    }
}
