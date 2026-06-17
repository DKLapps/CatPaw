# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

CatPaw is a native iOS match-3 game ("CAT PAW's") — SwiftUI + SpriteKit, no third-party game engine.

## Workflow

**Work directly on `main`. Do NOT create feature branches.** Commit all changes straight to
`main` (this overrides the default "branch before committing" behavior — the user has explicitly
opted out of branches for this repo).

## Commands

```sh
# Logic tests (GameCore is a standalone SwiftPM package — the fast inner loop)
cd GameCore && swift test
cd GameCore && swift test --filter MatchFinder          # one suite
cd GameCore && swift test --filter "detects a vertical run of three"   # one test

# Regenerate the Xcode project after adding/removing files or resources.
# The .xcodeproj is generated from project.yml and is NOT committed.
# XcodeGen is installed portably (no Homebrew on this machine):
/Users/dauletk/.local/tools/xcodegen/bin/xcodegen generate

# Build the app for the simulator
xcodebuild -project CatPaw.xcodeproj -scheme CatPaw -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -configuration Debug build

# NOTE: the Bash working directory persists between calls — after `cd GameCore`, later
# xcodebuild/xcodegen calls still run from GameCore/. Use absolute paths or cd back to repo root.
```

To visually verify a specific screen on the simulator, temporarily change the initial
value of `RootView.screen` (`.splash` / `.map` / `.shop` / `.playing(levelIndex:)`), then
**uninstall + install** before launching — `simctl launch` alone re-foregrounds a stale
instance and shows the old screen. Always revert `RootView.screen` to `.splash` afterward.
The bundle id is `com.dakacom.catpaw` (install/launch/`io screenshot` via `simctl`). The map is a
tall scroll view: temporarily flip `LevelMapView.defaultScrollAnchor(.top/.bottom)` to capture
its top (castle) vs bottom (START) in a static screenshot.

## Architecture

Two layers with a hard boundary — internalize this before changing gameplay:

- **`GameCore/`** — a pure-Swift SwiftPM package with **zero** SpriteKit/UIKit imports. All
  game rules live here and are exhaustively unit-tested (TDD). It is **deterministic**: the
  engine is synchronous and never reads wall-clock time or system randomness directly.
- **`App/`** — the iOS app. SwiftUI for menus/HUD/modals; a single SpriteKit `GameScene`
  renders the board. The app is a *view* of GameCore — it must not contain game rules.

### The engine-returns-steps pattern (most important)

`GameEngine.attemptSwap` / `removeTile` mutate the board and **return an ordered list of
`ResolutionStep`s** (each: cleared cells, cleared-by-type counts, score gained, the
`boardAfter`). `GameScene` does not compute gameplay — it *plays back* those steps as
animations. When adding mechanics, put the logic in GameCore returning richer steps, and
animate in the scene.

`GameScene` animates a step by **reconciling** node positions against `boardAfter` per
column (matched tiles fade, survivors slide to new rows, only genuinely new tiles drop in).
Never rebuild the whole board mid-cascade — that reads as "the grid was replaced".

### Determinism via injection (why tests are reliable)

Randomness and time are always injected, never ambient:
- Tile spawning goes through `TileProvider`; production uses `RandomTileProvider`, tests use
  a fixed sequence or `SeededGenerator`. The engine is generic over its provider.
- Lives regen, level timers, etc. take an explicit `now: Date` (see `LivesManager`,
  `LevelSession`). The app passes `Date()`; tests pass fixed dates.
- There is a cascade-depth safety cap in `GameEngine` so a degenerate board/provider can't
  loop forever and freeze the UI.

### Level / meta model

- A level is data: `LevelConfig` (Codable JSON in `App/Levels/level_00N.json`) — board size,
  allowed tile types, a `.moves`/`.time` limit, goals (collect type / clear ice), ice cells,
  star thresholds. `LevelSession` tracks one play-through (goal progress, limit, win/lose,
  stars). `PlayerProgress` is the Codable save (wallet, lives, per-level stars, unlocks,
  boosters); `ProgressStore` (app) persists it to `Documents/progress.json` and owns the clock.
- `RootView` switches splash → `MainTabView` (home hub: a custom `TabBar` over `RoomView`/`LevelMapView` +
  stub tabs) → start modal → board; shop overlay. The room hosts `CatSelectView` and an in-place decorate mode
  (`DecorationPanel`, gated by an `isDecorating` binding shared with `MainTabView` so the tab bar hides).
- Cosmetics live in `Catalog` (GameCore: cats + decorations, `UnlockRule` = `.default`/`.price`/`.stars`);
  `PlayerProgress` tracks the active/unlocked cat and unlocked + equipped decorations (one slot per `DecorationCategory`).

### SwiftUI ⇄ SpriteKit isolation gotcha

HUD updates fire every cascade step. In `GameView`, HUD/result state lives in a plain
`@State` `GameUIModel` observed **only by subviews** (`GameHeader`, `ResultOverlay`), so the
`SpriteView` is never re-evaluated and the scene is never re-presented (re-presentation would
reset the board). Keep that isolation when touching `GameView`.

Conversely, to *intentionally* reset the board (replay/retry), reassigning the `scene` `@State`
is NOT enough — `SpriteView` won't re-present a new scene on a value change. Also bump a
`.id(sceneID)` on the `SpriteView` to force it to recreate and present the fresh scene.

