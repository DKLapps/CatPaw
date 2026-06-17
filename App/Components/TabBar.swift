import SwiftUI

/// The five hub destinations shown in the bottom bar.
enum HubTab: CaseIterable {
    case paw, trophy, home, mail, chat

    /// SF Symbol fallback (custom PNG icons can replace these later).
    var symbol: String {
        switch self {
        case .paw: return "pawprint.fill"
        case .trophy: return "trophy.fill"
        case .home: return "house.fill"
        case .mail: return "envelope.fill"
        case .chat: return "bubble.left.fill"
        }
    }
}

/// Bottom navigation bar built on design-system tokens.
struct TabBar: View {
    @Binding var selection: HubTab

    var body: some View {
        HStack {
            ForEach(HubTab.allCases, id: \.self) { tab in
                Button {
                    AudioManager.shared.play(.button)
                    HapticManager.shared.play(.button)
                    selection = tab
                } label: {
                    Image(systemName: tab.symbol)
                        .font(.system(size: tab == .home ? 26 : 20, weight: .semibold))
                        .foregroundStyle(selection == tab ? Theme.gold : Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, Theme.Spacing.md)
        .padding(.horizontal, Theme.Spacing.lg)
        .background(Theme.purple, in: RoundedRectangle(cornerRadius: Theme.Radius.lg))
        .overlay(
            RoundedRectangle(cornerRadius: Theme.Radius.lg)
                .stroke(Theme.purpleBorder, lineWidth: Theme.Stroke.thin)
        )
        .padding(.horizontal, Theme.Spacing.md)
    }
}

#Preview {
    ZStack { Theme.screenGradient.ignoresSafeArea()
        VStack { Spacer(); TabBar(selection: .constant(.home)) } }
}
