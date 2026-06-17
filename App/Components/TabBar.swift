import SwiftUI

/// The five hub destinations shown in the bottom bar.
enum HubTab: CaseIterable {
    case paw, trophy, home, mail, chat

    /// Custom imageset name for this tab's icon.
    var iconAsset: String {
        switch self {
        case .paw: return "tab_paw"
        case .trophy: return "tab_trophy"
        case .home: return "tab_home"
        case .mail: return "tab_mail"
        case .chat: return "tab_chat"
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
                    Image(tab.iconAsset)
                        .resizable()
                        .scaledToFit()
                        .frame(width: selection == tab ? 38 : 32,
                               height: selection == tab ? 38 : 32)
                        .opacity(selection == tab ? 1 : 0.55)
                        .frame(maxWidth: .infinity)
                        .animation(.snappy, value: selection)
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
