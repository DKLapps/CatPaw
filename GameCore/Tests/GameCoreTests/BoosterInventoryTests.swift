import Testing
import Foundation
@testable import GameCore

@Suite("BoosterInventory")
struct BoosterInventoryTests {

    @Test("an empty inventory has zero of each booster")
    func emptyDefaults() {
        let inventory = BoosterInventory()
        #expect(inventory.count(.hammer) == 0)
        #expect(inventory.count(.shuffle) == 0)
    }

    @Test("adding increases the count")
    func add() {
        var inventory = BoosterInventory()
        inventory.add(.hammer, 2)
        inventory.add(.hammer)
        #expect(inventory.count(.hammer) == 3)
    }

    @Test("using decrements and reports success; using when empty fails")
    func use() {
        var inventory = BoosterInventory(counts: [.shuffle: 1])
        #expect(inventory.use(.shuffle) == true)
        #expect(inventory.count(.shuffle) == 0)
        #expect(inventory.use(.shuffle) == false)
        #expect(inventory.count(.shuffle) == 0)
    }

    @Test("a starter inventory grants some of each booster")
    func starter() {
        let inventory = BoosterInventory.starter
        for kind in BoosterKind.allCases {
            #expect(inventory.count(kind) > 0)
        }
    }

    @Test("round-trips through Codable")
    func codable() throws {
        var inventory = BoosterInventory()
        inventory.add(.hammer, 5)
        inventory.add(.shuffle, 2)

        let data = try JSONEncoder().encode(inventory)
        let restored = try JSONDecoder().decode(BoosterInventory.self, from: data)

        #expect(restored == inventory)
        #expect(restored.count(.hammer) == 5)
    }
}
