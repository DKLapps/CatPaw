import Foundation

/// A one-time reward granted the first time a cat is unlocked.
public enum CatPerk: Equatable, Sendable {
    case coins(Int)
    case gems(Int)
    case lives(Int)
}

/// How a cat or decoration becomes owned. Shared by both catalogs.
public enum UnlockRule: Equatable, Sendable {
    /// Owned from the start (no cost).
    case `default`
    /// Bought with currency (both balances required).
    case price(coins: Int, gems: Int)
    /// Unlocked once total stars reach the threshold (no payment).
    case stars(Int)
}

/// A selectable pet.
public struct Cat: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let assetName: String
    /// Optional cropped portrait for avatars; falls back to `assetName`.
    public let avatarName: String?
    public let perk: CatPerk
    public let unlock: UnlockRule

    public init(id: String, name: String, assetName: String, avatarName: String? = nil,
                perk: CatPerk, unlock: UnlockRule) {
        self.id = id; self.name = name; self.assetName = assetName
        self.avatarName = avatarName; self.perk = perk; self.unlock = unlock
    }

    /// Image to show in a small avatar circle (a portrait if provided,
    /// otherwise the full-body image).
    public var avatar: String { avatarName ?? assetName }
}

/// Which slot a decoration occupies. `.room` is the mandatory full background;
/// the rest are optional props stacked over it by `layer`.
public enum DecorationCategory: String, Codable, CaseIterable, Hashable, Sendable {
    case room, picture, chair, carpet
}

/// A swappable room decoration.
public struct DecorationItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let category: DecorationCategory
    /// Z-order: higher draws on top (room = 0).
    public let layer: Int
    public let assetName: String
    /// Optional product-shot image for pickers; falls back to `assetName`.
    public let thumbnailName: String?
    public let unlock: UnlockRule

    public init(id: String, category: DecorationCategory, layer: Int,
                assetName: String, thumbnailName: String? = nil, unlock: UnlockRule) {
        self.id = id; self.category = category; self.layer = layer
        self.assetName = assetName; self.thumbnailName = thumbnailName; self.unlock = unlock
    }

    /// Image to show in a picker cell (a clean product shot if provided,
    /// otherwise the in-room layer image).
    public var thumbnail: String { thumbnailName ?? assetName }
}

/// The static set of cats and decorations the game ships with, plus defaults.
/// Asset names map to imagesets in `App/Assets.xcassets`.
public struct Catalog: Sendable {
    public let cats: [Cat]
    public let decorations: [DecorationItem]
    public let defaultCatId: String
    /// The decoration equipped per category on a fresh save.
    public let defaultEquipped: [DecorationCategory: String]

    public init(cats: [Cat], decorations: [DecorationItem],
                defaultCatId: String, defaultEquipped: [DecorationCategory: String]) {
        self.cats = cats; self.decorations = decorations
        self.defaultCatId = defaultCatId; self.defaultEquipped = defaultEquipped
    }

    public func cat(id: String) -> Cat? { cats.first { $0.id == id } }
    public func decoration(id: String) -> DecorationItem? { decorations.first { $0.id == id } }
    public func defaultDecorationId(for category: DecorationCategory) -> String? {
        defaultEquipped[category]
    }

    /// Decorations in `category`, in catalog order.
    public func variants(for category: DecorationCategory) -> [DecorationItem] {
        decorations.filter { $0.category == category }
    }

    /// Categories shown as editor tabs, in display order.
    public static let editableCategories: [DecorationCategory] = DecorationCategory.allCases

