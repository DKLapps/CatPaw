import SwiftUI

/// A small settings card: music and sound-effect toggles. Bindings write through
/// `AudioManager`, which persists the flags and starts/stops music live.
struct SettingsView: View {
    @ObservedObject private var audio = AudioManager.shared
    @ObservedObject private var haptics = HapticManager.shared
    var onClose: () -> Void

    var body: some View {
        ModalCard(maxWidth: 320, spacing: 20, onClose: onClose) {
            Text("Settings")
                .font(Theme.titan(26))
                .foregroundStyle(.white)

            toggleRow(title: "Music", symbol: "music.note", isOn: $audio.musicEnabled)
            toggleRow(title: "Sound", symbol: "speaker.wave.2.fill", isOn: $audio.soundEnabled)
            toggleRow(title: "Haptics", symbol: "hand.tap.fill", isOn: $haptics.enabled)

            Button("DONE") {
                AudioManager.shared.play(.button)
                HapticManager.shared.play(.button)
                onClose()
            }
            .buttonStyle(.primary(.medium))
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
        .surfaceCard()
    }
}

#Preview {
    ZStack {
        Color(red: 0.36, green: 0.74, blue: 0.40).ignoresSafeArea()
        SettingsView(onClose: {})
    }
}
