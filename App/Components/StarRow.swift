import SwiftUI

/// A row of three (by default) stars showing how many were earned. Used on the
/// result modal and, at a smaller size, on completed level-map nodes.
struct StarRow: View {
    var filled: Int
    var total: Int = 3
    var size: CGFloat = 34
    var spacing: CGFloat = 10
    var emptyOpacity: Double = 0.35

    var body: some View {
        HStack(spacing: spacing) {
            ForEach(0..<total, id: \.self) { i in
                Image(systemName: i < filled ? "star.fill" : "star")
                    .font(.system(size: size))
                    .foregroundStyle(i < filled ? Theme.highlight : .white.opacity(emptyOpacity))
            }
        }
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.xl) {
        StarRow(filled: 2)
        StarRow(filled: 3)
        StarRow(filled: 1, size: 11, spacing: 1, emptyOpacity: 0.6)
    }
    .padding(Theme.Spacing.xxl)
    .background(Theme.purple)
}
