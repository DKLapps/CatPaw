import SwiftUI

/// Prominence sizing shared by the primary and secondary button styles, so the
/// type and padding scale consistently across screens.
enum ButtonSize {
    case large, medium, small

    var font: CGFloat {
        switch self {
        case .large: return 24
        case .medium: return 20
        case .small: return 15
        }
    }

    var verticalPadding: CGFloat {
        switch self {
        case .large: return 16
        case .medium: return 13
        case .small: return 9
        }
    }
}

/// The primary call-to-action: a full-width green play-gradient capsule. Pass
/// `isEnabled: false` to dim it (combine with `.disabled(true)` to block taps).
struct PrimaryButtonStyle: ButtonStyle {
    var size: ButtonSize = .medium
    var isEnabled: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.titan(size.font))
            .foregroundStyle(Theme.offWhite)
            .frame(maxWidth: .infinity)
            .padding(.vertical, size.verticalPadding)
            .background(Theme.playGradient.opacity(isEnabled ? 1 : 0.5), in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.snappy(duration: 0.12), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PrimaryButtonStyle {
    static var primary: PrimaryButtonStyle { PrimaryButtonStyle() }
    static func primary(_ size: ButtonSize, isEnabled: Bool = true) -> PrimaryButtonStyle {
        PrimaryButtonStyle(size: size, isEnabled: isEnabled)
    }
}

#Preview {
    VStack(spacing: 16) {
        Button("PLAY") {}.buttonStyle(.primary(.large))
        Button("NEXT LEVEL") {}.buttonStyle(.primary)
        Button("NO LIVES") {}.buttonStyle(.primary(.medium, isEnabled: false))
    }
    .padding(32)
    .background(Theme.purple)
}
