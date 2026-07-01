import SwiftUI

/// The level-map screen: the painted map background with interactive level nodes
/// placed along the path, plus the floating currency top bar.
struct LevelMapView: View {
    @ObservedObject var store: ProgressStore
    var availableLevels: Int
    var onShop: () -> Void
    var onSelectLevel: (Int) -> Void

    @State private var showSettings = false

    private let nodeSize: CGFloat = 64
    private let mapAspect: CGFloat = 6210.0 / 1170.0

    /// Node positions as fractions of the map image (x, y-from-top), bottom → top.
    /// Sampled on the painted road centre (alpha-tracked, since `road_bg` is a
    /// transparent overlay rather than a flat-colour path) by walking the path
    /// continuity from the bottom — the raw widest-run heuristic in
    /// `tools/path_sampler.swift` picks up false-wide runs where this road's tight
    /// switchbacks make a whole row opaque. Rerun/re-derive when the road art changes.
    private let pathPoints: [CGPoint] = [
        CGPoint(x: 0.712, y: 0.900),
        CGPoint(x: 0.295, y: 0.837),
        CGPoint(x: 0.509, y: 0.770),
        CGPoint(x: 0.679, y: 0.712),
        CGPoint(x: 0.244, y: 0.649),
        CGPoint(x: 0.728, y: 0.586),
        CGPoint(x: 0.244, y: 0.523),
        CGPoint(x: 0.731, y: 0.470),
        CGPoint(x: 0.401, y: 0.398),
        CGPoint(x: 0.438, y: 0.335),
    ]

    var body: some View {
        ZStack(alignment: .top) {
            Theme.mapGreen.ignoresSafeArea()
            mapScroll
            TopBarView(
                store: store,
                onShop: onShop,
                onSettings: { AudioManager.shared.play(.button); HapticManager.shared.play(.button); showSettings = true }
            )
            .padding(.horizontal, Theme.Spacing.lg)
            .padding(.top, Theme.Spacing.sm)

            if showSettings {
                SettingsView(store: store, onClose: { showSettings = false })
                    .transition(.opacity)
            }
        }
        .animation(.snappy, value: showSettings)
    }

    /// How much wider than the screen the map is drawn — it's a vertical strip,
    /// so it overflows the viewport and scrolls. Larger = more zoomed in. At 1.7
    /// the visible band is x∈[0.21,0.79], which keeps the castle + FINISH sign in
    /// frame at the top.
    private let zoom: CGFloat = 1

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
                    // The winding road is a separate transparent overlay, aligned
                    // pixel-for-pixel with map_bg, so it can be swapped per world.
                    Image("road_bg")
                        .resizable()
                        .frame(width: mapW, height: mapH)
                    // Animated scenery, drawn over the painted map but behind the
                    // (tappable) level nodes. Indices give stable identity so a
                    // parent re-render doesn't restart the looping animations.
                    ForEach(decorations.indices, id: \.self) { i in
                        let d = decorations[i]
                        DecorationView(asset: d.asset, width: d.widthFrac * mapW,
                                       kind: d.kind, phase: d.phase, seed: i)
                            .position(x: d.x * mapW, y: d.y * mapH)
                    }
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

        // Since unlocked levels run 1...highestUnlocked, "completed" and
        // "isCurrent" already partition every unlocked level — the pin art
        // itself (not an extra overlay) now carries the completed/current/
        // locked state, one asset per state.
        let pinAsset = completed ? "pin_completed" : (isCurrent ? "pin_current" : "pin_locked")

