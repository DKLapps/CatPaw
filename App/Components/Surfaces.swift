import SwiftUI

/// The standard purple screen background used by gameplay and the shop.
struct ScreenBackground: View {
    var body: some View {
        Theme.screenGradient.ignoresSafeArea()
    }
}

/// Visual style for a `pillChip` capsule.
enum PillStyle {
    case light       // translucent white — chips on the purple background
    case strong      // slightly stronger white — emphasised chips
    case dark        // translucent black — chips on the bright level map

    var fill: Color {
        switch self {
        case .light: return Theme.surface
        case .strong: return Theme.surfaceStrong
        case .dark: return Theme.chipDark
        }
    }
}

extension View {
    /// Wraps content (typically an `HStack` of an icon + label) in a capsule chip.
    func pillChip(_ style: PillStyle = .light) -> some View {
        self
            .padding(.horizontal, Theme.Spacing.md)
            .padding(.vertical, Theme.Spacing.sm)
            .background(style.fill, in: Capsule())
    }

    /// A translucent rounded panel used for shop rows, settings rows and goal
    /// tiles. The caller supplies its own inner padding.
    func surfaceCard(cornerRadius: CGFloat = Theme.Radius.md, fill: Color = Theme.surface) -> some View {
        self.background(fill, in: RoundedRectangle(cornerRadius: cornerRadius))
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        HStack(spacing: Theme.Spacing.xs) {
            SymbolIcon(symbol: "icon_coin", size: 20)
            Text("1250").font(Theme.TextStyle.callout).foregroundStyle(Theme.textPrimary)
        }
        .pillChip(.light)

        HStack(spacing: Theme.Spacing.xs) {
            Text("👟")
            Text("18").font(Theme.TextStyle.callout).foregroundStyle(Theme.textPrimary)
        }
        .pillChip(.strong)

        Text("A surface card row")
            .font(Theme.TextStyle.callout).foregroundStyle(Theme.textPrimary)
            .padding(Theme.Spacing.lg)
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard()
    }
    .padding(Theme.Spacing.xxl)
    .background(Theme.purple)
}
