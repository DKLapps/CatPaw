import UIKit
import Combine

/// Central haptic feedback, mirroring `AudioManager`: one event vocabulary, a
/// persisted on/off flag published for the settings UI. No-ops on devices
/// without a Taptic Engine (and on the simulator).
@MainActor
final class HapticManager: ObservableObject {
    static let shared = HapticManager()

    /// The gameplay events that produce feedback.
    enum Event {
        case match      // tiles cleared
        case invalid    // rejected swap
        case button     // UI tap
        case boost      // booster used
        case win
        case lose
    }

    private enum Keys { static let enabled = "haptics.enabled" }

    @Published var enabled: Bool {
        didSet { UserDefaults.standard.set(enabled, forKey: Keys.enabled) }
    }

    private let impactLight = UIImpactFeedbackGenerator(style: .light)
    private let impactMedium = UIImpactFeedbackGenerator(style: .medium)
    private let notify = UINotificationFeedbackGenerator()

    private init() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [Keys.enabled: true])
        enabled = defaults.bool(forKey: Keys.enabled)
    }

    func play(_ event: Event) {
        guard enabled else { return }
        switch event {
        case .match: impactMedium.impactOccurred()
        case .boost: impactMedium.impactOccurred()
        case .button: impactLight.impactOccurred()
        case .invalid: notify.notificationOccurred(.warning)
        case .win: notify.notificationOccurred(.success)
        case .lose: notify.notificationOccurred(.error)
        }
    }
}
