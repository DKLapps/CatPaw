import AVFoundation
import Combine

/// Plays bundled sound effects and looping background music.
///
/// SFX players are preloaded and restarted on demand; music loops on its own
/// player. Uses the ambient session category so it mixes politely and respects
/// the silent switch. The two on/off flags are persisted across launches and
/// published so the settings UI can bind to them.
@MainActor
final class AudioManager: ObservableObject {
    static let shared = AudioManager()

    enum SFX: String, CaseIterable {
        case match = "sfx_match"
        case invalid = "sfx_invalid"
        case swap = "sfx_swap"
        case win = "sfx_win"
        case lose = "sfx_lose"
        case boost = "sfx_boost"
        case button = "sfx_button"
    }

    private enum Keys {
        static let sound = "audio.soundEnabled"
        static let music = "audio.musicEnabled"
    }

    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: Keys.sound) }
    }

    @Published var musicEnabled: Bool {
        didSet {
            UserDefaults.standard.set(musicEnabled, forKey: Keys.music)
            if musicEnabled { startMusic() } else { stopMusic() }
        }
    }

    private var players: [SFX: AVAudioPlayer] = [:]
    private var music: AVAudioPlayer?

    private init() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [Keys.sound: true, Keys.music: true])
        soundEnabled = defaults.bool(forKey: Keys.sound)
        musicEnabled = defaults.bool(forKey: Keys.music)

        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
        try? AVAudioSession.sharedInstance().setActive(true)
        for sfx in SFX.allCases {
            if let player = makePlayer(sfx.rawValue) {
                player.prepareToPlay()
                players[sfx] = player
            }
        }
    }

    func play(_ sfx: SFX) {
        guard soundEnabled, let player = players[sfx] else { return }
        player.currentTime = 0
        player.play()
    }

    func startMusic() {
        guard musicEnabled else { return }
        if music == nil {
            music = makePlayer("music_game")
            music?.numberOfLoops = -1
            music?.volume = 0.5
        }
        music?.play()
    }

    func stopMusic() {
        music?.pause()
    }

    private func makePlayer(_ name: String) -> AVAudioPlayer? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mp3") else { return nil }
        return try? AVAudioPlayer(contentsOf: url)
    }
}
