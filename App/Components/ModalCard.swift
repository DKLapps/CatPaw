import SwiftUI

/// The shared modal chrome: a dimmed backdrop wrapping the signature purple card
/// with its bright border. Used by the level-start, settings and result modals.
///
/// - `dismissOnBackdropTap`: tap the scrim to call `onClose` (off for the result
///   modal, which must be dismissed via its buttons).
/// - `showsClose`: render the standard close button in the top-trailing corner.
struct ModalCard<Content: View>: View {
    var maxWidth: CGFloat = 340
    var spacing: CGFloat = Theme.Spacing.lg
    var dismissOnBackdropTap: Bool = true
    var showsClose: Bool = false
    var onClose: (() -> Void)?
    @ViewBuilder var content: () -> Content

    var body: some View {
        ZStack {
            Theme.scrim.ignoresSafeArea()
                .onTapGesture {
                    if dismissOnBackdropTap { onClose?() }
                }

            VStack(spacing: spacing) {
                content()
            }
            .padding(Theme.Spacing.xl)
            .frame(maxWidth: maxWidth)
            .background(Theme.purple, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.Radius.lg)
                    .stroke(Theme.purpleBorder, lineWidth: Theme.Stroke.card)
            )
            .overlay(alignment: .topTrailing) {
                if showsClose, let onClose {
                    CloseButton(action: onClose).offset(x: 6, y: -6)
                }
            }
            .padding(.horizontal, Theme.Spacing.xl)
        }
    }
}

#Preview {
    ModalCard(showsClose: true, onClose: {}) {
        Text("LEVEL 3")
            .font(Theme.titan(30)).foregroundStyle(.white)
            .padding(.horizontal, 28).padding(.vertical, 8)
            .background(Theme.ribbonPink, in: Capsule())
        Text("Your Goal").font(Theme.titan(18)).foregroundStyle(.white)
        Button("PLAY") {}.buttonStyle(.primary(.medium))
    }
}
