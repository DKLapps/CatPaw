import SwiftUI

/// The home/level-map screen: a winding path of level nodes with the currency
/// top bar and a decorative bottom nav. Tapping the current node opens the
/// level start modal. Art is a clean approximation of the target design.
struct LevelMapView: View {
    @ObservedObject var store: ProgressStore
    var availableLevels: Int
    var onShop: () -> Void
    var onSelectLevel: (Int) -> Void

    private let nodeCount = 8
    private let spacing: CGFloat = 116
    private let nodeSize: CGFloat = 66

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.30, green: 0.62, blue: 0.40),
                         Color(red: 0.20, green: 0.48, blue: 0.32)],
                startPoint: .top, endPoint: .bottom
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                TopBarView(store: store, onShop: onShop)
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                path
            }
        }
    }

    private var path: some View {
        GeometryReader { geo in
            mapContent(width: geo.size.width)
        }
    }

    private func mapContent(width: CGFloat) -> some View {
        let height = CGFloat(nodeCount) * spacing
        let points = nodePoints(width: width, height: height)
        return ScrollView(.vertical, showsIndicators: false) {
            ZStack(alignment: .topLeading) {
                trail(points: points)
                startSign(width: width, height: height)
                ForEach(0..<nodeCount, id: \.self) { i in
                    node(index: i, at: points[i])
                }
            }
            .frame(width: width, height: height)
        }
        .defaultScrollAnchor(.bottom)
    }

    private func nodePoints(width: CGFloat, height: CGFloat) -> [CGPoint] {
        (0..<nodeCount).map { i in
            CGPoint(
                x: width / 2 + width * 0.26 * CGFloat(sin(Double(i) * 0.95)),
                y: height - 70 - CGFloat(i) * spacing
            )
        }
    }

    private func trail(points: [CGPoint]) -> some View {
        Path { p in
            guard let first = points.first else { return }
            p.move(to: first)
            for point in points.dropFirst() { p.addLine(to: point) }
        }
        .stroke(Color.white.opacity(0.45),
                style: StrokeStyle(lineWidth: 16, lineCap: .round, lineJoin: .round))
    }

    private func startSign(width: CGFloat, height: CGFloat) -> some View {
        Text("START")
            .font(Theme.titan(18))
            .foregroundStyle(.white)
            .padding(.horizontal, 14).padding(.vertical, 8)
            .background(Color(red: 0.55, green: 0.38, blue: 0.22), in: RoundedRectangle(cornerRadius: 10))
            .position(x: width / 2, y: height - 16)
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
                    .opacity(unlocked ? 1 : 0.7)

                if completed {
                    starsRow(store.progress.stars(for: level))
                        .offset(y: -2)
                } else if unlocked {
                    Text("\(level)")
                        .font(Theme.titan(24))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.3), radius: 1, y: 1)
                } else {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(.white.opacity(0.85))
                }

                if isCurrent {
                    Image("node_pin")
                        .resizable().scaledToFit()
                        .frame(height: nodeSize * 0.9)
                        .offset(y: -nodeSize * 0.85)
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
                    .foregroundStyle(i < count ? .yellow : .white.opacity(0.5))
            }
        }
    }

}
