import SwiftUI
import GameCore

/// The Home tab: the active cat living in its (decorated) room.
struct RoomView: View {
    @ObservedObject var store: ProgressStore
    var onShop: () -> Void = {}
    var onChooseCat: () -> Void = {}

    var body: some View {
        ZStack(alignment: .top) {
            roomLayers
            cat
            VStack(spacing: Theme.Spacing.md) {
                TopBarView(store: store, onShop: onShop)
                    .padding(.horizontal, Theme.Spacing.lg)
                    .padding(.top, Theme.Spacing.sm)
                characterCard
                    .padding(.horizontal, Theme.Spacing.lg)
                Spacer()
            }
        }
        .ignoresSafeArea(edges: .bottom)
    }

    /// Background room then props, ordered by z-layer.
    private var roomLayers: some View {
        ZStack {
            ForEach(orderedDecorations, id: \.id) { deco in
                Image(deco.assetName)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
            }
        }
    }

    private var orderedDecorations: [DecorationItem] {
        DecorationCategory.allCases
            .compactMap { store.equippedDecoration($0) }
            .sorted { $0.layer < $1.layer }
    }

    private var cat: some View {
        VStack {
            Spacer()
            Image(store.activeCat.assetName)
                .resizable()
                .scaledToFit()
                .frame(maxHeight: 360)
                .padding(.bottom, 90)   // sit above the tab bar; tune via screenshot
        }
        .ignoresSafeArea()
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
