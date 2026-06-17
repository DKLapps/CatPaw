import SwiftUI
import GameCore

/// The Home tab: the active cat living in its (decorated) room.
struct RoomView: View {
    @ObservedObject var store: ProgressStore
    var onShop: () -> Void = {}
    var onChooseCat: () -> Void = {}
    /// Decorate mode — bound to MainTabView so the tab bar can hide in sync.
    @Binding var isDecorating: Bool

    @State private var showSettings = false

    var body: some View {
        // HUD respects the safe area; the room art bleeds full-screen behind it
        // as a background. Entering decorate mode fades the HUD out and brings the
        // decoration panel up in place — no sheet.
        ZStack(alignment: .bottom) {
            VStack(spacing: Theme.Spacing.md) {
                if !isDecorating {
                    TopBarView(
                        store: store,
                        onShop: onShop,
                        onSettings: { AudioManager.shared.play(.button); HapticManager.shared.play(.button); showSettings = true }
                    )
                    .padding(.top, Theme.Spacing.sm)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    characterCard
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
                Spacer()
            }
            .padding(.horizontal, Theme.Spacing.lg)

            if isDecorating {
                DecorationPanel(store: store)
                    .padding(.bottom, Theme.Spacing.lg)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background { RoomCanvasView(store: store) }
        .overlay(alignment: .bottomTrailing) {
            if !isDecorating {
                decorateButton
                    .padding(.trailing, Theme.Spacing.lg)
                    .padding(.bottom, 84)   // clear the overlaid tab bar
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .topTrailing) {
            if isDecorating {
                CloseButton(action: { isDecorating = false })
                    .padding(.top, Theme.Spacing.sm)
                    .padding(.trailing, Theme.Spacing.lg)
                    .transition(.opacity)
            }
        }
        .overlay {
            if showSettings {
                SettingsView(store: store, onClose: { showSettings = false })
                    .transition(.opacity)
            }
        }
        .animation(.snappy, value: isDecorating)
        .animation(.snappy, value: showSettings)
    }

    private var decorateButton: some View {
        Button {
            AudioManager.shared.play(.button); HapticManager.shared.play(.button)
            isDecorating = true
        } label: {
            Image("btn_decor")
                .resizable()
                .scaledToFit()
                .frame(width: 76)
        }
        .buttonStyle(.plain)
    }

    /// The character plaque (Figma node 2095:59064): a dark-purple gradient pill
    /// rounded on the right, with the cat avatar in a gradient ring overlapping
    /// its left edge. Name + level + progress live on the plaque.
    /// Display-only for now (XP logic is future work).
    private var characterCard: some View {
        Button(action: onChooseCat) {
            ZStack(alignment: .leading) {
                plaqueShape
                    .fill(LinearGradient(colors: [Theme.goalBox, Theme.plaqueBottom],
                                         startPoint: .top, endPoint: .bottom))
                    .overlay(plaqueShape.stroke(Theme.goalBoxBorder, lineWidth: Theme.Stroke.select))
                    .frame(height: 62)
                    .padding(.leading, 33)   // flat left edge tucks under the avatar

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(store.activeCat.name)
                            .font(Theme.TextStyle.subheading)
                        Spacer()
                        Text("Lvl 1")
                            .font(Theme.TextStyle.callout)
                    }
                    .foregroundStyle(Theme.textPrimary)
                    levelBar
                }
                .padding(.leading, 80)       // clear the avatar
                .padding(.trailing, Theme.Spacing.lg)

                avatar
            }
            .frame(height: 66)
        }
        .buttonStyle(.plain)
    }

    private var plaqueShape: UnevenRoundedRectangle {
        UnevenRoundedRectangle(topLeadingRadius: 0, bottomLeadingRadius: 0,
                               bottomTrailingRadius: 20, topTrailingRadius: 20)
    }

    /// The cat in a purple→orange gradient ring, matching the Figma avatar.
    private var avatar: some View {
        ZStack {
            Circle().fill(LinearGradient(colors: [Theme.goalBox, Theme.avatarRingBottom],
                                         startPoint: .top, endPoint: .bottom))
            Image(store.activeCat.avatar)
                .resizable().scaledToFill()
                .frame(width: 60, height: 60)
                .clipShape(Circle())
        }
        .frame(width: 66, height: 66)
        .overlay(Circle().stroke(Theme.goalBoxBorder, lineWidth: Theme.Stroke.select))
    }

    /// The level progress capsule with its "current/next" count.
    private var levelBar: some View {
        ZStack(alignment: .leading) {
            Capsule().fill(Color.black.opacity(0.28))
            Text("0/20")
                .font(Theme.TextStyle.footnote)
                .foregroundStyle(Theme.textPrimary)
                .frame(maxWidth: .infinity)
        }
        .frame(height: 18)
    }
}

#Preview {
    RoomView(store: ProgressStore(), isDecorating: .constant(false))
}
