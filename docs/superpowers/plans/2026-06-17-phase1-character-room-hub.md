# Phase 1: Character Selection + Room Hub — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the room the app's home hub with a bottom tab bar, render the active cat in a layered room, and let players unlock/select cats on a "CHOOSE your kitten" screen.

**Architecture:** All meta rules live in GameCore (pure, TDD): a `Catalog` of cats and decorations, an `UnlockRule`, and `PlayerProgress` mutations for unlocking/equipping. The app renders a `RoomView` (layered ZStack from `equippedDecorations` + active cat) inside a new `MainTabView`; `LevelMapView` becomes the "Paw" tab. The decoration *editor* UI is Phase 2 — Phase 1 only renders equipped decorations and ships the full data model.

**Tech Stack:** Swift (GameCore SwiftPM package, Swift Testing), SwiftUI, XcodeGen, iOS Simulator for visual verification.

**Spec:** `docs/superpowers/specs/2026-06-17-character-room-decorations-design.md`

---

## File Structure

GameCore (create):
- `GameCore/Sources/GameCore/Catalog.swift` — `CatPerk`, `UnlockRule`, `Cat`, `DecorationCategory`, `DecorationItem`, `Catalog`.
- `GameCore/Tests/GameCoreTests/CatalogTests.swift`
- `GameCore/Tests/GameCoreTests/CharacterRoomTests.swift` — `PlayerProgress` mutation tests.

GameCore (modify):
- `GameCore/Sources/GameCore/PlayerProgress.swift` — new fields, defaults, mutations.

App (create):
- `App/Components/TabBar.swift` — bottom tab bar component.
- `App/MainTabView.swift` — hub container switching tabs.
- `App/RoomView.swift` — the Home room screen.
- `App/CatSelectView.swift` — "CHOOSE your kitten".
- `App/StubTabView.swift` — placeholder for Trophy/Mail/Chat.

App (modify):
- `App/RootView.swift` — splash → MainTabView; present shop/game over the hub.
- `App/ProgressStore.swift` — wrapper mutations + catalog access.

Assets (create imagesets under `App/Assets.xcassets/`): `cat_peach`, `cat_snowy`, `cat_shadow`, `room_purple`, `room_blue`, `room_green`, `deco_picture1`, `deco_chair1`, `deco_carpet1`.

---

## Task 1: UnlockRule + CatPerk + affordability

**Files:**
- Create: `GameCore/Sources/GameCore/Catalog.swift`
- Test: `GameCore/Tests/GameCoreTests/CatalogTests.swift`

- [ ] **Step 1: Write the failing test**

```swift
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
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd GameCore && swift test --filter UnlockRuleTests`
Expected: FAIL — `canAfford` / `UnlockRule` undefined.

- [ ] **Step 3: Create the types and `canAfford`**

Write `GameCore/Sources/GameCore/Catalog.swift`:

```swift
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

extension PlayerProgress {
    /// Whether the player currently meets `rule` (can pay / has the stars).
    public func canAfford(_ rule: UnlockRule, totalStars: Int) -> Bool {
        switch rule {
        case .default: return true
        case let .price(coins, gems): return wallet.coins >= coins && wallet.gems >= gems
        case let .stars(n): return totalStars >= n
        }
    }
}
```

> `wallet` is already a public `var` on `PlayerProgress`; `earn(coins:)`/`earn(gems:)` exist on `Wallet`.

- [ ] **Step 4: Run to verify it passes**

