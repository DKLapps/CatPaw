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
  + looping music. User's mp3s in `App/Audio/`.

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

### A. No new assets needed (can do now)
1. **Goal chips** in HUD (`GameScene.pushHUD` → `GoalChip`) and the start modal
   currently use emoji glyphs (`TileAppearance.glyph`). Swap to the real tile
   images (`tile_*` assets) for collect goals, and an ice image once available.
2. **Settings/sound toggle**: `AudioManager` has `soundEnabled`/`musicEnabled`
   flags but no UI. Add a small settings entry (the gear was removed) to toggle
   music/SFX, persisted.
3. **Shop row symbols** still emoji (🔨🔀❤️💎) — use the real icons where they exist
   (coin/gem/heart done in top bar; reuse in shop).

### B. Need art from the user (PNG @3x transparent)
4. **Special-piece art**: striped (H/V), bomb, colour bomb → render on tiles in
   `GameScene.makeTileNode` (currently a white ring + emoji badge `↔ ↕ 💥 ✦`).
5. **Ice / obstacle art** (`ice`) → replace the 🧊 emoji overlay in `GameScene.makeIceNode`.
6. **Booster icons**: `booster_hammer`, `booster_shuffle`, `boost_bomb` → replace
   emoji in `GameView.BoosterBar` and `LevelStartModal` boost slots.
7. **App icon** `1024×1024 PNG` (no alpha) → fill `AppIcon.appiconset`.
8. (Optional) **Lives chip** "+" and the boost-slot "lock"/"key"/"portal" icons if
   the design wants them; currently SF Symbols / styled.

### C. Bigger / later
9. **More levels** (content) — author `level_004+.json`; the map currently has 6
   node slots on one screen. For a **longer map**, the user provides a taller map
   PNG and we extend `LevelMapView.pathPoints` (rerun `path_sampler.swift`).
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
