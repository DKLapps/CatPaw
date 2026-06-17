import SwiftUI
import CoreText

/// The design-system foundation: the single source of truth for colors, fonts,
/// and layout tokens (spacing, radii, strokes) pulled from the Figma design.
///
/// Components in `App/Components/` are built from these tokens, and screens are
/// built from those components — so the whole UI stays visually consistent.
enum Theme {
    // MARK: Colors

    // Purple surfaces
    static let purple = Color(hex: 0x672CAD)
    static let purpleBorder = Color(hex: 0xAC50EB)
    static let goalBox = Color(hex: 0x51188D)
    static let goalBoxBorder = Color(hex: 0x431476)

    // Buttons
    static let playTop = Color(hex: 0xB1F46A)
    static let playBottom = Color(hex: 0x4BAD0E)

    // Ribbon / accents
    static let ribbonPink = Color(hex: 0xFF266E)
    static let ribbonPinkDark = Color(hex: 0xC70042)

    // Tiles & misc
    static let tileBg = Color(hex: 0xE4C2ED)
    static let offWhite = Color(hex: 0xFAFAF2)
    static let gold = Color(hex: 0xFAC12E)
    static let goldBorder = Color(hex: 0xFFA800)

    // Booster slots & badges (shared so every slot/badge looks identical)
    static let boosterSlot = Color(hex: 0xF5D173)   // gold booster tile
    static let badge = Color(hex: 0xE63366)         // red count badge / accent
    static let buyGreen = Color(hex: 0x8CCC40)      // shop buy buttons
    static let selectGreen = Color(hex: 0x66D94D)   // selected-state outline

    // Translucent surface tokens (overlay chrome on the purple background)
    static let surface = Color.white.opacity(0.12)        // panels / rows / cards
    static let surfaceStrong = Color.white.opacity(0.15)  // chips
    static let chipDark = Color.black.opacity(0.18)       // chips on light maps
    static let scrim = Color.black.opacity(0.5)           // modal backdrop

    // MARK: Typography

    /// The game's display font (Titan One), registered at launch. This is the
    /// single typeface used for ALL text in the app.
    static func titan(_ size: CGFloat) -> Font { .custom("Titan One", size: size) }

    // MARK: Gradients

    static let playGradient = LinearGradient(
        colors: [playTop, playBottom], startPoint: .top, endPoint: .bottom)

    /// The standard purple screen background used by gameplay and the shop.
    static let screenGradient = LinearGradient(
        colors: [Color(red: 0.42, green: 0.24, blue: 0.62),
                 Color(red: 0.30, green: 0.16, blue: 0.48)],
        startPoint: .top, endPoint: .bottom)

    // MARK: Layout tokens

    /// Spacing scale — use instead of magic numbers for padding and stacks.
    enum Spacing {
        static let xs: CGFloat = 4
        static let sm: CGFloat = 8
        static let md: CGFloat = 12
        static let lg: CGFloat = 18
        static let xl: CGFloat = 26
    }

    /// Corner-radius scale for rounded surfaces.
    enum Radius {
        static let sm: CGFloat = 14
        static let md: CGFloat = 16
        static let lg: CGFloat = 28
    }

    /// Stroke widths for outlines and borders.
    enum Stroke {
        static let thin: CGFloat = 2
        static let select: CGFloat = 4
        static let card: CGFloat = 6
    }
}

extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

/// Registers bundled fonts at runtime so no Info.plist UIAppFonts entry is needed.
enum FontRegistrar {
    static func registerAll() {
        for name in ["TitanOne-Regular"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
