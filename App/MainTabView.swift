import SwiftUI
import GameCore

/// The home hub: a bottom tab bar over the room / map / placeholder tabs.
struct MainTabView: View {
    @ObservedObject var store: ProgressStore
    var availableLevels: Int
    var onShop: () -> Void
    var onSelectLevel: (Int) -> Void
    /// Lifted to the router so navigation can land the hub on a specific tab —
    /// e.g. returning to the level map (path) after finishing a level.
    @Binding var tab: HubTab

    @State private var showCatSelect = false
    /// Decorate mode hides the tab bar so the room becomes a focused editor.
    @State private var isDecorating = false

    var body: some View {
        ZStack(alignment: .bottom) {
            content
            if !isDecorating {
                TabBar(selection: $tab)
                    .padding(.bottom, Theme.Spacing.xs)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.snappy, value: isDecorating)
        .fullScreenCover(isPresented: $showCatSelect) {
            CatSelectView(store: store, onClose: { showCatSelect = false })
        }
    }

    @ViewBuilder private var content: some View {
        switch tab {
        case .home:
            RoomView(store: store, onShop: onShop, onChooseCat: { showCatSelect = true },
                     isDecorating: $isDecorating)
        case .paw:
            LevelMapView(store: store, availableLevels: availableLevels,
                         onShop: onShop, onSelectLevel: onSelectLevel)
        case .trophy: StubTabView(title: "Trophy")
        case .mail:   StubTabView(title: "Mail")
        case .chat:   StubTabView(title: "Chat")
        }
    }
}

#Preview {
    MainTabView(store: ProgressStore(), availableLevels: 10,
                onShop: {}, onSelectLevel: { _ in }, tab: .constant(.home))
}
