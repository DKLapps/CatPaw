import SwiftUI

/// The title screen: PLAY and Restore Progress.
struct SplashView: View {
    var onPlay: () -> Void
    var onRestore: () -> Void

    var body: some View {
        ZStack {
            Theme.purple.ignoresSafeArea()
            Image("welcome_bg")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()
            VStack(spacing: Theme.Spacing.lg) {
                Spacer()

                Button("PLAY", action: onPlay)
                    .buttonStyle(.primary(.large))
                Button("Restore Progress", action: onRestore)
                    .buttonStyle(.secondary(.medium, fullWidth: true))
                Spacer().frame(height: Theme.Spacing.xxl)
            }
            .padding(.horizontal, Theme.Spacing.xxl)
        }
    }
}

#Preview {
    SplashView(onPlay: {}, onRestore: {})
}
