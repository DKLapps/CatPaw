# Phase 2: Decoration Editor — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Let the player open a room editor, browse decoration variants per category, buy locked ones (combined coins/stars economy), and equip them with a live preview.

**Architecture:** All meta logic already exists and is tested in GameCore (`unlock(decoration:)`, `equip`, `canAfford`). Phase 2 is App-layer UI: extract a shared `RoomCanvasView` (layered room + cat) so the editor and `RoomView` render identically, then add `DecorationEditorView` (live room behind a bottom editing panel) opened from a "decorate" button on the room. One tiny tested GameCore helper exposes the variants per category to the picker.

**Tech Stack:** Swift (GameCore, Swift Testing), SwiftUI, XcodeGen, iOS Simulator.

**Spec:** `docs/superpowers/specs/2026-06-17-character-room-decorations-design.md`

---

## File Structure

GameCore (modify): `GameCore/Sources/GameCore/Catalog.swift` — add `variants(for:)`.
GameCore (modify): `GameCore/Tests/GameCoreTests/CatalogTests.swift` — test it.
App (create): `App/RoomCanvasView.swift` — shared layered room + cat renderer.
App (create): `App/DecorationEditorView.swift` — the editor.
App (modify): `App/RoomView.swift` — use `RoomCanvasView`; add a decorate button + present editor.
App (modify): `App/ProgressStore.swift` — add `isDecorationUnlocked(_:)`.

---

## Task 1: GameCore — variants per category

**Files:**
- Modify: `GameCore/Sources/GameCore/Catalog.swift`
- Test: `GameCore/Tests/GameCoreTests/CatalogTests.swift`

- [ ] **Step 1: Write the failing test** (append to `CatalogTests.swift`)

```swift
@Suite struct CatalogVariantsTests {
    @Test("variants(for:) returns only that category, preserving catalog order")
    func variantsFiltered() {
        let rooms = Catalog.standard.variants(for: .room).map(\.id)
        #expect(rooms == ["room_purple", "room_blue", "room_green"])
        let chairs = Catalog.standard.variants(for: .chair).map(\.id)
        #expect(chairs == ["deco_chair1"])
    }

    @Test("editable categories exclude none and cover all slots")
    func editableCategories() {
        #expect(Catalog.editableCategories == [.room, .picture, .chair, .carpet])
    }
}
```

- [ ] **Step 2: Run to verify it fails**

Run: `cd GameCore && swift test --filter CatalogVariantsTests`
Expected: FAIL — `variants(for:)` / `editableCategories` undefined.

- [ ] **Step 3: Implement** (add to `Catalog` struct in `Catalog.swift`)

```swift
    /// Decorations in `category`, in catalog order.
    public func variants(for category: DecorationCategory) -> [DecorationItem] {
        decorations.filter { $0.category == category }
    }

    /// Categories shown as editor tabs, in display order.
    public static let editableCategories: [DecorationCategory] = DecorationCategory.allCases
```

- [ ] **Step 4: Run to verify it passes**

Run: `cd GameCore && swift test --filter CatalogVariantsTests`
Expected: PASS (2 tests).

- [ ] **Step 5: Run the whole suite**

Run: `cd GameCore && swift test`
Expected: PASS (all green).

- [ ] **Step 6: Commit**

```bash
git add GameCore && git commit -m "Add Catalog.variants(for:) and editableCategories"
```

---

## Task 2: ProgressStore — isDecorationUnlocked

**Files:** Modify `App/ProgressStore.swift`.

- [ ] **Step 1: Add the helper** (next to `isCatUnlocked`)

```swift
    func isDecorationUnlocked(_ id: String) -> Bool { progress.unlockedDecorations.contains(id) }
```

- [ ] **Step 2: Commit** (build happens in Task 4)

```bash
git add App/ProgressStore.swift && git commit -m "Add isDecorationUnlocked store helper"
```

---

## Task 3: Extract RoomCanvasView (shared room renderer)

**Files:** Create `App/RoomCanvasView.swift`; modify `App/RoomView.swift`.

- [ ] **Step 1: Create `App/RoomCanvasView.swift`**

```swift
import SwiftUI
import GameCore

/// The visual room: equipped decoration layers (ordered by z-layer) with the
/// active cat on top. Shared by `RoomView` and the decoration editor so both
/// render identically. Contains no HUD.
struct RoomCanvasView: View {
    @ObservedObject var store: ProgressStore
    /// Hide the cat (e.g. when previewing room-only changes). Defaults to shown.
    var showCat: Bool = true

    var body: some View {
        ZStack {
            ForEach(orderedDecorations, id: \.id) { deco in
                Image(deco.assetName)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
            }
            if showCat {
                VStack {
                    Spacer()
                    Image(store.activeCat.assetName)
                        .resizable()
                        .scaledToFit()
                        .frame(maxHeight: 360)
                        .padding(.bottom, 90)
                }
                .ignoresSafeArea()
            }
        }
    }

    private var orderedDecorations: [DecorationItem] {
        DecorationCategory.allCases
            .compactMap { store.equippedDecoration($0) }
            .sorted { $0.layer < $1.layer }
    }
}

#Preview {
    RoomCanvasView(store: ProgressStore())
}
```

