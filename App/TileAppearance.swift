import SpriteKit
import GameCore

/// Placeholder visuals for each tile type — a tinted rounded tile with an emoji
/// glyph. Real cat artwork replaces this in a later stage.
enum TileAppearance {
    /// Asset-catalog image name for each tile type (the Figma artwork).
    static func assetName(for type: TileType) -> String {
        switch type {
        case .orangePaw: return "tile_orange_paw"
        case .brownPaw: return "tile_brown_paw"
        case .grayPaw: return "tile_gray_paw"
        case .whitePaw: return "tile_white_paw"
        case .fishbone: return "tile_fish"
        case .can: return "tile_can"
        }
    }

    static func color(for type: TileType) -> SKColor {
        switch type {
        case .orangePaw: return SKColor(red: 0.96, green: 0.55, blue: 0.20, alpha: 1)
        case .brownPaw: return SKColor(red: 0.55, green: 0.36, blue: 0.24, alpha: 1)
        case .grayPaw: return SKColor(red: 0.55, green: 0.56, blue: 0.62, alpha: 1)
        case .whitePaw: return SKColor(red: 0.95, green: 0.93, blue: 0.97, alpha: 1)
        case .fishbone: return SKColor(red: 0.42, green: 0.67, blue: 0.92, alpha: 1)
        case .can: return SKColor(red: 0.93, green: 0.45, blue: 0.66, alpha: 1)
        }
    }

    static func glyph(for type: TileType) -> String {
        switch type {
        case .orangePaw, .brownPaw, .grayPaw, .whitePaw: return "🐾"
        case .fishbone: return "🐟"
        case .can: return "🥫"
        }
    }

    /// A small badge marking a power-up tile (nil for ordinary tiles).
    static func specialBadge(for special: SpecialKind) -> String? {
        switch special {
        case .none: return nil
        case .stripedHorizontal: return "↔"
        case .stripedVertical: return "↕"
        case .bomb: return "💥"
        case .colorBomb: return "✦"
        }
    }
}
