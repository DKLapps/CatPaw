import SwiftUI

/// The title screen: PLAY and Restore Progress.
struct SplashView: View {
    var onPlay: () -> Void
    var onRestore: () -> Void

    var body: some View {
        ZStack {
            Theme.purple.ignoresSafeArea()
            VStack(spacing: Theme.Spacing.lg) {
                Spacer()
                Text("PURRING GAME")
                    .font(Theme.TextStyle.headingSmall)
                    .foregroundStyle(Theme.textSecondary)
                Text("CAT PAW's!")
                    .font(Theme.TextStyle.display)
                    .foregroundStyle(Theme.textPrimary)
                Text("🐾")
                    .font(.system(size: 56))
                    .padding(.top, Theme.Spacing.sm)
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