- [ ] **Step 2: Refactor `RoomView` to use it**

In `App/RoomView.swift`, replace the `roomLayers`, `orderedDecorations`, and `cat`
members and their use in `body` with a single `RoomCanvasView`. The new `body`:

```swift
    var body: some View {
        ZStack(alignment: .top) {
            RoomCanvasView(store: store)
            VStack(spacing: Theme.Spacing.md) {
                TopBarView(store: store, onShop: onShop)
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.top, Theme.Spacing.sm)
                characterCard
                    .padding(.horizontal, Theme.Spacing.lg)
                Spacer()
                decorateButton
                    .padding(.bottom, 120)   // clear the tab bar
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .fullScreenCover(isPresented: $showEditor) {
            DecorationEditorView(store: store, onClose: { showEditor = false })
        }
    }
```

Add the state and button to `RoomView`:

```swift
    @State private var showEditor = false

    private var decorateButton: some View {
        Button {
            AudioManager.shared.play(.button); HapticManager.shared.play(.button)
            showEditor = true
        } label: {
            Label("Decorate", systemImage: "paintbrush.pointed.fill")
                .font(Theme.TextStyle.callout)
        }
        .buttonStyle(.secondary(.medium))
    }
```

Delete the now-unused `roomLayers`, `orderedDecorations`, and `cat` computed
properties from `RoomView` (they live in `RoomCanvasView` now).

- [ ] **Step 3: Commit** (build in Task 4 after the editor exists)

```bash
git add App/RoomCanvasView.swift App/RoomView.swift
git commit -m "Extract RoomCanvasView; add decorate button to RoomView"
```

---

## Task 4: DecorationEditorView

**Files:** Create `App/DecorationEditorView.swift`.

The editor shows the live room (`RoomCanvasView`, which reflects equips instantly
because it reads the store) behind a bottom panel: a category selector and a
horizontal row of variant thumbnails. Tapping an owned variant equips it; tapping a
locked one buys it (if affordable) then equips.

- [ ] **Step 1: Write the view**

```swift
import SwiftUI
import GameCore

/// Edit the room: pick a category, then buy/equip a decoration variant.
struct DecorationEditorView: View {
    @ObservedObject var store: ProgressStore
    var onClose: () -> Void = {}

    @State private var category: DecorationCategory = .room

    var body: some View {
        ZStack(alignment: .bottom) {
            RoomCanvasView(store: store)
                .ignoresSafeArea()
            topBar
            panel
        }
    }

    private var topBar: some View {
        HStack {
            TopBarView(store: store)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Theme.Spacing.lg)
        .padding(.top, Theme.Spacing.sm)
        .frame(maxHeight: .infinity, alignment: .top)
        .overlay(alignment: .topTrailing) {
            CloseButton(action: onClose).padding(Theme.Spacing.lg)
        }
    }

    private var panel: some View {
        VStack(spacing: Theme.Spacing.md) {
            categoryTabs
            variantРow
        }
        .padding(Theme.Spacing.md)
        .background(Theme.purple.opacity(0.96), in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .stroke(Theme.purpleBorder, lineWidth: Theme.Stroke.thin)
        )
        .padding(.horizontal, Theme.Spacing.md)
        .padding(.bottom, Theme.Spacing.xl)
    }

    private var categoryTabs: some View {
        HStack(spacing: Theme.Spacing.sm) {
            ForEach(Catalog.editableCategories, id: \.self) { cat in
                Button {
                    AudioManager.shared.play(.button)
                    category = cat
                } label: {
                    Text(label(cat))
                        .font(Theme.TextStyle.caption)
                        .foregroundStyle(category == cat ? Theme.purple : Theme.textPrimary)
                        .padding(.vertical, Theme.Spacing.xs)
                        .frame(maxWidth: .infinity)
                        .background(category == cat ? Theme.gold : Theme.surface,
                                    in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var variantРow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Theme.Spacing.md) {
                ForEach(store.catalog.variants(for: category)) { item in
                    thumbnail(item)
                }
            }
            .padding(.horizontal, Theme.Spacing.xs)
        }
    }

    private func thumbnail(_ item: DecorationItem) -> some View {
        let owned = store.isDecorationUnlocked(item.id)
        let equipped = store.progress.equippedDecorations[item.category] == item.id
        let affordable = store.canAfford(item.unlock)
        return Button {
            tap(item, owned: owned, affordable: affordable)
        } label: {
            VStack(spacing: 4) {
                Image(item.assetName)
                    .resizable().scaledToFit()
                    .frame(width: 72, height: 72)
                    .padding(6)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: Theme.Radius.sm))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.sm)
                            .stroke(equipped ? Theme.selectGreen : .clear,
                                    lineWidth: Theme.Stroke.select)
                    )
                    .overlay(alignment: .topTrailing) {
                        if !owned {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(5)
                                .background(Theme.badge, in: Circle())
                                .offset(x: 4, y: -4)
                        }
                    }
                Text(priceLabel(item, owned: owned))
                    .font(Theme.TextStyle.footnote)
                    .foregroundStyle(owned ? Theme.textSecondary
                                     : (affordable ? Theme.highlight : Theme.textMuted))
            }
            .opacity(owned || affordable ? 1 : Theme.Opacity.disabled)
        }
        .buttonStyle(.plain)
        .disabled(!owned && !affordable)
    }

    private func tap(_ item: DecorationItem, owned: Bool, affordable: Bool) {
        AudioManager.shared.play(.button); HapticManager.shared.play(.button)
        if owned {
            store.equipDecoration(item)
        } else if affordable, store.unlockDecoration(item) {
            store.equipDecoration(item)
        }
    }

    private func label(_ c: DecorationCategory) -> String {
        switch c {
        case .room: return "Room"
        case .picture: return "Picture"
        case .chair: return "Chair"
        case .carpet: return "Carpet"
        }
    }

    private func priceLabel(_ item: DecorationItem, owned: Bool) -> String {
        if owned { return "Owned" }
        switch item.unlock {
        case .default: return "Free"
        case let .price(coins, gems): return gems > 0 ? "\(gems) 💎" : "\(coins) 🪙"
        case let .stars(n): return "\(n) ★"
        }
    }
}

#Preview {
    DecorationEditorView(store: ProgressStore())
}
```

