import SwiftUI

/// Placeholder for hub tabs not yet built (Trophy / Mail / Chat).
struct StubTabView: View {
    var title: String
    var body: some View {
        ZStack {
            Theme.screenGradient.ignoresSafeArea()
            VStack(spacing: Theme.Spacing.md) {
                Text(title).font(Theme.TextStyle.title)
                Text("Coming soon").font(Theme.TextStyle.caption)
                    .foregroundStyle(Theme.textSecondary)
            }
            .foregroundStyle(Theme.textPrimary)
        }
    }
}

#Preview { StubTabView(title: "Trophy") }
