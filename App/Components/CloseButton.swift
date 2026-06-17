import SwiftUI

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

#Preview {
    CloseButton(action: {})
        .padding(40)
        .background(Theme.purple)
}
