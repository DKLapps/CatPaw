# CatPaw — Next Steps (session handoff)

A native iOS match-3 game ("CAT PAW's"). This doc captures the current state and
the remaining work so any session can continue. Last updated after commit
`e4ff0b0`.

## Architecture (recap)

- **`GameCore/`** — pure-Swift SwiftPM package, all game logic, fully TDD'd
  (**87 tests**). No SpriteKit/UIKit.
- **`App/`** — SwiftUI screens + a SpriteKit `GameScene` for the board.
- Xcode project is generated from `project.yml` (NOT checked in).

## Build / test / run

```sh
cd GameCore && swift test                                   # logic tests
/Users/dauletk/.local/tools/xcodegen/bin/xcodegen generate  # regenerate after adding files
xcodebuild -project CatPaw.xcodeproj -scheme CatPaw -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -configuration Debug build
```

To screenshot a screen during dev, temporarily set `RootView.screen` initial value
(`.splash` / `.map` / `.shop` / `.playing(levelIndex:)`), build, **uninstall+install**
(simctl `launch` alone foregrounds a stale instance), screenshot, then revert to `.splash`.

## What's DONE

Stages 1–5 substantially complete:
- Core match-3 (board, matches, gravity, cascades, scoring, special pieces:
  striped/bomb/colour bomb, blast chaining, cascade safety cap).
- Levels: JSON `LevelConfig`, goals (collect type, clear ice), **moves OR timed**
  limits, stars, win/lose. 3 levels authored (`App/Levels/level_001..003.json`).
- Meta: coins+gems wallet, lives (30-min regen), `PlayerProgress` Codable save
  (`ProgressStore` → Documents/progress.json), shop (buy boosters/lives, StoreKit
  gem packs), in-game boosters (hammer/shuffle) + pre-level boosts (extraMoves/bombStart).
- Screens: splash, level **map** (real painted bg, scrollable, nodes on path),
  level start modal (boost selection), board + HUD, win/lose modal (Next Level
  primary), shop. Non-functional nav (tab bar, settings gear) hidden.
- **Design pass**: Titan One font (`App/Theme.swift`, registered at runtime),
  exact Figma palette, **PNG art** for tiles (with shadows), currency icons
  (coin/gem/heart), map background + node platform/pin.
- **Audio**: `AudioManager` (AVFoundation) — SFX (match/invalid/boost/win/lose/button)
  + looping music. User's mp3s in `App/Audio/`. Toggleable + persisted via
  `SettingsView` (gear on the map top bar).
- **Match juice** (`GameScene` "Juice / effects" section, no assets): all tiles
  now live under a `worldNode` so the board can be **shaken** (intensity scales
  with clear size); matched tiles **pop** (scale overshoot) and **burst** into
  additive sparks tinted to the tile colour (procedural `sparkTexture`); a
  floating **"+N"** rises from each cleared cluster; falling tiles **ease-in +
  squash** on landing.
- **Haptics**: `HapticManager` (mirrors `AudioManager` — persisted toggle in
  Settings) fires on match/invalid/win/lose/boost/button. Wired alongside every
  `AudioManager.shared.play` site + UI buttons. No-op on simulator.
- **Design audit (font + elements)**: ALL readable text now uses the single
  `Theme.titan` (Titan One) face — the remaining `.font(.system…)` calls are
  only SF Symbols / emoji. Shared `CloseButton` (white-on-pink X) replaces 3
  divergent close styles; booster-slot gold / count-badge red / shop greens are
  now `Theme` constants (`boosterSlot`, `badge`, `buyGreen`, `selectGreen`)
  instead of per-view hardcoded RGB.

## Asset pipeline (IMPORTANT gotchas)

- **`figma.com` is unreachable from the shell** (curl times out; github.com works).
  The Figma MCP works for READING (colors/sizes via `get_design_context`,
  `get_variable_defs`) but asset-URL downloads fail. → **User exports PNG into
  `Assets/`**; integrate from there.
