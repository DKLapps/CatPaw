import SwiftUI

/// A small settings card: music and sound-effect toggles. Bindings write through
/// `AudioManager`, which persists the flags and starts/stops music live.
struct SettingsView: View {
    @ObservedObject private var audio = AudioManager.shared
    @ObservedObject private var haptics = HapticManager.shared
    var onClose: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(0.5).ignoresSafeArea()
                .onTapGesture(perform: onClose)

            VStack(spacing: 20) {
                Text("Settings")
                    .font(Theme.titan(26))
                    .foregroundStyle(.white)

                toggleRow(title: "Music", symbol: "music.note", isOn: $audio.musicEnabled)
                toggleRow(title: "Sound", symbol: "speaker.wave.2.fill", isOn: $audio.soundEnabled)
                toggleRow(title: "Haptics", symbol: "hand.tap.fill", isOn: $haptics.enabled)

                Button {
                    AudioManager.shared.play(.button)
                    HapticManager.shared.play(.button)
                    onClose()
                } label: {
                    Text("DONE")
                        .font(Theme.titan(20))
                        .foregroundStyle(Theme.offWhite)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                        .background(Theme.playGradient, in: Capsule())
                }
            }
            .padding(26)
            .frame(maxWidth: 320)
            .background(Theme.purple, in: RoundedRectangle(cornerRadius: 28))
            .overlay(RoundedRectangle(cornerRadius: 28).stroke(Theme.purpleBorder, lineWidth: 6))
            .padding(.horizontal, 28)
        }
    }

    private func toggleRow(title: String, symbol: String, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            HStack(spacing: 10) {
                Image(systemName: symbol)
                    .font(.system(size: 18))
                    .foregroundStyle(.white)
                    .frame(width: 24)
                Text(title)
                    .font(Theme.titan(16))
                    .foregroundStyle(.white)
            }
        }
        .tint(Theme.ribbonPink)
        .padding(.horizontal, 16).padding(.vertical, 10)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
    }
}
