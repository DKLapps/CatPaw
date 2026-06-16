import SwiftUI
import CoreText

/// Centralised colors and fonts pulled from the Figma design, so the whole UI
/// matches one source of truth.
enum Theme {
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

    /// The game's display font (Titan One), registered at launch. This is the
    /// single typeface used for ALL text in the app.
    static func titan(_ size: CGFloat) -> Font { .custom("Titan One", size: size) }

    static let playGradient = LinearGradient(
        colors: [playTop, playBottom], startPoint: .top, endPoint: .bottom)
}

/// The standard close affordance — a white-on-pink filled X — so the close
/// control looks identical on every modal and overlay. Plays tap feedback.
struct CloseButton: View {
    var action: () -> Void

    var body: some View {
        Button {
            AudioManager.shared.play(.button)
            HapticManager.shared.play(.button)
            action()
        } label: {
            Image(systemName: "xmark.circle.fill")
                .font(.system(size: 30))
                .foregroundStyle(.white, Theme.ribbonPink)
        }
        .buttonStyle(.plain)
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