- **Export as PNG @3x, transparent**, cropped to content, **no baked text/numbers**
  for dynamic elements (Xcode's SVG importer drops shadow/blur filters; PNG is faithful).
- Add assets as `App/Assets.xcassets/<name>.imageset` (single "universal" PNG,
  sized in code via `.resizable()`); SpriteKit tiles load via `UIImage(named:)` →
  `SKTexture` (cached in `GameScene.textureCache`).
- Adding `.xcassets` requires an `AppIcon.appiconset` (placeholder present).
- Map node placement: `tools/path_sampler.swift` samples the painted path centre
  per y-fraction — rerun it when the map art changes.

## REMAINING WORK

### A. No new assets needed — ✅ DONE
1. ✅ **Goal chips** now render real `tile_*` art for collect goals (HUD +
   start modal) via the shared `SymbolIcon` view; ice still falls back to 🧊
   until ice art exists (B5). `GameScene.pushHUD`/`LevelStartModal` emit
   `TileAppearance.assetName`; `SymbolIcon` picks image-vs-emoji per symbol.
2. ✅ **Settings/sound toggle**: `AudioManager` is now an `ObservableObject`
   persisting `soundEnabled`/`musicEnabled` to `UserDefaults` (music starts/
   stops live). New `SettingsView` card, opened by a gear in `TopBarView`
   (overlay in `LevelMapView`).
3. ✅ **Shop currency icons**: coin/gem/heart balances + rows use
   `icon_coin`/`icon_gem`/`icon_heart` via `SymbolIcon`. Hammer/shuffle rows
   and the price-capsule glyphs stay emoji until booster art lands (B6).

### B. Need art from the user (PNG @3x transparent)
4. **Special-piece art**: striped (H/V), bomb, colour bomb → render on tiles in
   `GameScene.makeTileNode` (currently a white ring + emoji badge `↔ ↕ 💥 ✦`).
5. **Ice / obstacle art** (`ice`) → replace the 🧊 emoji overlay in `GameScene.makeIceNode`.
6. **Booster icons**: `booster_hammer`, `booster_shuffle`, `boost_bomb` → replace
   emoji in `GameView.BoosterBar` and `LevelStartModal` boost slots.
7. ✅ **App icon** done (`AppIcon.appiconset` filled, commit `5407d02`).
8. (Optional) **Lives chip** "+" and the boost-slot "lock"/"key"/"portal" icons if
   the design wants them; currently SF Symbols / styled.
9. ✅ **Animated map decorations** done. User supplied a **clean `Map.png`**
   (decorations removed; same 2556×4527 size so node `pathPoints` still line up)
   plus separate sprites (`Assets/{Butterfly,Tree1,Tree2,Grass,Flower1,Flower2,
   Flowers,Leaves,Clew}.png` → `deco_*` imagesets; a single `Butterfly.png` is
   placed 5× as independently-flying butterflies — the earlier `Butterflys.png`
   flock is unused). `LevelMapView` now has an
   "Animated scenery" section: a `Deco` list placed in map fractions (rendered
   over the map, behind the tappable nodes) animated by a `DecorationView` —
   `sway` (rotation from base), `bob` (offset), `butterfly` (chaotic wander via
   `TimelineView(.animation)` summing incommensurate sines + `scaleEffect(x:)`
   wing-flap; each gets a distinct `seed`), and `still` (no motion — yarn ball &
   bottom foliage frame). **Gotcha:** the map is zoomed 2.1× and centred, so only
   the band **x∈[0.26,0.74]** is ever on-screen — keep decoration x in that
   range. Indices give the `ForEach` stable identity so parent re-renders don't
   restart the loops. Map scroll bounce is disabled app-wide via
   `UIScrollView.appearance().bounces = false` in `CatPawApp.init` (the map is
   the only scroll view) so overscroll never reveals the flat background.
   **Map layout:** `LevelMapView.pathPoints` now has **10 node slots**, re-sampled
   on the clean map by `tools/path_sampler.swift` (the bridge carries 2 nodes; the
   river gap y≈0.56–0.63 is skipped). `zoom` lowered 2.1→1.7 so the castle + the
   FINISH sign clear the top. All 10 slots are now authored & playable (C9).

### C. Bigger / later
9. ✅ **10 levels authored** (`level_001..010.json`, `RootView.availableLevels =
   10`). Difficulty ramps: L4 single high-count collect, L5 timed dual-collect,
   L6 collect+ice, L7–8 introduce `whitePaw` (6 types), L9–10 are **7×7** boards
   (L10 boss: collect 30 + clear 10 ice). Verified — all decode, ice in-bounds,
   goals spawnable, boards generate/resolve, 7×7 renders in the sim. For an even
   longer map, the user provides a taller map PNG and we extend
   `LevelMapView.pathPoints` (rerun `path_sampler.swift`).
10. **Real StoreKit IAP** — `CatPaw.storekit` config works only via the Xcode
    scheme (simctl shows "gem packs unavailable"). For production, set up products
    in App Store Connect.
11. (Optional) Game Center / leaderboards.

## Key files

- Logic: `GameCore/Sources/GameCore/*` (GameEngine, LevelSession, BoosterInventory,
  Shop, Wallet, LivesManager, PlayerProgress, BoardShuffler, MatchClassifier, …).
- App: `App/RootView.swift` (nav), `GameScene.swift` (board), `GameView.swift`
  (HUD/result/boosters), `LevelMapView.swift`, `LevelStartModal.swift`, `ShopView.swift`,
  `TopBarView.swift`, `ProgressStore.swift`, `AudioManager.swift`, `Theme.swift`,
  `TileAppearance.swift`, `Levels/*.json`.
- Source assets the user drops in: `Assets/*.png`, `Assets/Audio/*.mp3`.