> Note: the two member names `variantРow` / `variantРow` use a normal ASCII "Row".
> Type them as plain `variantRow`. (If copy/paste introduced a non-ASCII char, rename
> to `variantRow` consistently in both the declaration and its use in `panel`.)

- [ ] **Step 2: Regenerate + build**

Run:
```bash
/Users/dauletk/.local/tools/xcodegen/bin/xcodegen generate
xcodebuild -project CatPaw.xcodeproj -scheme CatPaw -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -configuration Debug build 2>&1 \
  | grep -E "error:|BUILD SUCCEEDED|BUILD FAILED"
```
Expected: BUILD SUCCEEDED.

- [ ] **Step 3: Commit**

```bash
git add App/DecorationEditorView.swift CatPaw.xcodeproj
git commit -m "Add DecorationEditorView with category tabs and buy/equip picker"
```

---

## Task 5: Visual verification

**Files:** none. Follow the CLAUDE.md screenshot workflow.

- [ ] **Step 1: Temporarily set `RootView.screen = .map`** and build/install/launch:

```bash
APP=$(find ~/Library/Developer/Xcode/DerivedData -path '*Debug-iphonesimulator/CatPaw.app' -maxdepth 6 2>/dev/null | head -1)
xcrun simctl terminate booted com.dakacom.catpaw 2>/dev/null || true
xcrun simctl uninstall booted com.dakacom.catpaw 2>/dev/null || true
xcrun simctl install booted "$APP"; xcrun simctl launch booted com.dakacom.catpaw
sleep 3; xcrun simctl io booted screenshot /tmp/room_decorate.png
```
Expected: the room now shows a "Decorate" button above the tab bar.

- [ ] **Step 2: Temporarily present the editor** — set `RoomView.showEditor = true`
default, rebuild/reinstall, screenshot:

```bash
xcrun simctl io booted screenshot /tmp/editor.png
```
Expected: live room behind a bottom panel — category tabs (Room/Picture/Chair/Carpet)
and a horizontal row of thumbnails; the equipped one has a green outline, locked ones a
lock badge + price.

- [ ] **Step 3: Verify equip works visually** — change the default `category` to a few
values, or rely on the live preview reflecting the equipped item's green outline.

- [ ] **Step 4: Revert temporaries** — `RootView.screen = .splash` and
`RoomView.showEditor = false`. Rebuild to confirm BUILD SUCCEEDED.

- [ ] **Step 5: Commit any tweaks**

```bash
git add App && git commit -m "Tune decoration editor layout"
```

---

## Self-Review Notes

- **Spec coverage:** editor with category slots (Task 4), buy/equip combined economy
  (Task 4 via store wrappers + GameCore, already tested), live preview (shared
  `RoomCanvasView`, Task 3), entry from the room (Task 3 decorate button). Clothing/XP
  remain Phase 3.
- **Type consistency:** `variants(for:)`, `editableCategories`, `isDecorationUnlocked`,
  `equipDecoration`, `unlockDecoration`, `canAfford` match GameCore + store definitions.
- **Risk:** watch for a non-ASCII character in `variantRow` if copied — Task 4 note flags it.
```
