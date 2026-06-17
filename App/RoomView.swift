import SwiftUI
import GameCore

/// The Home tab: the active cat living in its (decorated) room.
struct RoomView: View {
    @ObservedObject var store: ProgressStore
    var onShop: () -> Void = {}
    var onChooseCat: () -> Void = {}

    @State private var showEditor = false
    @State private var showSettings = false

    var body: some View {
        ZStack(alignment: .top) {
            RoomCanvasView(store: store)
            VStack(spacing: Theme.Spacing.md) {
                TopBarView(
                    store: store,
                    onShop: onShop,
                    onSettings: { AudioManager.shared.play(.button); HapticManager.shared.play(.button); showSettings = true }
                )
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.top, Theme.Spacing.sm)
                characterCard
                    .padding(.horizontal, Theme.Spacing.lg)
                Spacer()
            }
            decorateButton
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(.trailing, Theme.Spacing.lg)
                .padding(.bottom, 120)   // clear the tab bar

            if showSettings {
                SettingsView(store: store, onClose: { showSettings = false })
                    .transition(.opacity)
            }
        }
        .ignoresSafeArea(edges: .bottom)
        .animation(.snappy, value: showSettings)
        .fullScreenCover(isPresented: $showEditor) {
            DecorationEditorView(store: store, onClose: { showEditor = false })
        }
    }

    private var decorateButton: some View {
        Button {
            AudioManager.shared.play(.button); HapticManager.shared.play(.button)
            showEditor = true
        } label: {
            Image("btn_decor")
                .resizable()
                .scaledToFit()
                .frame(width: 76)
        }
        .buttonStyle(.plain)
    }

    /// "Peach · Lvl 1 · 0/20" — display-only for now (XP logic is future work).
    private var characterCard: some View {
        Button(action: onChooseCat) {
            HStack(spacing: Theme.Spacing.md) {
                Image(store.activeCat.assetName)
                    .resizable().scaledToFill()
                    .frame(width: 44, height: 44)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(.white.opacity(0.6), lineWidth: 2))
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(store.activeCat.name).font(Theme.TextStyle.callout)
                        Spacer()
                        Text("Lvl 1").font(Theme.TextStyle.callout)
                    }
                    .foregroundStyle(Theme.textPrimary)
                    ProgressView(value: 0, total: 20)
                        .tint(Theme.playTop)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Theme.textSecondary)
            }
            .padding(Theme.Spacing.md)
            .surfaceCard()
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    RoomView(store: ProgressStore())
}
