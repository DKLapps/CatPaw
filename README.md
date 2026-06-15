# CatPaw 🐾

A native iOS match-3 game ("CAT PAW's") — cat-themed, classic Candy-Crush style.

## Architecture

Three layers, with all game logic kept pure and unit-tested:

- **`GameCore/`** — a Swift Package with no SpriteKit/UIKit dependency. Board model,
  match finding, gravity, the move engine (cascades, scoring, special pieces), level
  config and the level session (goals, limits, win/lose, stars). Fully TDD'd.
- **`App/`** — the iOS app: SwiftUI screens + a SpriteKit `GameScene` that renders the
  board and animates the steps the engine returns.

## Building

The Xcode project is generated from [`project.yml`](project.yml) with
[XcodeGen](https://github.com/yonaskolb/XcodeGen) and is **not** checked in.

```sh
xcodegen generate          # regenerate CatPaw.xcodeproj
open CatPaw.xcodeproj       # then build/run the CatPaw scheme on an iOS Simulator
```

## Testing the logic

```sh
cd GameCore && swift test
```

## Status

Stages 1–3 complete: playable board, special pieces (striped / bomb / colour bomb),
level loading with collect + clear-ice goals, move/time limits, win/lose with stars.
Next: meta systems (currencies, lives, shop, save) and the level map.
