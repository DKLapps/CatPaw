import SwiftUI

/// The title screen: PLAY and Restore Progress.
struct SplashView: View {
    var onPlay: () -> Void
    var onRestore: () -> Void

    var body: some View {
        ZStack {
            Color(red: 0.42, green: 0.24, blue: 0.62).ignoresSafeArea()
            VStack(spacing: 14) {
                Spacer()
                Text("PURRING GAME")
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                Text("CAT PAW's!")
                    .font(.system(size: 48, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("🐾")
                    .font(.system(size: 64))
                Spacer()

                Button(action: onPlay) {
                    Text("PLAY")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity).padding(.vertical, 16)
                        .background(Color(red: 0.55, green: 0.80, blue: 0.25), in: Capsule())
                }
                Button(action: onRestore) {
                    Text("Restore Progress")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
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