Run: `cd GameCore && swift test --filter UnlockRuleTests`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add GameCore/Sources/GameCore/Catalog.swift GameCore/Tests/GameCoreTests/CatalogTests.swift
git commit -m "Add UnlockRule and CatPerk with affordability check"
```

---

## Task 2: Cat, DecorationCategory, DecorationItem types

**Files:**
- Modify: `GameCore/Sources/GameCore/Catalog.swift`
- Test: `GameCore/Tests/GameCoreTests/CatalogTests.swift`

- [ ] **Step 1: Write the failing test** (append to `CatalogTests.swift`)

```swift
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
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd GameCore && swift test --filter CatalogTypeTests`
Expected: FAIL — `Cat` / `DecorationItem` / `DecorationCategory` undefined.

- [ ] **Step 3: Add the types** (append to `Catalog.swift`)

```swift
/// A selectable pet.
public struct Cat: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let assetName: String
    public let perk: CatPerk
    public let unlock: UnlockRule

    public init(id: String, name: String, assetName: String, perk: CatPerk, unlock: UnlockRule) {
        self.id = id; self.name = name; self.assetName = assetName
        self.perk = perk; self.unlock = unlock
    }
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
    public let unlock: UnlockRule

    public init(id: String, category: DecorationCategory, layer: Int,
                assetName: String, unlock: UnlockRule) {
        self.id = id; self.category = category; self.layer = layer
        self.assetName = assetName; self.unlock = unlock
    }
}
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd GameCore && swift test --filter CatalogTypeTests`
Expected: PASS (3 tests).

- [ ] **Step 5: Commit**

```bash
git add GameCore/Sources/GameCore/Catalog.swift GameCore/Tests/GameCoreTests/CatalogTests.swift
git commit -m "Add Cat, DecorationCategory, DecorationItem types"
```

---

## Task 3: Catalog static data + defaults

**Files:**
- Modify: `GameCore/Sources/GameCore/Catalog.swift`
- Test: `GameCore/Tests/GameCoreTests/CatalogTests.swift`

- [ ] **Step 1: Write the failing test** (append)

```swift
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
        // Props default to a starter item that is shown by default.
        #expect(Catalog.standard.decoration(id: "deco_chair1")?.layer == 2)
    }

    @Test("decorations expose room variants and props")
    func decorations() {
        let rooms = Catalog.standard.decorations.filter { $0.category == .room }.map(\.id)
        #expect(rooms == ["room_purple", "room_blue", "room_green"])
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd GameCore && swift test --filter CatalogDataTests`
Expected: FAIL — `Catalog` undefined.

- [ ] **Step 3: Add the catalog** (append to `Catalog.swift`)

```swift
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

    public static let standard = Catalog(
        cats: [
            Cat(id: "peach",  name: "PEACH",  assetName: "cat_peach",
                perk: .coins(50), unlock: .default),
            Cat(id: "snowy",  name: "SNOWY",  assetName: "cat_snowy",
                perk: .gems(1),   unlock: .price(coins: 500, gems: 0)),
            Cat(id: "shadow", name: "SHADOW", assetName: "cat_shadow",
                perk: .lives(1),  unlock: .stars(10)),
        ],
        decorations: [
            DecorationItem(id: "room_purple", category: .room, layer: 0,
                           assetName: "room_purple", unlock: .default),
            DecorationItem(id: "room_blue",   category: .room, layer: 0,
                           assetName: "room_blue",   unlock: .price(coins: 300, gems: 0)),
            DecorationItem(id: "room_green",  category: .room, layer: 0,
                           assetName: "room_green",  unlock: .stars(5)),
            DecorationItem(id: "deco_picture1", category: .picture, layer: 1,
                           assetName: "deco_picture1", unlock: .default),
            DecorationItem(id: "deco_chair1",   category: .chair,   layer: 2,
                           assetName: "deco_chair1",   unlock: .default),
            DecorationItem(id: "deco_carpet1",  category: .carpet,  layer: 3,
                           assetName: "deco_carpet1",  unlock: .default),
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
```

> Prices/thresholds are first-pass and easy to tune later. Snowy and the blue/green
> rooms cost coins; shadow and the green room gate on stars. Adjust during balancing.

- [ ] **Step 4: Run to verify it passes**

Run: `cd GameCore && swift test --filter CatalogDataTests`
Expected: PASS (4 tests).

- [ ] **Step 5: Commit**

```bash
git add GameCore/Sources/GameCore/Catalog.swift GameCore/Tests/GameCoreTests/CatalogTests.swift
git commit -m "Add standard Catalog data and defaults"
```

---

## Task 4: PlayerProgress new fields + backward-compatible Codable

**Files:**
- Modify: `GameCore/Sources/GameCore/PlayerProgress.swift`
- Test: `GameCore/Tests/GameCoreTests/CharacterRoomTests.swift`

- [ ] **Step 1: Write the failing test**

Create `GameCore/Tests/GameCoreTests/CharacterRoomTests.swift`:

```swift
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
        // A save shaped like the pre-feature schema.
        let legacy = """
        {"wallet":{"coins":0,"gems":0},
         "lives":{"count":5,"lastRefill":0},
         "levelStars":[],"highestUnlocked":1}
        """.data(using: .utf8)!
        let p = try JSONDecoder().decode(PlayerProgress.self, from: legacy)
        #expect(p.activeCatId == "peach")
        #expect(p.equippedDecorations[.room] == "room_purple")
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd GameCore && swift test --filter ProgressDefaultsTests`
Expected: FAIL — `activeCatId` etc. undefined.

- [ ] **Step 3: Add fields, defaults, and tolerant decoding**

In `PlayerProgress.swift`, add stored properties after `boosters`:

```swift
    /// The currently displayed pet.
    public var activeCatId: String
    /// Cats the player owns.
    public var unlockedCats: Set<String>
    /// Decorations the player owns.
    public var unlockedDecorations: Set<String>
    /// The decoration equipped in each category slot.
    public var equippedDecorations: [DecorationCategory: String]
```

Add them to the memberwise `init` (with defaults so existing call sites still compile):

```swift
    public init(
        wallet: Wallet,
        lives: LivesState,
        levelStars: [Int: Int],
        highestUnlocked: Int,
        boosters: BoosterInventory,
        activeCatId: String = Catalog.standard.defaultCatId,
        unlockedCats: Set<String> = [Catalog.standard.defaultCatId],
        unlockedDecorations: Set<String> = Set(Catalog.standard.defaultEquipped.values),
        equippedDecorations: [DecorationCategory: String] = Catalog.standard.defaultEquipped
    ) {
        self.wallet = wallet
        self.lives = lives
        self.levelStars = levelStars
        self.highestUnlocked = highestUnlocked
        self.boosters = boosters
        self.activeCatId = activeCatId
        self.unlockedCats = unlockedCats
        self.unlockedDecorations = unlockedDecorations
        self.equippedDecorations = equippedDecorations
    }
```

Extend `CodingKeys`:

```swift
    private enum CodingKeys: String, CodingKey {
        case wallet, lives, levelStars, highestUnlocked, boosters
        case activeCatId, unlockedCats, unlockedDecorations, equippedDecorations
    }
```

In `init(from:)`, after the boosters line, decode the new fields with fallbacks:

```swift
        let defaults = Catalog.standard
        activeCatId = try container.decodeIfPresent(String.self, forKey: .activeCatId)
            ?? defaults.defaultCatId
        unlockedCats = try container.decodeIfPresent(Set<String>.self, forKey: .unlockedCats)
            ?? [defaults.defaultCatId]
        unlockedDecorations = try container.decodeIfPresent(Set<String>.self, forKey: .unlockedDecorations)
            ?? Set(defaults.defaultEquipped.values)
        equippedDecorations = try container.decodeIfPresent([DecorationCategory: String].self, forKey: .equippedDecorations)
            ?? defaults.defaultEquipped
```

Update `newGame` to set the same defaults explicitly (they already come from the init defaults, so no body change is needed beyond the existing call — verify it still compiles).

> Note: `[DecorationCategory: String]` and `Set<String>` round-trip through the
> app's shared `JSONEncoder`/`JSONDecoder` exactly like the existing `[Int: Int]`
> `levelStars` field does.

- [ ] **Step 4: Run to verify it passes**

Run: `cd GameCore && swift test --filter ProgressDefaultsTests`
Expected: PASS (2 tests).

- [ ] **Step 5: Run the whole suite (nothing regressed)**

Run: `cd GameCore && swift test`
Expected: PASS (all existing + new).

- [ ] **Step 6: Commit**

```bash
git add GameCore/Sources/GameCore/PlayerProgress.swift GameCore/Tests/GameCoreTests/CharacterRoomTests.swift
git commit -m "Add cat/decoration state to PlayerProgress with tolerant decoding"
```

---

## Task 5: Unlock a cat (+ one-time perk)

**Files:**
- Modify: `GameCore/Sources/GameCore/Catalog.swift` (mutations live next to the types)
- Test: `GameCore/Tests/GameCoreTests/CharacterRoomTests.swift`

- [ ] **Step 1: Write the failing test** (append)

```swift
@Suite struct UnlockCatTests {
    @Test("buying a coin-priced cat spends coins and grants the perk once")
    func buyCat() {
        var p = PlayerProgress.newGame(now: Date())   // peach owned, 0 coins
        p.wallet.earn(coins: 500)
        let snowy = Catalog.standard.cat(id: "snowy")!  // price 500 coins, perk +1 gem
        #expect(p.unlock(cat: snowy, totalStars: 0))
        #expect(p.wallet.coins == 0)
        #expect(p.wallet.gems == 1)             // perk applied
        #expect(p.unlockedCats.contains("snowy"))
    }

    @Test("cannot buy what you cannot afford")
    func tooPoor() {
        var p = PlayerProgress.newGame(now: Date())
        let snowy = Catalog.standard.cat(id: "snowy")!
        #expect(!p.unlock(cat: snowy, totalStars: 0))
        #expect(!p.unlockedCats.contains("snowy"))
        #expect(p.wallet.gems == 0)             // perk NOT applied on failure
    }

    @Test("star-gated cat unlocks without payment and grants its perk")
    func starGated() {
        var p = PlayerProgress.newGame(now: Date())
        let shadow = Catalog.standard.cat(id: "shadow")!  // .stars(10), perk +1 life
        #expect(!p.unlock(cat: shadow, totalStars: 9))
        p.lives = LivesState(count: 3, lastRefill: Date())
        #expect(p.unlock(cat: shadow, totalStars: 10))
        #expect(p.lives.count == 4)             // +1 life perk
    }

    @Test("re-unlocking an owned cat is a no-op and does not re-grant the perk")
    func noDoublePerk() {
        var p = PlayerProgress.newGame(now: Date())
        p.wallet.earn(coins: 1000)
        let snowy = Catalog.standard.cat(id: "snowy")!
        #expect(p.unlock(cat: snowy, totalStars: 0))
        #expect(!p.unlock(cat: snowy, totalStars: 0))  // already owned
        #expect(p.wallet.gems == 1)             // only one gem granted
        #expect(p.wallet.coins == 500)          // charged only once
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd GameCore && swift test --filter UnlockCatTests`
Expected: FAIL — `unlock(cat:totalStars:)` undefined.

- [ ] **Step 3: Implement the mutation** (append to `Catalog.swift`, inside an `extension PlayerProgress`)

```swift
extension PlayerProgress {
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
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd GameCore && swift test --filter UnlockCatTests`
Expected: PASS (4 tests).

- [ ] **Step 5: Commit**

```bash
git add GameCore/Sources/GameCore/Catalog.swift GameCore/Tests/GameCoreTests/CharacterRoomTests.swift
git commit -m "Add cat unlock mutation with one-time perk"
```

---

## Task 6: Select the active cat

**Files:**
- Modify: `GameCore/Sources/GameCore/Catalog.swift`
- Test: `GameCore/Tests/GameCoreTests/CharacterRoomTests.swift`

- [ ] **Step 1: Write the failing test** (append)

```swift
@Suite struct SetActiveCatTests {
    @Test("can select an owned cat")
    func selectOwned() {
        var p = PlayerProgress.newGame(now: Date())
        p.unlockedCats.insert("snowy")
        #expect(p.setActiveCat("snowy"))
        #expect(p.activeCatId == "snowy")
    }

    @Test("cannot select a locked cat")
    func selectLocked() {
        var p = PlayerProgress.newGame(now: Date())
        #expect(!p.setActiveCat("shadow"))
        #expect(p.activeCatId == "peach")
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd GameCore && swift test --filter SetActiveCatTests`
Expected: FAIL — `setActiveCat` undefined.

- [ ] **Step 3: Implement** (add inside the same `extension PlayerProgress` in `Catalog.swift`)

```swift
    /// Makes `id` the active cat if it is owned. Returns whether it changed.
    @discardableResult
    public mutating func setActiveCat(_ id: String) -> Bool {
        guard unlockedCats.contains(id) else { return false }
        activeCatId = id
        return true
    }
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd GameCore && swift test --filter SetActiveCatTests`
Expected: PASS (2 tests).

- [ ] **Step 5: Commit**

```bash
git add GameCore/Sources/GameCore/Catalog.swift GameCore/Tests/GameCoreTests/CharacterRoomTests.swift
git commit -m "Add setActiveCat mutation"
```

---

## Task 7: Unlock + equip decorations

**Files:**
- Modify: `GameCore/Sources/GameCore/Catalog.swift`
- Test: `GameCore/Tests/GameCoreTests/CharacterRoomTests.swift`

- [ ] **Step 1: Write the failing test** (append)

```swift
@Suite struct DecorationTests {
    @Test("buying a coin-priced room unlocks but does not auto-equip it")
    func buyRoom() {
        var p = PlayerProgress.newGame(now: Date())
        p.wallet.earn(coins: 300)
        let blue = Catalog.standard.decoration(id: "room_blue")!
        #expect(p.unlock(decoration: blue, totalStars: 0))
        #expect(p.wallet.coins == 0)
        #expect(p.unlockedDecorations.contains("room_blue"))
        #expect(p.equippedDecorations[.room] == "room_purple")  // unchanged
    }

    @Test("equipping an owned decoration fills its category slot")
    func equipOwned() {
        var p = PlayerProgress.newGame(now: Date())
        p.unlockedDecorations.insert("room_blue")
        let blue = Catalog.standard.decoration(id: "room_blue")!
        #expect(p.equip(decoration: blue))
        #expect(p.equippedDecorations[.room] == "room_blue")
    }

    @Test("cannot equip a locked decoration")
    func equipLocked() {
        var p = PlayerProgress.newGame(now: Date())
        let green = Catalog.standard.decoration(id: "room_green")!
        #expect(!p.equip(decoration: green))
        #expect(p.equippedDecorations[.room] == "room_purple")
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd GameCore && swift test --filter DecorationTests`
Expected: FAIL — `unlock(decoration:...)` / `equip(decoration:)` undefined.

- [ ] **Step 3: Implement** (add inside the same `extension PlayerProgress`)

```swift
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
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd GameCore && swift test --filter DecorationTests`
Expected: PASS (3 tests).

- [ ] **Step 5: Run the full GameCore suite**

Run: `cd GameCore && swift test`
Expected: PASS (all suites green).

- [ ] **Step 6: Commit**

```bash
git add GameCore/Sources/GameCore/Catalog.swift GameCore/Tests/GameCoreTests/CharacterRoomTests.swift
git commit -m "Add decoration unlock and equip mutations"
```

---

## Task 8: Import assets and regenerate the project

**Files:**
- Create: 9 imagesets under `App/Assets.xcassets/` (see below).

- [ ] **Step 1: Create each imageset folder + Contents.json + copy the PNG**

For each mapping below, create `App/Assets.xcassets/<name>.imageset/`, copy the source
PNG into it as `<name>.png`, and write a `Contents.json`.

Mappings (`source in Assets/` → `imageset name`):
- `Cat_peach.png` → `cat_peach`
- `Cat_Snowy.png` → `cat_snowy`
- `Cat_shadow.png` → `cat_shadow`
- `Layer_0_Room_purple.png` → `room_purple`
- `Layer_0_Room_blue.png` → `room_blue`
- `Layer_0_Room_green.png` → `room_green`
- `Layer_1_picture1.png` → `deco_picture1`
- `Layer_2_chair1.png` → `deco_chair1`
- `Layer_3_carpet1.png` → `deco_carpet1`

Run this script from the repo root:

```bash
cd /Users/dauletk/Documents/GitHub/CatPaw
while IFS=: read -r src name; do
  dir="App/Assets.xcassets/${name}.imageset"
  mkdir -p "$dir"
  cp "Assets/${src}" "${dir}/${name}.png"
  cat > "${dir}/Contents.json" <<JSON
{
  "images" : [ { "filename" : "${name}.png", "idiom" : "universal" } ],
  "info" : { "author" : "xcode", "version" : 1 }
}
JSON
done <<'MAP'
Cat_peach.png:cat_peach
Cat_Snowy.png:cat_snowy
Cat_shadow.png:cat_shadow
Layer_0_Room_purple.png:room_purple
Layer_0_Room_blue.png:room_blue
Layer_0_Room_green.png:room_green
Layer_1_picture1.png:deco_picture1
Layer_2_chair1.png:deco_chair1
Layer_3_carpet1.png:deco_carpet1
MAP
```

- [ ] **Step 2: Verify all nine imagesets exist**

Run: `ls App/Assets.xcassets | grep -E 'cat_|room_|deco_'`
Expected: 9 lines (cat_peach, cat_snowy, cat_shadow, room_blue, room_green, room_purple, deco_carpet1, deco_chair1, deco_picture1).

- [ ] **Step 3: Regenerate the Xcode project**

Run: `/Users/dauletk/.local/tools/xcodegen/bin/xcodegen generate`
Expected: "Created project at .../CatPaw.xcodeproj".

- [ ] **Step 4: Commit**

```bash
git add App/Assets.xcassets
git commit -m "Add cat, room, and decoration imagesets"
```

---

## Task 9: ProgressStore wrappers + catalog access

**Files:**
- Modify: `App/ProgressStore.swift`

- [ ] **Step 1: Add catalog + wrapper methods**

In `ProgressStore`, add a catalog property and methods near the Shop section:

```swift
    // MARK: Catalog / room

    let catalog = Catalog.standard

    var activeCat: Cat { catalog.cat(id: progress.activeCatId) ?? catalog.cats[0] }

    func isCatUnlocked(_ id: String) -> Bool { progress.unlockedCats.contains(id) }
    func canAfford(_ rule: UnlockRule) -> Bool {
        progress.canAfford(rule, totalStars: progress.totalStars)
    }

    /// The decoration equipped in `category`, resolved against the catalog.
    func equippedDecoration(_ category: DecorationCategory) -> DecorationItem? {
        guard let id = progress.equippedDecorations[category] else { return nil }
        return catalog.decoration(id: id)
    }

    @discardableResult
    func unlockCat(_ cat: Cat) -> Bool {
        let ok = progress.unlock(cat: cat, totalStars: progress.totalStars)
        if ok { save() }
        return ok
    }

    @discardableResult
    func selectCat(_ id: String) -> Bool {
        let ok = progress.setActiveCat(id)
        if ok { save() }
        return ok
    }

    @discardableResult
    func unlockDecoration(_ d: DecorationItem) -> Bool {
        let ok = progress.unlock(decoration: d, totalStars: progress.totalStars)
        if ok { save() }
        return ok
    }

    @discardableResult
    func equipDecoration(_ d: DecorationItem) -> Bool {
        let ok = progress.equip(decoration: d)
        if ok { save() }
        return ok
    }
```

- [ ] **Step 2: Verify it builds**

Run:
```bash
xcodebuild -project CatPaw.xcodeproj -scheme CatPaw -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -configuration Debug build
```
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add App/ProgressStore.swift
git commit -m "Add catalog access and cat/decoration store wrappers"
```

---

## Task 10: RoomView (the Home screen)

**Files:**
- Create: `App/RoomView.swift`

- [ ] **Step 1: Write the view**

Renders the layered room, the active cat on top, the top bar, and a character card.
A "change cat" button reports up to the parent (cat selection is its own screen).

```swift
import SwiftUI
import GameCore

/// The Home tab: the active cat living in its (decorated) room.
struct RoomView: View {
    @ObservedObject var store: ProgressStore
    var onShop: () -> Void = {}
    var onChooseCat: () -> Void = {}

    var body: some View {
        ZStack(alignment: .top) {
            roomLayers
            cat
            VStack(spacing: Theme.Spacing.md) {
                TopBarView(store: store, onShop: onShop)
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.top, Theme.Spacing.sm)
                characterCard
                    .padding(.horizontal, Theme.Spacing.lg)
                Spacer()
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    /// Background room then props, ordered by z-layer.
    private var roomLayers: some View {
        ZStack {
            ForEach(orderedDecorations, id: \.id) { deco in
                Image(deco.assetName)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
            }
        }
    }

    private var orderedDecorations: [DecorationItem] {
        DecorationCategory.allCases
            .compactMap { store.equippedDecoration($0) }
            .sorted { $0.layer < $1.layer }
    }

    private var cat: some View {
        VStack {
            Spacer()
            Image(store.activeCat.assetName)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 360)
                .padding(.bottom, 90)   // sit above the tab bar; tune via screenshot
        }
        .ignoresSafeArea()
    }

    /// "Peach · Lvl 1 · 0/20" — display-only for now (XP logic is future work).
    private var characterCard: some View {
        Button(action: onChooseCat) {
            HStack(spacing: Theme.Spacing.md) {
                Image(store.activeCat.assetName)
                    .resizable().scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(.white.opacity(0.6), lineWidth: 2))
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(store.activeCat.name).font(Theme.TextStyle.callout)
                        Spacer()
                        Text("Lvl 1").font(Theme.TextStyle.callout)
                    }
                    .foregroundStyle(Theme.textPrimary)
                    ProgressView(value: 0, total: 20)
                        .tint(Theme.playTop)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(Theme.Spacing.md)
            .surfaceCard()
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    RoomView(store: ProgressStore())
}
```

> `.surfaceCard()` is an existing modifier in `App/Components/Surfaces.swift`. If its
> signature differs, fall back to `.background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.md))`.

- [ ] **Step 2: Regenerate + build**

Run:
```bash
/Users/dauletk/.local/tools/xcodegen/bin/xcodegen generate
xcodebuild -project CatPaw.xcodeproj -scheme CatPaw -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -configuration Debug build
```
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add App/RoomView.swift
git commit -m "Add RoomView: layered room with active cat and character card"
```

---

## Task 11: CatSelectView ("CHOOSE your kitten")

**Files:**
- Create: `App/CatSelectView.swift`

- [ ] **Step 1: Write the view**

A carousel over `store.catalog.cats` with left/right chevrons, the cat image, a name
ribbon, the perk line, and a context-sensitive action button (Select / Buy / locked).

```swift
import SwiftUI
import GameCore

/// "CHOOSE your kitten" — browse cats, unlock or select the displayed one.
struct CatSelectView: View {
    @ObservedObject var store: ProgressStore
    var onClose: () -> Void = {}

    @State private var index: Int = 0

    private var cats: [Cat] { store.catalog.cats }
    private var cat: Cat { cats[index] }
    private var owned: Bool { store.isCatUnlocked(cat.id) }
    private var active: Bool { store.progress.activeCatId == cat.id }

    var body: some View {
        ZStack {
            Theme.purple.ignoresSafeArea()
            VStack(spacing: Theme.Spacing.lg) {
                header
                Spacer()
                carousel
                Spacer()
                nameRibbon
                perkLine
                actionButton
                Spacer().frame(height: Theme.Spacing.xxl)
            }
            .padding(.horizontal, Theme.Spacing.xl)
            CloseButton(action: onClose)
                .padding(Theme.Spacing.lg)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .onAppear { index = cats.firstIndex { $0.id == store.progress.activeCatId } ?? 0 }
    }

    private var header: some View {
        VStack(spacing: 0) {
            Text("CHOOSE").font(Theme.TextStyle.headingSmall)
                .foregroundStyle(Theme.textSecondary)
            Text("your kitten").font(Theme.TextStyle.title)
                .foregroundStyle(Theme.textPrimary)
        }
        .padding(.top, Theme.Spacing.xxl)
    }

    private var carousel: some View {
        HStack {
            arrow("chevron.left") { step(-1) }
            Spacer()
            Image(cat.assetName).resizable().scaledToFit()
                .frame(maxHeight: 300)
                .id(cat.id)
                .transition(.opacity)
            Spacer()
            arrow("chevron.right") { step(1) }
        }
    }

    private func arrow(_ symbol: String, _ action: @escaping () -> Void) -> some View {
        Button(action: { AudioManager.shared.play(.button); action() }) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Theme.textPrimary)
        }
        .buttonStyle(.plain)
    }

    private var nameRibbon: some View {
        Text(cat.name)
            .font(Theme.TextStyle.title)
            .foregroundStyle(Theme.textPrimary)
            .padding(.horizontal, Theme.Spacing.xxl)
            .padding(.vertical, Theme.Spacing.sm)
            .background(Theme.ribbonPink, in: Capsule())
    }

    private var perkLine: some View {
        Text(perkText)
            .font(Theme.TextStyle.caption)
            .foregroundStyle(Theme.highlight)
            .multilineTextAlignment(.center)
    }

    private var perkText: String {
        switch cat.perk {
        case let .coins(n): return "Gives \(n) coins for start game"
        case let .gems(n):  return "Gives \(n) diamond for start game"
        case let .lives(n): return "Gives +\(n) lives for start game"
        }
    }

    @ViewBuilder private var actionButton: some View {
        if active {
            Button("LET'S PLAY", action: onClose).buttonStyle(.primary(.large))
        } else if owned {
            Button("SELECT") { store.selectCat(cat.id); onClose() }
                .buttonStyle(.primary(.large))
        } else {
            Button(buyTitle) {
                if store.unlockCat(cat) { store.selectCat(cat.id); onClose() }
            }
            .buttonStyle(.primary(.large))
            .disabled(!store.canAfford(cat.unlock))
        }
    }

    private var buyTitle: String {
        switch cat.unlock {
        case .default: return "SELECT"
        case let .price(coins, gems):
            if gems > 0 { return "BUY · \(gems) 💎" }
            return "BUY · \(coins) 🪙"
        case let .stars(n): return "UNLOCK AT \(n) ★"
        }
    }

    private func step(_ delta: Int) {
        withAnimation(.snappy) {
            index = (index + delta + cats.count) % cats.count
        }
    }
}

#Preview {
    CatSelectView(store: ProgressStore())
}
```

> `CloseButton` and `.buttonStyle(.primary(.large))` already exist in `App/Components/`.
> The perk strings mirror the design screenshots.

- [ ] **Step 2: Regenerate + build**

Run:
```bash
/Users/dauletk/.local/tools/xcodegen/bin/xcodegen generate
xcodebuild -project CatPaw.xcodeproj -scheme CatPaw -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -configuration Debug build
```
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add App/CatSelectView.swift
git commit -m "Add CatSelectView carousel with unlock/select actions"
```

---

## Task 12: TabBar + MainTabView + StubTabView, wired into RootView

**Files:**
- Create: `App/Components/TabBar.swift`, `App/StubTabView.swift`, `App/MainTabView.swift`
- Modify: `App/RootView.swift`

- [ ] **Step 1: Create the TabBar component**

`App/Components/TabBar.swift`:

```swift
import SwiftUI

/// The five hub destinations shown in the bottom bar.
enum HubTab: CaseIterable {
    case paw, trophy, home, mail, chat

    /// SF Symbol fallback (custom PNG icons can replace these later).
    var symbol: String {
        switch self {
        case .paw: return "pawprint.fill"
        case .trophy: return "trophy.fill"
        case .home: return "house.fill"
        case .mail: return "envelope.fill"
        case .chat: return "bubble.left.fill"
        }
    }
}

/// Bottom navigation bar built on design-system tokens.
struct TabBar: View {
    @Binding var selection: HubTab

    var body: some View {
        HStack {
            ForEach(HubTab.allCases, id: \.self) { tab in
                Button {
                    AudioManager.shared.play(.button)
                    HapticManager.shared.play(.button)
                    selection = tab
                } label: {
                    Image(systemName: tab.symbol)
                        .font(.system(size: tab == .home ? 26 : 20, weight: .semibold))
                        .foregroundStyle(selection == tab ? Theme.gold : Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, Theme.Spacing.md)
        .padding(.horizontal, Theme.Spacing.lg)
        .background(Theme.purple, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .stroke(Theme.purpleBorder, lineWidth: Theme.Stroke.thin)
        )
        .padding(.horizontal, Theme.Spacing.md)
    }
}

#Preview {
    ZStack { Theme.screenGradient.ignoresSafeArea()
        VStack { Spacer(); TabBar(selection: .constant(.home)) } }
}
```

- [ ] **Step 2: Create StubTabView**

`App/StubTabView.swift`:

```swift
import SwiftUI

/// Placeholder for hub tabs not yet built (Trophy / Mail / Chat).
struct StubTabView: View {
    var title: String
    var body: some View {
        ZStack {
            Theme.screenGradient.ignoresSafeArea()
            VStack(spacing: Theme.Spacing.md) {
                Text(title).font(Theme.TextStyle.title)
                Text("Coming soon").font(Theme.TextStyle.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .foregroundStyle(Theme.textPrimary)
        }
    }
}

#Preview { StubTabView(title: "Trophy") }
```

- [ ] **Step 3: Create MainTabView**

`App/MainTabView.swift`. It owns the selected tab and forwards level/shop intents to
`RootView` (which still presents `GameView` and `ShopView`). The cat-select screen is
presented as a fullscreen cover from here.

```swift
import SwiftUI
import GameCore

/// The home hub: a bottom tab bar over the room / map / placeholder tabs.
struct MainTabView: View {
    @ObservedObject var store: ProgressStore
    var availableLevels: Int
    var onShop: () -> Void
    var onSelectLevel: (Int) -> Void

    @State private var tab: HubTab = .home
    @State private var showCatSelect = false

    var body: some View {
        ZStack(alignment: .bottom) {
            content
            TabBar(selection: $tab)
                .padding(.bottom, Theme.Spacing.xs)
        }
        .fullScreenCover(isPresented: $showCatSelect) {
            CatSelectView(store: store, onClose: { showCatSelect = false })
        }
    }

    @ViewBuilder private var content: some View {
        switch tab {
        case .home:
            RoomView(store: store, onShop: onShop, onChooseCat: { showCatSelect = true })
        case .paw:
            LevelMapView(store: store, availableLevels: availableLevels,
                         onShop: onShop, onSelectLevel: onSelectLevel)
        case .trophy: StubTabView(title: "Trophy")
        case .mail:   StubTabView(title: "Mail")
        case .chat:   StubTabView(title: "Chat")
        }
    }
}

#Preview {
    MainTabView(store: ProgressStore(), availableLevels: 10,
                onShop: {}, onSelectLevel: { _ in })
}
```

- [ ] **Step 4: Wire RootView to show MainTabView instead of LevelMapView**

In `App/RootView.swift`, replace the `.map` case body. The old `.map` case wrapped
`LevelMapView` directly; now wrap `MainTabView` (which contains the map as a tab). Keep
the `LevelStartModal` overlay and the `.shop` / `.playing` cases unchanged.

Replace:

```swift
        case .map:
            ZStack {
                LevelMapView(
                    store: store,
                    availableLevels: Self.availableLevels,
                    onShop: { AudioManager.shared.play(.button); HapticManager.shared.play(.button); screen = .shop },
                    onSelectLevel: { level in AudioManager.shared.play(.button); HapticManager.shared.play(.button); pendingLevel = level }
                )
                if let level = pendingLevel {
```

with:

```swift
        case .map:
            ZStack {
                MainTabView(
                    store: store,
                    availableLevels: Self.availableLevels,
                    onShop: { AudioManager.shared.play(.button); HapticManager.shared.play(.button); screen = .shop },
                    onSelectLevel: { level in AudioManager.shared.play(.button); HapticManager.shared.play(.button); pendingLevel = level }
                )
                if let level = pendingLevel {
```

(Everything from `if let level = pendingLevel {` onward stays as-is.)

- [ ] **Step 5: Regenerate + build**

Run:
```bash
/Users/dauletk/.local/tools/xcodegen/bin/xcodegen generate
xcodebuild -project CatPaw.xcodeproj -scheme CatPaw -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -configuration Debug build
```
Expected: BUILD SUCCEEDED.

- [ ] **Step 6: Commit**

```bash
git add App/Components/TabBar.swift App/StubTabView.swift App/MainTabView.swift App/RootView.swift
git commit -m "Add hub tab bar and route splash into the room"
```

---

## Task 13: Visual verification on the simulator

**Files:** none (verification only). Follow the CLAUDE.md screenshot workflow.

- [ ] **Step 1: Boot a simulator and install**

```bash
xcrun simctl boot "iPhone 15" 2>/dev/null || true
xcodebuild -project CatPaw.xcodeproj -scheme CatPaw -sdk iphonesimulator \
  -destination 'platform=iOS Simulator,name=iPhone 15' -configuration Debug build
APP=$(find ~/Library/Developer/Xcode/DerivedData -path '*Debug-iphonesimulator/CatPaw.app' -maxdepth 6 2>/dev/null | head -1)
xcrun simctl uninstall booted com.dakacom.catpaw 2>/dev/null || true
xcrun simctl install booted "$APP"
xcrun simctl launch booted com.dakacom.catpaw
```

- [ ] **Step 2: Screenshot the room (Home tab)**

Tap PLAY on the splash first if needed (or temporarily set `RootView.screen = .map`,
**uninstall + reinstall**, then revert per CLAUDE.md). Capture:

```bash
xcrun simctl io booted screenshot /tmp/room.png
```
Expected: purple room background, cat centered above the tab bar, top bar + character
card up top, five-icon tab bar at the bottom with Home highlighted.

- [ ] **Step 3: Screenshot the cat-select screen**

Tap the character card to open "CHOOSE your kitten", then:

```bash
xcrun simctl io booted screenshot /tmp/catselect.png
```
Expected: header, a cat with left/right chevrons, pink name ribbon, perk line, action button.

- [ ] **Step 4: Adjust layout if needed**

If the cat sits too low/high or layers misalign, tune `RoomView` (`frame(maxHeight:)`,
`.padding(.bottom:)`) and re-screenshot. Repeat until it matches the design screenshots.

- [ ] **Step 5: Revert any temporary `RootView.screen` change** and confirm it is `.splash`.

- [ ] **Step 6: Commit any layout tweaks**

```bash
git add App/RoomView.swift
git commit -m "Tune room layout to match design"
```

---

## Self-Review Notes

- **Spec coverage:** navigation hub (Tasks 12), room with layered decorations + active cat
  (Task 10), cat selection with unlock/select + one-time perk (Tasks 5–6, 11), combined
  economy via `UnlockRule` (Task 1, used in 5/7), decoration data model + equip (Tasks 2–3,7),
  backward-compatible save (Task 4), asset integration (Task 8). The decoration **editor** UI
  and clothing/XP are explicitly Phase 2/3 — not in this plan.
- **Type consistency:** `unlock(cat:totalStars:)`, `unlock(decoration:totalStars:)`,
  `equip(decoration:)`, `setActiveCat(_:)`, `canAfford(_:totalStars:)` are used identically in
  GameCore tests and the `ProgressStore` wrappers. Asset names in `Catalog` match the imageset
  names created in Task 8.
- **Risk:** exact cat sprite placement in the room is eyeballed — Task 13 budgets iteration.
  If `.surfaceCard()` / button-style signatures differ from assumptions, the inline fallbacks
  note what to use.
```
