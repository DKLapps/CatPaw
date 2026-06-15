import SwiftUI

/// Home screen: the currency/lives top bar and a Play button.
/// The winding level map comes in a later pass; for now Play launches level 1.
struct HomeView: View {
    @ObservedObject var store: ProgressStore
    var onPlay: () -> Void

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.30, green: 0.62, blue: 0.40),
                         Color(red: 0.22, green: 0.50, blue: 0.34)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack {
                topBar
                Spacer()
                VStack(spacing: 6) {
                    Text("🐾").font(.system(size: 72))
                    Text("Level \(store.progress.highestUnlocked)")
                        .font(.system(size: 26, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                    Text("⭐️ \(store.progress.totalStars)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.9))
                }
                Spacer()
                playButton
                Spacer().frame(height: 40)
            }
            .padding(.horizontal, 24)
        }
    }

    private var topBar: some View {
        // Re-renders each second so the lives countdown stays live.
        TimelineView(.periodic(from: .now, by: 1)) { _ in
            HStack(spacing: 10) {
                chip(symbol: "🐾", text: "\(store.progress.wallet.coins)")
                livesChip
                chip(symbol: "💎", text: "\(store.progress.wallet.gems)")
                Spacer()
            }
            .padding(.top, 8)
        }
    }

    private var livesChip: some View {
        let lives = store.currentLives
        let full = lives >= store.maxLives
        let countdown = full ? "Full" : timeString(store.timeUntilNextLife)
        return HStack(spacing: 5) {
            Text("❤️")
            Text("\(lives)")
                .font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(.white)
            Text(countdown)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.85)).monospacedDigit()
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.black.opacity(0.18), in: Capsule())
    }

    private func chip(symbol: String, text: String) -> some View {
        HStack(spacing: 5) {
            Text(symbol)
            Text(text).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundStyle(.white)
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.black.opacity(0.18), in: Capsule())
    }

    private var playButton: some View {
        VStack(spacing: 8) {
            Button(action: onPlay) {
                Text("PLAY")
                    .font(.system(size: 24, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity).padding(.vertical, 16)
                    .background(
                        Color(red: 0.55, green: 0.80, blue: 0.25)
                            .opacity(store.canPlay ? 1 : 0.5),
                        in: Capsule()
                    )
            }
            .disabled(!store.canPlay)

            if !store.canPlay {
                Text("Out of lives — next in \(timeString(store.timeUntilNextLife))")
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
            }
        }
    }

    private func timeString(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