The board sits over a per-level SwiftUI `Image("level_bg{1…3}")` (cycled by level index) behind the
`SpriteView([.allowsTransparency])`; `GameScene.backgroundColor` must stay `.clear` or it hides that image.

## Conventions

- **GameCore is TDD-first.** Write the failing test, then the code. Anything in GameCore must
  have tests (Swift Testing, `@Test`/`#expect`). The app layer (SpriteKit/SwiftUI rendering)
  is verified by building + simulator screenshots, not unit tests.
- **GameCore gotchas:** `#expect` can't wrap a `mutating` call — bind first (`let ok = p.unlock(…); #expect(ok)`).
  Keep `PlayerProgress` saves backward-compatible: decode new fields with `decodeIfPresent` + `Catalog` defaults
  (old `progress.json` must still load). `[Int:Int]`/enum-keyed dicts encode as JSON objects (`{}`), not arrays.
- After adding any file or resource under `App/` or `GameCore/`, **regenerate the project**
  before building (XcodeGen). Adding a folder to `App/` auto-bundles it (e.g. `App/Audio/*.mp3`,
  `App/Fonts/*.ttf`, `App/Levels/*.json`).
- **Design system lives in `App/Components/`.** `Theme.swift` is the token foundation — no raw
  values in screens. Tokens: colors (`mapGreen`; text `textPrimary`/`textSecondary`/`textMuted`/
  `textShadow`; accents `success`/`highlight`; surfaces `surface`/`surfaceStrong`/`chipDark`/`scrim`),
  gradients (`screenGradient`, `playGradient`), layout (`Theme.Spacing` xs–xxl on a 4/8/12/16/24/32
  scale, `Theme.Radius`, `Theme.Stroke`, `Theme.Opacity.disabled`), and the `Theme.TextStyle.*` font
  scale (display→footnote, all Titan One — use these, not `Theme.titan(<raw>)`). Build screens from the
  components: `PrimaryButtonStyle`/`SecondaryButtonStyle` (`.buttonStyle(.primary(.large))`,
  `.secondary(fullWidth:)`), `ModalCard`, `ScreenBackground`, `BoosterSlot`, `StarRow`, `SymbolIcon`,
  `CloseButton`, and the `.pillChip(_:)` / `.surfaceCard()` modifiers. Titan One is registered at
  runtime in `CatPawApp.init` via `FontRegistrar`. Each component has a `#Preview`; screens have
  previews using `ProgressStore()` + sample `LevelConfig`.
- **All on-screen text uses a `Theme.TextStyle.*` token** (Titan One); `.font(.system…)` is reserved
  for SF Symbols and emoji glyphs only. Note: the `GameScene` SpriteKit layer keeps its own animation
  constants and `SKColor`s (it's the board renderer, not part of the SwiftUI token system).
- **Don't name nested `Theme` types after SwiftUI types** (`Font`, `Text`, `Color`): they shadow the
  real type and break inference (that's why the font scale is `Theme.TextStyle`, not `Theme.Font`).
- **Locked/non-interactive content: use `.allowsHitTesting(false)`, not `.disabled()`** — `.disabled()`
  auto-dims button content even with `.buttonStyle(.plain)`. Locked items (decor variants, level nodes)
  show a lock badge only, at full color/opacity — no `.opacity`/`.saturation` dimming.
- **Full-bleed screen background: `.background { <Color-based view>.ignoresSafeArea() }` on safe-area-bounded
  content** — a greedy `ignoresSafeArea` *sibling* in a `ZStack` pushes the HUD and the shared `MainTabView`
  tab bar out of the safe area, so they jump when switching tabs. Base the bleed on a flexible `Color` (see
  `RoomCanvasView`) so it fills cleanly behind the tab bar.
- `AudioManager`/`HapticManager` are `@MainActor` `ObservableObject` singletons persisting flags
  to `UserDefaults`, toggled in `SettingsView`; play feedback alongside each other at event sites.

## Assets (read before integrating graphics)

- `figma.com` is **unreachable from the shell** here (the Figma MCP can still *read* designs —
  colors/sizes — but asset-URL downloads fail). The user exports images into `Assets/`;
  integrate from there.
- Prefer **PNG @3x, transparent**: Xcode's SVG importer silently drops shadow/blur filters, so
  SVGs render flatter than the design. Add each as an `App/Assets.xcassets/<name>.imageset`
  (single universal image, sized in code). SpriteKit tiles load via `UIImage(named:)` →
  cached `SKTexture` in `GameScene`.
- Map node positions are sampled from the painted path by `tools/path_sampler.swift` (finds
  the tan path centre per y-fraction); rerun it when the map art changes.
- The map is drawn zoomed (`LevelMapView.zoom`) and centred, so **only the middle x-band is ever
  on-screen** (≈[0.21,0.79] at zoom 1.7) — keep nodes AND decorations within it. Animated scenery
  (`deco_*` sprites) is placed as map fractions, behind the tappable nodes, by `DecorationView`.
- `sips -c W H` crops **centred**, not from the top — use Python PIL to inspect a specific map
  region/corner (e.g. the castle at the top).

See `docs/NEXT_STEPS.md` for the prioritized remaining work and which assets are still needed.
