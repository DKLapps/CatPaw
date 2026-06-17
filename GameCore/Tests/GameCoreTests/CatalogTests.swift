import Testing
import Foundation
@testable import GameCore

@Suite struct UnlockRuleTests {
    @Test("default rule is always satisfied")
    func defaultSatisfied() {
        let p = PlayerProgress.newGame(now: Date())
        #expect(p.canAfford(.default, totalStars: 0))
    }

    @Test("price rule needs both coins and gems")
    func priceSatisfied() {
        var p = PlayerProgress.newGame(now: Date())
        p.wallet.earn(coins: 100); p.wallet.earn(gems: 1)
        #expect(p.canAfford(.price(coins: 100, gems: 1), totalStars: 0))
        #expect(!p.canAfford(.price(coins: 101, gems: 1), totalStars: 0))
        #expect(!p.canAfford(.price(coins: 100, gems: 2), totalStars: 0))
    }

    @Test("stars rule compares total stars")
    func starsSatisfied() {
        let p = PlayerProgress.newGame(now: Date())
        #expect(p.canAfford(.stars(5), totalStars: 5))
        #expect(!p.canAfford(.stars(6), totalStars: 5))
    }
}

@Suite struct CatalogTypeTests {
    @Test("decoration category is codable by raw value")
    func categoryRawValue() {
        #expect(DecorationCategory.room.rawValue == "room")
        #expect(DecorationCategory(rawValue: "carpet") == .carpet)
    }

    @Test("cat holds its perk and unlock rule")
    func catFields() {
        let cat = Cat(id: "peach", name: "PEACH", assetName: "cat_peach",
                      perk: .coins(50), unlock: .default)
        #expect(cat.id == "peach")
        #expect(cat.perk == .coins(50))
    }

    @Test("decoration item carries a z-layer")
    func decoLayer() {
        let d = DecorationItem(id: "carpet1", category: .carpet, layer: 3,
                               assetName: "deco_carpet1", unlock: .default)
        #expect(d.layer == 3)
        #expect(d.category == .carpet)
    }
}

@Suite struct CatalogDataTests {
    @Test("standard catalog has the three cats")
    func cats() {
        let ids = Catalog.standard.cats.map(\.id)
        #expect(ids == ["peach", "snowy", "shadow"])
    }

    @Test("peach is the free starter cat")
    func starterCat() {
        let peach = Catalog.standard.cat(id: "peach")
        #expect(peach?.unlock == .default)
        #expect(Catalog.standard.defaultCatId == "peach")
    }

    @Test("default decoration per category is the layer-0 room and the props")
    func defaults() {
        #expect(Catalog.standard.defaultDecorationId(for: .room) == "room_purple")
        #expect(Catalog.standard.decoration(id: "deco_chair1")?.layer == 2)
    }

    @Test("decorations expose room variants and props")
    func decorations() {
        let rooms = Catalog.standard.decorations.filter { $0.category == .room }.map(\.id)
        #expect(rooms == ["room_purple", "room_blue", "room_green"])
    }
}

@Suite struct CatalogVariantsTests {
    @Test("variants(for:) returns only that category, preserving catalog order")
    func variantsFiltered() {
        let rooms = Catalog.standard.variants(for: .room).map(\.id)
        #expect(rooms == ["room_purple", "room_blue", "room_green"])
        let chairs = Catalog.standard.variants(for: .chair).map(\.id)
        #expect(chairs == ["deco_chair1", "deco_chair2"])
        let pictures = Catalog.standard.variants(for: .picture).map(\.id)
        #expect(pictures == ["deco_picture1", "deco_picture2", "deco_picture3"])
        let carpets = Catalog.standard.variants(for: .carpet).map(\.id)
        #expect(carpets == ["deco_carpet1", "deco_carpet2"])
    }

    @Test("editable categories cover all slots in display order")
    func editableCategories() {
        #expect(Catalog.editableCategories == [.room, .picture, .chair, .carpet])
    }
}

@Suite struct DecorationThumbnailTests {
    @Test("props expose a product-shot thumbnail; rooms fall back to the layer image")
    func thumbnails() {
        #expect(Catalog.standard.decoration(id: "deco_chair1")?.thumbnail == "thumb_chair1")
        #expect(Catalog.standard.decoration(id: "deco_picture1")?.thumbnail == "thumb_picture1")
        #expect(Catalog.standard.decoration(id: "room_purple")?.thumbnail == "room_purple")
    }
}

@Suite struct CatAvatarTests {
    @Test("cats expose a portrait avatar; falls back to the body image")
    func avatars() {
        #expect(Catalog.standard.cat(id: "peach")?.avatar == "avatar_peach")
        let plain = Cat(id: "x", name: "X", assetName: "cat_x", perk: .coins(0), unlock: .default)
        #expect(plain.avatar == "cat_x")
    }
}
