import SwiftUI

/// A gold booster tile showing an icon and an owned-count badge — shared by the
/// in-game booster bar and the pre-level boost picker.
///
/// - `isSelected`: draws the green selection outline (pre-level picker).
/// - `showsLockWhenEmpty`: when the count is 0, show a lock badge instead of the
///   "0" count (pre-level picker); otherwise the count is always shown.
struct BoosterSlot: View {
    let symbol: String
    var count: Int
    var isSelected: Bool = false
    var showsLockWhenEmpty: Bool = false
    var size: CGFloat = 64
    var action: () -> Void

    private var isEmpty: Bool { count == 0 }

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: Theme.Radius.md)
                    .fill(Theme.boosterSlot.opacity(isEmpty ? Theme.Opacity.disabled : 1))
                    .frame(width: size, height: size)
                    .overlay(Text(symbol).font(.system(size: size * 0.46)))
                    .overlay(
                        RoundedRectangle(cornerRadius: Theme.Radius.md)
                            .stroke(Theme.selectGreen, lineWidth: isSelected ? Theme.Stroke.select : 0)
                    )
                badge
            }
        }
        .buttonStyle(.plain)
        .disabled(isEmpty)
    }

    @ViewBuilder
    private var badge: some View {
        if showsLockWhenEmpty && isEmpty {
            Image(systemName: "lock.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.textPrimary)
                .padding(Theme.Spacing.sm)
                .background(Theme.badge, in: Circle())
                .offset(x: 8, y: -12)
        } else {
            Text("\(count)")
                .font(Theme.TextStyle.subheading)
                .foregroundStyle(Theme.textPrimary)
                .padding(Theme.Spacing.sm)
                .background(Theme.badge, in: Circle())
                .offset(x: 8, y: -12)
        }
    }
}

#Preview {
    HStack(spacing: Theme.Spacing.lg) {
        BoosterSlot(symbol: "🔨", count: 3, action: {})
        BoosterSlot(symbol: "🔀", count: 1, isSelected: true, action: {})
        BoosterSlot(symbol: "💣", count: 0, showsLockWhenEmpty: true, action: {})
    }
    .padding(Theme.Spacing.xxl)
    .background(Theme.purple)
}