    public static let standard = Catalog(
        cats: [
            Cat(id: "peach",  name: "PEACH",  assetName: "cat_peach",
                avatarName: "avatar_peach", perk: .coins(50), unlock: .default),
            Cat(id: "snowy",  name: "SNOWY",  assetName: "cat_snowy",
                avatarName: "avatar_snowy", perk: .gems(1),   unlock: .price(coins: 500, gems: 0)),
            Cat(id: "shadow", name: "SHADOW", assetName: "cat_shadow",
                avatarName: "avatar_shadow", perk: .lives(1),  unlock: .stars(10)),
        ],
        decorations: [
            DecorationItem(id: "room_purple", category: .room, layer: 0,
                           assetName: "room_purple", unlock: .default),
            DecorationItem(id: "room_blue",   category: .room, layer: 0,
                           assetName: "room_blue",   unlock: .price(coins: 300, gems: 0)),
            DecorationItem(id: "room_green",  category: .room, layer: 0,
                           assetName: "room_green",  unlock: .stars(5)),
            DecorationItem(id: "deco_picture1", category: .picture, layer: 1,
                           assetName: "deco_picture1", thumbnailName: "thumb_picture1",
                           unlock: .default),
            DecorationItem(id: "deco_picture2", category: .picture, layer: 1,
                           assetName: "deco_picture2", thumbnailName: "thumb_picture2",
                           unlock: .price(coins: 150, gems: 0)),
            DecorationItem(id: "deco_picture3", category: .picture, layer: 1,
                           assetName: "deco_picture3", thumbnailName: "thumb_picture3",
                           unlock: .stars(8)),
            DecorationItem(id: "deco_chair1",   category: .chair,   layer: 2,
                           assetName: "deco_chair1",   thumbnailName: "thumb_chair1",
                           unlock: .default),
            DecorationItem(id: "deco_chair2",   category: .chair,   layer: 2,
                           assetName: "deco_chair2",   thumbnailName: "thumb_chair2",
                           unlock: .price(coins: 250, gems: 0)),
            DecorationItem(id: "deco_carpet1",  category: .carpet,  layer: 3,
                           assetName: "deco_carpet1",  thumbnailName: "thumb_carpet1",
                           unlock: .default),
            DecorationItem(id: "deco_carpet2",  category: .carpet,  layer: 3,
                           assetName: "deco_carpet2",  thumbnailName: "thumb_carpet2",
                           unlock: .price(coins: 200, gems: 0)),
        ],
        defaultCatId: "peach",
        defaultEquipped: [
            .room: "room_purple",
            .picture: "deco_picture1",
            .chair: "deco_chair1",
            .carpet: "deco_carpet1",
        ]
    )
}

// MARK: - PlayerProgress meta mutations

extension PlayerProgress {
    /// Whether the player currently meets `rule` (can pay / has the stars).
    public func canAfford(_ rule: UnlockRule, totalStars: Int) -> Bool {
        switch rule {
        case .default: return true
        case let .price(coins, gems): return wallet.coins >= coins && wallet.gems >= gems
        case let .stars(n): return totalStars >= n
        }
    }

    /// Unlocks `cat` if its rule is met, charging any price and granting the
    /// one-time perk. No-op (returns false) if already owned or unaffordable.
    @discardableResult
    public mutating func unlock(cat: Cat, totalStars: Int) -> Bool {
        guard !unlockedCats.contains(cat.id) else { return false }
        guard pay(for: cat.unlock, totalStars: totalStars) else { return false }
        unlockedCats.insert(cat.id)
        apply(perk: cat.perk)
        return true
    }

    /// Makes `id` the active cat if it is owned. Returns whether it changed.
    @discardableResult
    public mutating func setActiveCat(_ id: String) -> Bool {
        guard unlockedCats.contains(id) else { return false }
        activeCatId = id
        return true
    }

    /// Unlocks `decoration` if its rule is met, charging any price. No-op if
    /// already owned or unaffordable. Does not auto-equip.
    @discardableResult
    public mutating func unlock(decoration: DecorationItem, totalStars: Int) -> Bool {
        guard !unlockedDecorations.contains(decoration.id) else { return false }
        guard pay(for: decoration.unlock, totalStars: totalStars) else { return false }
        unlockedDecorations.insert(decoration.id)
        return true
    }

    /// Equips an owned decoration into its category slot. Returns whether it changed.
    @discardableResult
    public mutating func equip(decoration: DecorationItem) -> Bool {
        guard unlockedDecorations.contains(decoration.id) else { return false }
        equippedDecorations[decoration.category] = decoration.id
        return true
    }

    /// Clears the decoration in a prop category (turns it off). The `.room`
    /// background is mandatory and cannot be cleared. Returns whether it changed.
    @discardableResult
    public mutating func unequip(category: DecorationCategory) -> Bool {
        guard category != .room else { return false }
        guard equippedDecorations[category] != nil else { return false }
        equippedDecorations[category] = nil
        return true
    }

    /// Charges the cost of `rule` if affordable. Returns whether it succeeded.
    private mutating func pay(for rule: UnlockRule, totalStars: Int) -> Bool {
        switch rule {
        case .default:
            return true
        case let .price(coins, gems):
            guard wallet.coins >= coins, wallet.gems >= gems else { return false }
            _ = wallet.spend(coins: coins)
            _ = wallet.spend(gems: gems)
            return true
        case let .stars(n):
            return totalStars >= n
        }
    }

    private mutating func apply(perk: CatPerk) {
        switch perk {
        case let .coins(n): wallet.earn(coins: n)
        case let .gems(n): wallet.earn(gems: n)
        case let .lives(n): lives.count += n   // clamped to max on next refresh
        }
    }
}
