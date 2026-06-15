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

                Button(action: onPlay) {
                    Text("PLAY")
                        .font(Theme.titan(24))
                        .foregroundStyle(Theme.offWhite)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(Theme.playGradient, in: Capsule())
                }
                Button(action: onRestore) {
                    Text("Restore Progress")
                        .font(Theme.titan(18))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 14)
                        .overlay(Capsule().stroke(.white, lineWidth: 2))
                }
                Spacer().frame(height: 30)
            }
            .padding(.horizontal, 36)
        }
    }
}
