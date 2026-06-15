import Testing
@testable import GameCore

@Suite("RandomTileProvider & SeededGenerator")
struct RandomTileProviderTests {

    @Test("a seeded generator produces the same sequence for the same seed")
    func seededGeneratorIsDeterministic() {
        var a = SeededGenerator(seed: 42)
        var b = SeededGenerator(seed: 42)

        let aValues = (0..<5).map { _ in a.next() }
        let bValues = (0..<5).map { _ in b.next() }

        #expect(aValues == bValues)
    }

    @Test("different seeds produce different sequences")
    func differentSeedsDiffer() {
        var a = SeededGenerator(seed: 1)
        var b = SeededGenerator(seed: 2)

        #expect(a.next() != b.next())
    }

    @Test("the provider only yields tiles from the allowed set")
    func onlyAllowedTypes() {
        let allowed: [TileType] = [.orangePaw, .fishbone, .can]
        var provider = RandomTileProvider(allowed: allowed, rng: SeededGenerator(seed: 7))

        for column in 0..<50 {
            let type = provider.nextTile(forColumn: column % 6)
            #expect(allowed.contains(type))
        }
    }

    @Test("the provider is deterministic under a seeded generator")
    func providerDeterministic() {
        let allowed: [TileType] = TileType.allCases
        var a = RandomTileProvider(allowed: allowed, rng: SeededGenerator(seed: 99))
        var b = RandomTileProvider(allowed: allowed, rng: SeededGenerator(seed: 99))

        let aValues = (0..<10).map { a.nextTile(forColumn: $0) }
        let bValues = (0..<10).map { b.nextTile(forColumn: $0) }

        #expect(aValues == bValues)
    }
}
