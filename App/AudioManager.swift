import AVFoundation

/// Plays bundled sound effects and looping background music.
///
/// SFX players are preloaded and restarted on demand; music loops on its own
/// player. Uses the ambient session category so it mixes politely and respects
/// the silent switch.
@MainActor
final class AudioManager {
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

    var soundEnabled = true
    var musicEnabled = true

    private var players: [SFX: AVAudioPlayer] = [:]
    private var music: AVAudioPlayer?

    private init() {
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
