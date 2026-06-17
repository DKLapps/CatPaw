import SwiftUI

/// The title screen: PLAY and Restore Progress.
struct SplashView: View {
    var onPlay: () -> Void
    var onRestore: () -> Void

    var body: some View {
        ZStack {
            Theme.purple.ignoresSafeArea()
            VStack(spacing: 14) {
                Spacer()
                Text("PURRING GAME")
                    .font(Theme.titan(22))
                    .foregroundStyle(.white.opacity(0.9))
                Text("CAT PAW's!")
                    .font(Theme.titan(48))
                    .foregroundStyle(.white)
                Text("🐾")
                    .font(.system(size: 56))
                    .padding(.top, 8)
                Spacer()

                Button("PLAY", action: onPlay)
                    .buttonStyle(.primary(.large))
                Button("Restore Progress", action: onRestore)
                    .buttonStyle(.secondary(.medium, fullWidth: true))
                Spacer().frame(height: 30)
            }
            .padding(.horizontal, 36)
        }
    }
}

#Preview {
    SplashView(onPlay: {}, onRestore: {})
}
