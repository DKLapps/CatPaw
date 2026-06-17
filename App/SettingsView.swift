import SwiftUI

/// A small settings card: music and sound-effect toggles. Bindings write through
/// `AudioManager`, which persists the flags and starts/stops music live.
struct SettingsView: View {
    @ObservedObject private var audio = AudioManager.shared
    @ObservedObject private var haptics = HapticManager.shared
    var onClose: () -> Void

    var body: some View {
        ModalCard(maxWidth: 320, onClose: onClose) {
            Text("Settings")
                .font(Theme.TextStyle.titleSmall)
                .foregroundStyle(Theme.textPrimary)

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
            HStack(spacing: Theme.Spacing.md) {
                Image(systemName: symbol)
                    .font(.system(size: 18))
                    .foregroundStyle(Theme.textPrimary)
                    .frame(width: 24)
                Text(title)
                    .font(Theme.TextStyle.body)
                    .foregroundStyle(Theme.textPrimary)
            }
        }
        .tint(Theme.ribbonPink)
        .padding(.horizontal, Theme.Spacing.lg).padding(.vertical, Theme.Spacing.md)
        .surfaceCard()
    }
}

#Preview {
    ZStack {
        Theme.mapGreen.ignoresSafeArea()
        SettingsView(onClose: {})
    }
}