        Button {
            if unlocked { onSelectLevel(level) }
        } label: {
            ZStack {
                Image(pinAsset)
                    .resizable().scaledToFit()
                    .frame(width: nodeSize * 1.5)
                    // Locked nodes keep full color/opacity — the pin art + lock badge signal locked.

                // Every state — completed, current, and locked — shows the level
                // number centred on the pin's cream circle. Completed levels get
                // the star row as a separate overlay on top, at its own fixed
                // placement, independent of the number.
                Text("\(level)")
                    .font(Theme.TextStyle.heading)
                    .foregroundStyle(Theme.textOnLight)

                if completed {
                    StarRow(filled: store.progress.stars(for: level), size: 32, spacing: 1)
                        .offset(y: 24)
                }
            }
        }
        .buttonStyle(.plain)
        // Use hit-testing (not .disabled) so locked nodes aren't auto-dimmed.
        .allowsHitTesting(unlocked)
        .position(point)
    }

    // MARK: Animated scenery

    /// How a decoration moves. `sway` rocks around its base, `bob` floats up and
    /// down, `butterfly` wanders chaotically while flapping, `still` never moves.
    fileprivate enum DecoKind {
        case sway(Double)   // max tilt in degrees
        case bob(Double)    // vertical travel in points
        case butterfly
        case still
    }

    /// One placed scenery sprite. Position/size are fractions of the map image so
    /// they track the zoom and scroll exactly like the level nodes.
    fileprivate struct Deco {
        let asset: String
        let x: CGFloat
        let y: CGFloat
        let widthFrac: CGFloat
        let kind: DecoKind
        var phase: Double = 0   // animation start delay, to desync identical sprites
    }

    /// Curated placements over the green areas. Only the map band x∈[0.21,0.79]
    /// is ever on-screen (the strip is zoomed 1.7× and centred), so every sprite
    /// stays within that range and clear of the path/castle/sign.
    private let decorations: [Deco] = [
        // Trees near the castle, plus a few drifting leaves — sat on the grassy
        // ledge below the castle (y≈0.19–0.24 in the sky-castle art), not the
        // castle facade itself.
        Deco(asset: "deco_tree1",  x: 0.63, y: 0.235, widthFrac: 0.22, kind: .sway(2.5)),
        Deco(asset: "deco_tree2",  x: 0.37, y: 0.230, widthFrac: 0.10, kind: .sway(3), phase: 0.6),
        Deco(asset: "deco_leaves", x: 0.54, y: 0.205, widthFrac: 0.05, kind: .sway(9), phase: 0.4),
        // Individual butterflies fluttering over open grass, each on its own path
        Deco(asset: "deco_butterfly", x: 0.62, y: 0.29, widthFrac: 0.075, kind: .butterfly),
        Deco(asset: "deco_butterfly", x: 0.40, y: 0.25, widthFrac: 0.055, kind: .butterfly, phase: 0.7),
        Deco(asset: "deco_butterfly", x: 0.34, y: 0.59, widthFrac: 0.065, kind: .butterfly, phase: 1.3),
        Deco(asset: "deco_butterfly", x: 0.66, y: 0.49, widthFrac: 0.05,  kind: .butterfly, phase: 0.4),
        Deco(asset: "deco_butterfly", x: 0.53, y: 0.72, widthFrac: 0.06,  kind: .butterfly, phase: 1.0),
        // Grass tufts
        Deco(asset: "deco_grass", x: 0.34, y: 0.36, widthFrac: 0.05,  kind: .sway(5), phase: 0.2),
        Deco(asset: "deco_grass", x: 0.66, y: 0.66, widthFrac: 0.05,  kind: .sway(5), phase: 0.8),
        Deco(asset: "deco_grass", x: 0.40, y: 0.84, widthFrac: 0.045, kind: .sway(5), phase: 1.0),
        // Flowers
        Deco(asset: "deco_flower1", x: 0.66, y: 0.55, widthFrac: 0.06,  kind: .sway(4), phase: 0.3),
        Deco(asset: "deco_flower1", x: 0.33, y: 0.72, widthFrac: 0.055, kind: .sway(4), phase: 0.9),
        Deco(asset: "deco_flower2", x: 0.58, y: 0.80, widthFrac: 0.04,  kind: .sway(4), phase: 0.5),
        // A ball of yarn near START (a cat toy) + the foliage frame along the
        // bottom — both static.
        Deco(asset: "deco_clew",    x: 0.66, y: 0.855, widthFrac: 0.09, kind: .still),
        Deco(asset: "deco_flowers", x: 0.50, y: 0.95,  widthFrac: 0.48, kind: .still),
    ]

    /// Renders one decoration with a looping, self-contained animation.
    fileprivate struct DecorationView: View {
        let asset: String
        let width: CGFloat
        let kind: DecoKind
        let phase: Double
        var seed: Int = 0

        @State private var on = false   // drives sway/bob oscillation

        private var image: some View {
            Image(asset).resizable().scaledToFit().frame(width: width)
        }

        var body: some View {
            switch kind {
            case let .sway(angle):
                image
                    .rotationEffect(.degrees(on ? angle : -angle), anchor: .bottom)
                    .onAppear { animateOscillation(duration: 2.6) }
            case let .bob(distance):
                image
                    .offset(y: on ? -distance : distance)
                    .onAppear { animateOscillation(duration: 2.2) }
            case .butterfly:
                butterfly
            case .still:
                image
            }
        }

        private func animateOscillation(duration: Double) {
            withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true).delay(phase)) {
                on = true
            }
        }

        /// Continuous, non-repetitive wandering driven by a sum of incommensurate
        /// sines (a different mix per `seed`), so each butterfly flies its own
        /// chaotic path while flapping. `TimelineView(.animation)` ticks per frame.
        private var butterfly: some View {
            TimelineView(.animation) { context in
                let t = context.date.timeIntervalSinceReferenceDate
                let s = Double(seed)
                let fx = 0.45 + Double(seed % 3) * 0.17
                let fy = 0.33 + Double(seed % 4) * 0.13
                let ampX = width * 1.3
                let ampY = width * 0.95
                let dx = ampX * (sin(t * fx + s * 1.7) + 0.45 * sin(t * fx * 2.7 + s))
                let dy = ampY * (sin(t * fy + s * 0.9) + 0.35 * cos(t * fy * 1.9 + s * 2.1))
                let flap = 1.0 - 0.42 * abs(sin(t * 6.5 + s))   // wing-flap squash
                let bank = 18.0 * sin(t * fx + s * 1.7)
                image
                    .scaleEffect(x: flap, y: 1)
                    .rotationEffect(.degrees(bank))
                    .offset(x: dx, y: dy)
            }
        }
    }
}

#Preview {
    LevelMapView(store: ProgressStore(), availableLevels: 10, onShop: {}, onSelectLevel: { _ in })
}
