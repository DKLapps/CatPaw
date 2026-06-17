import SwiftUI
import GameCore

/// The home hub: a bottom tab bar over the room / map / placeholder tabs.
struct MainTabView: View {
    @ObservedObject var store: ProgressStore
    var availableLevels: Int
    var onShop: () -> Void
    var onSelectLevel: (Int) -> Void

    @State private var tab: HubTab = .home
    @State private var showCatSelect = false

    var body: some View {
        ZStack(alignment: .bottom) {
            content
            TabBar(selection: $tab)
                .padding(.bottom, Theme.Spacing.xs)
        }
        .fullScreenCover(isPresented: $showCatSelect) {
            CatSelectView(store: store, onClose: { showCatSelect = false })
        }
    }

    @ViewBuilder private var content: some View {
        switch tab {
        case .home:
            RoomView(store: store, onShop: onShop, onChooseCat: { showCatSelect = true })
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
                onShop: {}, onSelectLevel: { _ in })
}
