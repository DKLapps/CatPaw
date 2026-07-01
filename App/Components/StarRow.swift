import SwiftUI

/// A row of three stars showing how many were earned, rendered from a single
/// baked `rate_0`…`rate_3` image (one asset per star count) rather than
/// composited SF Symbols. Used on the result modal and, at a smaller size, on
/// completed level-map nodes.
struct StarRow: View {
    var filled: Int
    var total: Int = 3
    var size: CGFloat = 34
    var spacing: CGFloat = 10

    var body: some View {
        let rowWidth = CGFloat(total) * size + CGFloat(total - 1) * spacing
        Image("rate_\(min(max(filled, 0), total))")
            .resizable()
            .scaledToFit()
            .frame(width: rowWidth)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.xl) {
        StarRow(filled: 2)
        StarRow(filled: 3)
        StarRow(filled: 1, size: 11, spacing: 1)
    }
    .padding(Theme.Spacing.xxl)
    .background(Theme.purple)
}
