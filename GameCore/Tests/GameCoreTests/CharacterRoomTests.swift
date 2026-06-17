import Testing
import Foundation
@testable import GameCore

@Suite struct ProgressDefaultsTests {
    @Test("new game starts with the default cat and equipped decorations")
    func newGameDefaults() {
        let p = PlayerProgress.newGame(now: Date())
        #expect(p.activeCatId == "peach")
        #expect(p.unlockedCats == ["peach"])
        #expect(p.equippedDecorations[.room] == "room_purple")
        #expect(p.unlockedDecorations.contains("room_purple"))
    }

    @Test("old saves without new fields decode with defaults")
    func backwardCompatible() throws {
        let legacy = """
        {"wallet":{"coins":0,"gems":0},
         "lives":{"count":5,"lastRefill":0},
         "levelStars":{},"highestUnlocked":1}
        """.data(using: .utf8)!
        let p = try JSONDecoder().decode(PlayerProgress.self, from: legacy)
        #expect(p.activeCatId == "peach")
        #expect(p.equippedDecorations[.room] == "room_purple")
    }
}

@Suite struct UnlockCatTests {
    @Test("buying a coin-priced cat spends coins and grants the perk once")
    func buyCat() {
        var p = PlayerProgress.newGame(now: Date())
        p.wallet.earn(coins: 500)
        let snowy = Catalog.standard.cat(id: "snowy")!
        let ok = p.unlock(cat: snowy, totalStars: 0)
        #expect(ok)
        #expect(p.wallet.coins == 0)
        #expect(p.wallet.gems == 1)
        #expect(p.unlockedCats.contains("snowy"))
    }

    @Test("cannot buy what you cannot afford")
    func tooPoor() {
        var p = PlayerProgress.newGame(now: Date())
        let snowy = Catalog.standard.cat(id: "snowy")!
        let ok = p.unlock(cat: snowy, totalStars: 0)
        #expect(!ok)
        #expect(!p.unlockedCats.contains("snowy"))
        #expect(p.wallet.gems == 0)
    }

    @Test("star-gated cat unlocks without payment and grants its perk")
    func starGated() {
        var p = PlayerProgress.newGame(now: Date())
        let shadow = Catalog.standard.cat(id: "shadow")!
        let early = p.unlock(cat: shadow, totalStars: 9)
        #expect(!early)
        p.lives = LivesState(count: 3, lastRefill: Date())
        let ok = p.unlock(cat: shadow, totalStars: 10)
        #expect(ok)
        #expect(p.lives.count == 4)
    }

    @Test("re-unlocking an owned cat is a no-op and does not re-grant the perk")
    func noDoublePerk() {
        var p = PlayerProgress.newGame(now: Date())
        p.wallet.earn(coins: 1000)
        let snowy = Catalog.standard.cat(id: "snowy")!
        let first = p.unlock(cat: snowy, totalStars: 0)
        #expect(first)
        let second = p.unlock(cat: snowy, totalStars: 0)
        #expect(!second)
        #expect(p.wallet.gems == 1)
        #expect(p.wallet.coins == 500)
    }
}

@Suite struct SetActiveCatTests {
    @Test("can select an owned cat")
    func selectOwned() {
        var p = PlayerProgress.newGame(now: Date())
        p.unlockedCats.insert("snowy")
        let ok = p.setActiveCat("snowy")
        #expect(ok)
        #expect(p.activeCatId == "snowy")
    }

    @Test("cannot select a locked cat")
    func selectLocked() {
        var p = PlayerProgress.newGame(now: Date())
        let ok = p.setActiveCat("shadow")
        #expect(!ok)
        #expect(p.activeCatId == "peach")
    }
}

@Suite struct DecorationTests {
    @Test("buying a coin-priced room unlocks but does not auto-equip it")
    func buyRoom() {
        var p = PlayerProgress.newGame(now: Date())
        p.wallet.earn(coins: 300)
        let blue = Catalog.standard.decoration(id: "room_blue")!
        let ok = p.unlock(decoration: blue, totalStars: 0)
        #expect(ok)
        #expect(p.wallet.coins == 0)
        #expect(p.unlockedDecorations.contains("room_blue"))
        #expect(p.equippedDecorations[.room] == "room_purple")
    }

    @Test("equipping an owned decoration fills its category slot")
    func equipOwned() {
        var p = PlayerProgress.newGame(now: Date())
        p.unlockedDecorations.insert("room_blue")
        let blue = Catalog.standard.decoration(id: "room_blue")!
        let ok = p.equip(decoration: blue)
        #expect(ok)
        #expect(p.equippedDecorations[.room] == "room_blue")
    }

    @Test("cannot equip a locked decoration")
    func equipLocked() {
        var p = PlayerProgress.newGame(now: Date())
        let green = Catalog.standard.decoration(id: "room_green")!
        let ok = p.equip(decoration: green)
        #expect(!ok)
        #expect(p.equippedDecorations[.room] == "room_purple")
    }
}

@Suite struct UnequipTests {
    @Test("a prop category can be turned off")
    func turnOffProp() {
        var p = PlayerProgress.newGame(now: Date())
        let ok = p.unequip(category: .chair)
        #expect(ok)
        #expect(p.equippedDecorations[.chair] == nil)
    }

    @Test("the room background cannot be turned off")
    func roomMandatory() {
        var p = PlayerProgress.newGame(now: Date())
        let ok = p.unequip(category: .room)
        #expect(!ok)
        #expect(p.equippedDecorations[.room] == "room_purple")
    }

    @Test("turning off an already-empty prop is a no-op")
    func alreadyEmpty() {
        var p = PlayerProgress.newGame(now: Date())
        _ = p.unequip(category: .picture)
        let again = p.unequip(category: .picture)
        #expect(!again)
    }
}
