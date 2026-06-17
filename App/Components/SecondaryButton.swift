import SwiftUI

/// A secondary action: a white-outlined capsule. Use `fullWidth` for stacked
/// actions (e.g. Restore Progress) and the default hugging width for inline
/// pairs (e.g. Play Again / Home).
struct SecondaryButtonStyle: ButtonStyle {
    var size: ButtonSize = .small
    var fullWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.titan(size.font))
            .foregroundStyle(Theme.textSecondary)
            .padding(.horizontal, fullWidth ? 0 : Theme.Spacing.lg)
            .padding(.vertical, size.verticalPadding)
            .frame(maxWidth: fullWidth ? .infinity : nil)
            .overlay(Capsule().stroke(Theme.textMuted, lineWidth: Theme.Stroke.thin))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == SecondaryButtonStyle {
    static var secondary: SecondaryButtonStyle { SecondaryButtonStyle() }
    static func secondary(_ size: ButtonSize = .small, fullWidth: Bool = false) -> SecondaryButtonStyle {
        SecondaryButtonStyle(size: size, fullWidth: fullWidth)
    }
}

#Preview {
    VStack(spacing: Theme.Spacing.lg) {
        Button("Restore Progress") {}.buttonStyle(.secondary(.medium, fullWidth: true))
        HStack(spacing: Theme.Spacing.lg) {
            Button("Play Again") {}.buttonStyle(.secondary)
            Button("Home") {}.buttonStyle(.secondary)
        }
    }
    .padding(Theme.Spacing.xxl)
    .background(Theme.purple)
}
