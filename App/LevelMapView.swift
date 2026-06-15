import SwiftUI

/// The level-map screen: the painted map background with interactive level nodes
/// placed along the path, plus the floating currency top bar.
struct LevelMapView: View {
    @ObservedObject var store: ProgressStore
    var availableLevels: Int
    var onShop: () -> Void
    var onSelectLevel: (Int) -> Void

    private let nodeSize: CGFloat = 64
    private let mapAspect: CGFloat = 4527.0 / 2556.0

    /// Node positions as fractions of the map image (x, y-from-top), bottom → top.
    private let pathPoints: [CGPoint] = [
        CGPoint(x: 0.577, y: 0.88),
        CGPoint(x: 0.604, y: 0.78),
        CGPoint(x: 0.407, y: 0.67),
        CGPoint(x: 0.517, y: 0.55),
        CGPoint(x: 0.470, y: 0.44),
        CGPoint(x: 0.304, y: 0.34),
    ]

    var body: some View {
        ZStack(alignment: .top) {
            Color(red: 0.36, green: 0.74, blue: 0.40).ignoresSafeArea()
            mapScroll
            TopBarView(store: store, onShop: onShop)
                .padding(.horizontal, 16)
                .padding(.top, 8)
        }
    }

    /// How much wider than the screen the map is drawn — it's a vertical strip,
    /// so it overflows the viewport and scrolls. Larger = more zoomed in.
    private let zoom: CGFloat = 2.1

    private var mapScroll: some View {
        GeometryReader { geo in
            let screenW = geo.size.width
            let mapW = screenW * zoom
            let mapH = mapW * mapAspect
            ScrollView(.vertical, showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    Image("map_bg")
                        .resizable()
                        .frame(width: mapW, height: mapH)
                    ForEach(pathPoints.indices, id: \.self) { i in
                        node(index: i, at: CGPoint(x: pathPoints[i].x * mapW, y: pathPoints[i].y * mapH))
                    }
                }
                .frame(width: mapW, height: mapH)
                // Centre the wider-than-screen strip so the path is in view.
                .offset(x: (screenW - mapW) / 2)
            }
            .defaultScrollAnchor(.bottom)
            .ignoresSafeArea()
        }
    }

    @ViewBuilder
    private func node(index i: Int, at point: CGPoint) -> some View {
        let level = i + 1
        let authored = level <= availableLevels
        let unlocked = authored && level <= store.progress.highestUnlocked
        let completed = level < store.progress.highestUnlocked
        let isCurrent = unlocked && level == store.progress.highestUnlocked

        Button {
            if unlocked { onSelectLevel(level) }
        } label: {
            ZStack {
                Image("node_platform")
                    .resizable().scaledToFit()
                    .frame(width: nodeSize * 1.5)
                    .saturation(unlocked ? 1 : 0.15)
                    .opacity(unlocked ? 1 : 0.85)

                if completed {
                    starsRow(store.progress.stars(for: level)).offset(y: -2)
                } else if unlocked {
                    Text("\(level)")
                        .font(Theme.titan(24))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 1, y: 1)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 1, y: 1)
                }

                if isCurrent {
                    Image("node_pin")
                        .resizable().scaledToFit()
                        .frame(height: nodeSize * 0.95)
                        .offset(y: -nodeSize * 0.9)
                }
            }
        }
        .buttonStyle(.plain)
        .disabled(!unlocked)
        .position(point)
    }

    private func starsRow(_ count: Int) -> some View {
        HStack(spacing: 1) {
            ForEach(0..<3, id: \.self) { i in
                Image(systemName: i < count ? "star.fill" : "star")
                    .font(.system(size: 11))
                    .foregroundStyle(i < count ? .yellow : .white.opacity(0.6))
            }
        }
    }
}
