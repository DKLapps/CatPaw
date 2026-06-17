import SwiftUI
import GameCore

/// The visual room: equipped decoration layers (ordered by z-layer) with the
/// active cat on top. Shared by `RoomView` and the decoration editor so both
/// render identically. Contains no HUD.
struct RoomCanvasView: View {
    @ObservedObject var store: ProgressStore
    /// Hide the cat (e.g. when previewing room-only changes). Defaults to shown.
    var showCat: Bool = true

    var body: some View {
        // A flexible Color base bleeds cleanly to every screen edge (like a plain
        // background color); the room layers are drawn on top, filling it.
        Color.clear
            .overlay {
                ForEach(orderedDecorations, id: \.id) { deco in
                    Image(deco.assetName)
                        .resizable()
                        .scaledToFill()
                }
                if showCat {
                    VStack {
                        Spacer()
                        Image(store.activeCat.assetName)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 360)
                            .padding(.bottom, 90)
                    }
                }
            }
            .ignoresSafeArea()
    }

    private var orderedDecorations: [DecorationItem] {
        DecorationCategory.allCases
            .compactMap { store.equippedDecoration($0) }
            .sorted { $0.layer < $1.layer }
    }
}

#Preview {
    RoomCanvasView(store: ProgressStore())
}
