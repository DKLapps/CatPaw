import SwiftUI

/// Renders a symbol that is either an asset-catalog image (tile/currency art) or
/// a fallback emoji glyph. Goal chips, shop rows and the start modal pass a
/// `symbol` string that may be an asset name (e.g. `tile_orange_paw`,
/// `icon_coin`) or an emoji (e.g. `🧊` where no art exists yet); this view picks
/// the right rendering so call sites don't have to branch.
struct SymbolIcon: View {
    let symbol: String
    var size: CGFloat = 28

    var body: some View {
        if UIImage(named: symbol) != nil {
            Image(symbol)
                .resizable()
                .scaledToFit()
                .frame(width: size, height: size)
        } else {
            Text(symbol)
                .font(.system(size: size))
        }
    }
}

#Preview {
    HStack(spacing: Theme.Spacing.lg) {
        SymbolIcon(symbol: "icon_coin", size: 40)
        SymbolIcon(symbol: "icon_gem", size: 40)
        SymbolIcon(symbol: "🧊", size: 40)
        SymbolIcon(symbol: "🔨", size: 40)
    }
    .padding(Theme.Spacing.xxl)
    .background(Theme.purple)
}
