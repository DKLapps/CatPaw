import SpriteKit
import GameCore

/// Renders one level's board, translates swipes into engine moves, and drives a
/// `LevelSession` (goals, move limit, win/lose). It's a view of the pure logic.
///
/// Cascade steps are animated by *reconciling* the existing tile nodes against
/// the engine's `boardAfter`: matched tiles fade out, surviving tiles fall to
/// their new rows, and only genuinely new tiles drop in from above. Nodes are
/// never wholesale-recreated mid-cascade, so the board never looks "replaced".
final class GameScene: SKScene {

    private let config: LevelConfig
    private var engine: GameEngine<RandomTileProvider<SystemRandomNumberGenerator>>!
    private let session: LevelSession

    /// Live node grid and the tile each cell currently displays (kept in sync).
    private var tileNodes: [[SKNode?]] = []
    private var displayTiles: [[Tile?]] = []
    private var iceNodes: [Position: SKNode] = [:]

    private var tileSize: CGFloat = 0
    private var boardOrigin = CGPoint.zero

    /// Container holding every gameplay node (tiles, ice, effects) so the whole
    /// board can be shaken as a unit. Lives at the scene origin; only nudged
    /// transiently during a shake, then returned to zero.
    private let worldNode = SKNode()

    private var isAnimating = false
    private var isFinished = false
    /// Whether the one-time level-appear animation has already played.
    private var didAppear = false
    private var swipeStart: Position?
    private var swipeStartPoint: CGPoint?

    private var lastUpdateTime: TimeInterval = 0
    private var lastShownSecond: Int = -1

    var onHUD: ((LevelHUDState) -> Void)?
    var onFinish: ((LevelFinish) -> Void)?
    /// Fires when a booster is actually consumed (hammer applied / shuffle done).
    var onBoosterUsed: ((BoosterKind) -> Void)?

    /// When armed, the next tap on a tile removes it (hammer booster).
    private var hammerArmed = false
    /// Whether the player is currently aiming the hammer.
    var isHammerArmed: Bool { hammerArmed }

    private let swapDuration = 0.16
    private let clearDuration = 0.18
    private let dropDuration = 0.22

    private let appliedBoosts: [BoosterKind]

    init(config: LevelConfig, boosts: [BoosterKind] = []) {
        self.config = config
        self.session = LevelSession(config: config)
        self.appliedBoosts = boosts
        super.init(size: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    // MARK: Setup

    override func didMove(to view: SKView) {
        // Transparent so the SwiftUI level background (Image) shows through.
        backgroundColor = .clear
        scaleMode = .resizeFill
        // Set up the board only once; a re-presentation must not reset it.
        guard engine == nil else { return }
        addChild(worldNode)
        setupEngine()
        layoutMetrics()
        applyBoosts()
        // Guarantee the starting layout has a legal move (reshuffle silently if a
        // freshly generated board happens to be a deadlock).
        var setupRNG = SystemRandomNumberGenerator()
        engine.shuffleUntilPlayable(using: &setupRNG)
        // Animate the first appearance once we have a real size; if the scene is
        // still zero-sized, the staggered fade-in plays from didChangeSize.
        placeBoard(engine.board, fadeIn: size.width > 0)
        if size.width > 0 { didAppear = true }
        buildIce()
        pushHUD()
    }

    /// Applies the pre-level boosts chosen in the start modal.
    private func applyBoosts() {
        for boost in appliedBoosts {
            switch boost {
            case .extraMoves:
                session.addMoves(5)   // no-op on timed levels
                session.addTime(15)   // no-op on moves levels
            case .bombStart:
                placeStartingBomb()
            case .hammer, .shuffle:
                break // in-game boosters, not applied here
            }
        }
    }

    private func placeStartingBomb() {
        let cells = (0..<config.rows).flatMap { row in
            (0..<config.cols).map { Position(row: row, col: $0) }
        }.filter { engine.board.tile(at: $0)?.isSpecial == false }
        guard let position = cells.randomElement() else { return }
        engine.placeSpecial(.bomb, at: position)
    }

    private func setupEngine() {
        var genRNG = SystemRandomNumberGenerator()
        let board = BoardGenerator.generate(
            rows: config.rows, cols: config.cols,
            allowed: config.allowedTypes, rng: &genRNG
        )
        let provider = RandomTileProvider(allowed: config.allowedTypes)
        engine = GameEngine(board: board, provider: provider)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard engine != nil, size.width > 0, !isAnimating else { return }
        layoutMetrics()
        // Play the staggered appear animation the first time we get a real size;
        // later resizes (rotation etc.) just re-lay the board out instantly.
        placeBoard(engine.board, fadeIn: !didAppear)
        didAppear = true
        buildIce()
    }

    /// Drives the countdown for timed levels (no-op for moves levels).
    override func update(_ currentTime: TimeInterval) {
        guard case .time = config.limit, !isFinished else { return }
        if lastUpdateTime == 0 { lastUpdateTime = currentTime; return }
        let delta = currentTime - lastUpdateTime
        lastUpdateTime = currentTime

        session.tick(delta)
        let second = Int(session.timeRemaining.rounded(.up))
        if second != lastShownSecond {
            lastShownSecond = second
            pushHUD()
        }
        if session.status != .playing { checkFinish() }
    }

    private func layoutMetrics() {
        let usableWidth = size.width * 0.92
        tileSize = (usableWidth / CGFloat(config.cols)).rounded(.down)
        let boardWidth = tileSize * CGFloat(config.cols)
        let boardHeight = tileSize * CGFloat(config.rows)
        boardOrigin = CGPoint(
            x: (size.width - boardWidth) / 2,
            y: (size.height - boardHeight) / 2 - size.height * 0.04
        )
    }

    // MARK: Coordinate mapping

    private func point(for position: Position) -> CGPoint {
        let x = boardOrigin.x + (CGFloat(position.col) + 0.5) * tileSize
        let y = boardOrigin.y + (CGFloat(config.rows - 1 - position.row) + 0.5) * tileSize
        return CGPoint(x: x, y: y)
    }

    private func cell(at point: CGPoint) -> Position? {
        let col = Int((point.x - boardOrigin.x) / tileSize)
        let rowFromBottom = Int((point.y - boardOrigin.y) / tileSize)
        let row = config.rows - 1 - rowFromBottom
        let position = Position(row: row, col: col)
        guard row >= 0, row < config.rows, col >= 0, col < config.cols else { return nil }
        return position
    }

    // MARK: Tile nodes

    private var textureCache: [String: SKTexture] = [:]

    /// Crisp texture for a vector tile asset, rendered at the on-screen size.
    private func tileTexture(_ name: String) -> SKTexture? {
        if let cached = textureCache[name] { return cached }
        guard let base = UIImage(named: name) else { return nil }
        let side = tileSize * 0.94
        let format = UIGraphicsImageRendererFormat.preferred()
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        let image = renderer.image { _ in
            base.draw(in: CGRect(x: 0, y: 0, width: side, height: side))
        }
        let texture = SKTexture(image: image)
        textureCache[name] = texture
        return texture
    }

    private func makeTileNode(for tile: Tile) -> SKNode {
        let node = SKNode()
        node.zPosition = 1

        if let texture = tileTexture(TileAppearance.assetName(for: tile.type)) {
            let sprite = SKSpriteNode(texture: texture)
            sprite.size = CGSize(width: tileSize * 0.94, height: tileSize * 0.94)
            node.addChild(sprite)
        } else {
            // Fallback to a coloured chip if the asset is missing.
            let inset = tileSize * 0.08
            let rect = CGRect(x: -tileSize / 2 + inset, y: -tileSize / 2 + inset,
                              width: tileSize - inset * 2, height: tileSize - inset * 2)
            let chip = SKShapeNode(rect: rect, cornerRadius: tileSize * 0.22)
            chip.fillColor = TileAppearance.color(for: tile.type)
            chip.strokeColor = .clear
            node.addChild(chip)
        }

        if tile.isSpecial {
            let ringInset = tileSize * 0.06
            let ring = SKShapeNode(
                rect: CGRect(x: -tileSize / 2 + ringInset, y: -tileSize / 2 + ringInset,
                             width: tileSize - ringInset * 2, height: tileSize - ringInset * 2),
                cornerRadius: tileSize * 0.24)
            ring.strokeColor = .white
            ring.lineWidth = tileSize * 0.06
            ring.fillColor = .clear
            node.addChild(ring)

            if let badge = TileAppearance.specialBadge(for: tile.special) {
                let badgeLabel = SKLabelNode(text: badge)
                badgeLabel.fontSize = tileSize * 0.3
                badgeLabel.verticalAlignmentMode = .top
                badgeLabel.horizontalAlignmentMode = .right
                badgeLabel.position = CGPoint(x: tileSize * 0.4, y: tileSize * 0.4)
                node.addChild(badgeLabel)
            }
        }
        return node
    }

    /// Places every tile at its final position (setup / resize / shuffle).
    private func placeBoard(_ board: Board, fadeIn: Bool = false) {
        for row in tileNodes { for node in row { node?.removeFromParent() } }
        tileNodes = Array(repeating: Array(repeating: nil, count: config.cols), count: config.rows)
        displayTiles = Array(repeating: Array(repeating: nil, count: config.cols), count: config.rows)

        for row in 0..<config.rows {
            for col in 0..<config.cols {
                let position = Position(row: row, col: col)
                guard let tile = board.tile(at: position) else { continue }
                let node = makeTileNode(for: tile)
                node.position = point(for: position)
                if fadeIn {
                    // Diagonal wave: top-left tiles pop in first, bottom-right last.
                    let delay = Double(row + col) * 0.035
                    node.alpha = 0
                    node.setScale(0.5)
                    node.run(.sequence([
                        .wait(forDuration: delay),
                        .group([
                            .fadeIn(withDuration: 0.22),
                            .sequence([
                                .scale(to: 1.12, duration: 0.18),
                                .scale(to: 1, duration: 0.1),
                            ]),
                        ]),
                    ]))
                }
                worldNode.addChild(node)
                tileNodes[row][col] = node
                displayTiles[row][col] = tile
            }
        }
    }

    private func buildIce() {
        for node in iceNodes.values { node.removeFromParent() }
        iceNodes.removeAll()
        for position in session.iceRemaining {
            let node = makeIceNode()
            node.position = point(for: position)
            node.zPosition = 5
            worldNode.addChild(node)
            iceNodes[position] = node
        }
    }

    private func makeIceNode() -> SKNode {
        let inset = tileSize * 0.04
        let rect = CGRect(
            x: -tileSize / 2 + inset, y: -tileSize / 2 + inset,
            width: tileSize - inset * 2, height: tileSize - inset * 2
        )
        let node = SKShapeNode(rect: rect, cornerRadius: tileSize * 0.22)
        node.fillColor = SKColor(red: 0.7, green: 0.9, blue: 1.0, alpha: 0.55)
        node.strokeColor = SKColor.white.withAlphaComponent(0.8)
        node.lineWidth = tileSize * 0.04
        let label = SKLabelNode(text: "🧊")
        label.fontSize = tileSize * 0.4
        label.verticalAlignmentMode = .center
        node.addChild(label)
        return node
    }

    // MARK: Input

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard !isAnimating, !isFinished, let touch = touches.first else { return }
        let location = touch.location(in: self)
        swipeStart = cell(at: location)
        swipeStartPoint = location
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        defer { swipeStart = nil; swipeStartPoint = nil }
        guard !isAnimating, !isFinished,
              let touch = touches.first,
              let start = swipeStart,
              let startPoint = swipeStartPoint else { return }

        let end = touch.location(in: self)
        let dx = end.x - startPoint.x
        let dy = end.y - startPoint.y
        let movement = max(abs(dx), abs(dy))

        // Hammer: a tap (not a swipe) on a tile removes it.
        if hammerArmed {
            hammerArmed = false
            guard movement < tileSize * 0.5 else { return }
            let steps = engine.removeTile(at: start)
            guard !steps.isEmpty else { return }
            AudioManager.shared.play(.boost)
            HapticManager.shared.play(.boost)
            onBoosterUsed?(.hammer)
            isAnimating = true
            play(steps: steps, index: 0)
            return
        }

        guard movement > tileSize * 0.25 else { return }

        let target: Position
        if abs(dx) > abs(dy) {
            target = Position(row: start.row, col: start.col + (dx > 0 ? 1 : -1))
        } else {
            target = Position(row: start.row + (dy > 0 ? -1 : 1), col: start.col)
        }
        guard engine.board.contains(target) else { return }
        performSwap(from: start, to: target)
    }

    // MARK: Boosters

    /// Arms the hammer: the next tile tap will remove that tile.
    func armHammer() {
        guard !isAnimating, !isFinished else { return }
        hammerArmed = true
    }

    /// Shuffles the board (shuffle booster), with a quick fade-in.
    func requestShuffle() {
        guard !isAnimating, !isFinished else { return }
        isAnimating = true
        AudioManager.shared.play(.boost)
        HapticManager.shared.play(.boost)
        var rng = SystemRandomNumberGenerator()
        engine.shuffle(using: &rng)
        onBoosterUsed?(.shuffle)
        placeBoard(engine.board, fadeIn: true)
        run(.wait(forDuration: appearAnimationDuration)) { [weak self] in self?.isAnimating = false }
    }

    /// If the board has no legal move, reshuffle it into a playable layout with a
    /// brief banner + appear animation, so the player is never stuck.
    @discardableResult
    private func resolveDeadlockIfNeeded() -> Bool {
        guard !isFinished, !engine.hasPossibleMove else { return false }
        var rng = SystemRandomNumberGenerator()
        guard engine.shuffleUntilPlayable(using: &rng) else { return false }
        isAnimating = true
        AudioManager.shared.play(.boost)
        HapticManager.shared.play(.boost)
        showNoMovesBanner()
        placeBoard(engine.board, fadeIn: true)
        run(.wait(forDuration: appearAnimationDuration)) { [weak self] in self?.isAnimating = false }
        return true
    }

    /// Wall-clock length of the staggered appear / shuffle animation.
    private var appearAnimationDuration: TimeInterval {
        Double((config.rows - 1) + (config.cols - 1)) * 0.035 + 0.34
    }

    /// A short centred "no moves" notice shown when the board auto-reshuffles.
    private func showNoMovesBanner() {
        let label = SKLabelNode(text: "No moves — shuffling!")
        label.fontName = "TitanOne-Regular"
        label.fontSize = tileSize * 0.42
        label.fontColor = SKColor(red: 1.0, green: 0.95, blue: 0.55, alpha: 1)
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.position = CGPoint(x: size.width / 2, y: size.height / 2)
        label.zPosition = 50
        label.alpha = 0
        label.setScale(0.6)
        addChild(label)
        label.run(.sequence([
            .group([.fadeIn(withDuration: 0.18), .scale(to: 1, duration: 0.18)]),
            .wait(forDuration: 0.5),
            .group([.fadeOut(withDuration: 0.25), .scale(to: 0.6, duration: 0.25)]),
            .removeFromParent(),
        ]))
    }

    // MARK: Move resolution

    private func performSwap(from: Position, to: Position) {
        guard let fromNode = tileNodes[from.row][from.col],
              let toNode = tileNodes[to.row][to.col] else { return }

        isAnimating = true
        fromNode.run(.move(to: point(for: to), duration: swapDuration))
        toNode.run(.move(to: point(for: from), duration: swapDuration)) { [weak self] in
            guard let self else { return }
            self.swapCells(from, to)

            switch self.engine.attemptSwap(from, to) {
            case .invalid:
                AudioManager.shared.play(.invalid)
                HapticManager.shared.play(.invalid)
                // No match: swap the tiles back.
                fromNode.run(.move(to: self.point(for: from), duration: self.swapDuration))
                toNode.run(.move(to: self.point(for: to), duration: self.swapDuration)) { [weak self] in
                    guard let self else { return }
                    self.swapCells(from, to)
                    self.isAnimating = false
                }
            case let .resolved(steps):
                AudioManager.shared.play(.match)
                HapticManager.shared.play(.match)
                self.session.consumeMove()
                self.play(steps: steps, index: 0)
            }
        }
    }

    /// Swaps both the node grid and the displayed-tile grid for two cells.
    private func swapCells(_ a: Position, _ b: Position) {
        let nodeA = tileNodes[a.row][a.col]
        tileNodes[a.row][a.col] = tileNodes[b.row][b.col]
        tileNodes[b.row][b.col] = nodeA
        let tileA = displayTiles[a.row][a.col]
        displayTiles[a.row][a.col] = displayTiles[b.row][b.col]
        displayTiles[b.row][b.col] = tileA
    }

    private func play(steps: [ResolutionStep], index: Int) {
        guard index < steps.count else {
            worldNode.removeAction(forKey: "shake")
            worldNode.position = .zero
            isAnimating = false
            pushHUD()
            checkFinish()
            // The board has settled; if the player is now stuck, reshuffle.
            resolveDeadlockIfNeeded()
            return
        }
        applyStep(steps[index]) { [weak self] in
            self?.play(steps: steps, index: index + 1)
        }
    }

    /// Animates one cascade step: each matched tile pops (quick overshoot) and
    /// bursts into sparks, a floating "+score" rises from the cleared cluster,
    /// the board shakes proportionally to the clear size, then survivors fall.
    private func applyStep(_ step: ResolutionStep, completion: @escaping () -> Void) {
        session.apply(step: step)

        let popLead = 0.07
        let pop = SKAction.sequence([
            .scale(to: 1.3, duration: popLead),
            .group([
                .fadeOut(withDuration: clearDuration),
                .scale(to: 0.1, duration: clearDuration),
            ]),
        ])

        var centroid = CGPoint.zero
        for position in step.cleared {
            let p = point(for: position)
            centroid.x += p.x
            centroid.y += p.y
            let color = displayTiles[position.row][position.col]
                .map { TileAppearance.color(for: $0.type) } ?? .white
            spawnBurst(at: p, color: color)
            if let node = tileNodes[position.row][position.col] {
                node.zPosition = 10
                node.run(.sequence([pop, .removeFromParent()]))
            }
            tileNodes[position.row][position.col] = nil
            displayTiles[position.row][position.col] = nil
            if let ice = iceNodes[position] {
                ice.run(.sequence([.fadeOut(withDuration: clearDuration), .removeFromParent()]))
                iceNodes[position] = nil
            }
        }

        let n = step.cleared.count
        if n > 0 {
            centroid.x /= CGFloat(n)
            centroid.y /= CGFloat(n)
            if step.scoreGained > 0 { spawnScorePop(step.scoreGained, at: centroid) }
            shakeBoard(intensity: min(CGFloat(n) * 1.7, 16))
        }

        run(.wait(forDuration: popLead + clearDuration)) { [weak self] in
            guard let self else { return }
            self.reconcile(to: step.boardAfter)
            self.pushHUD()
            self.run(.wait(forDuration: self.dropDuration), completion: completion)
        }
    }

    /// Falls surviving tiles to their new rows and drops in new tiles per column,
    /// matching the engine's gravity + refill in `board`.
    private func reconcile(to board: Board) {
        var nextNodes: [[SKNode?]] = Array(
            repeating: Array(repeating: nil, count: config.cols), count: config.rows)

        for col in 0..<config.cols {
            var survivors: [(node: SKNode, tile: Tile)] = []
            for row in 0..<config.rows {
                if let node = tileNodes[row][col], let tile = displayTiles[row][col] {
                    survivors.append((node, tile))
                }
            }
            let holes = config.rows - survivors.count

            // New tiles fall into the top `holes` rows, from above the board.
            for row in 0..<holes {
                let position = Position(row: row, col: col)
                guard let tile = board.tile(at: position) else { continue }
                let node = makeTileNode(for: tile)
                let target = point(for: position)
                node.position = CGPoint(x: target.x, y: target.y + CGFloat(holes - row) * tileSize)
                worldNode.addChild(node)
                node.run(.sequence([dropMove(to: target), landingSquash()]))
                nextNodes[row][col] = node
            }

            // Surviving tiles keep their identity and fall to the remaining rows.
            for (offset, survivor) in survivors.enumerated() {
                let finalRow = holes + offset
                let position = Position(row: finalRow, col: col)
                guard let targetTile = board.tile(at: position) else { continue }
                let target = point(for: position)
                let fell = survivor.node.position.y - target.y > 1
                if survivor.tile == targetTile {
                    survivor.node.run(fell ? .sequence([dropMove(to: target), landingSquash()])
                                           : dropMove(to: target))
                    nextNodes[finalRow][col] = survivor.node
                } else {
                    // The tile changed in place (e.g. it became a special piece):
                    // swap in a fresh node, animating from the old position.
                    let replacement = makeTileNode(for: targetTile)
                    replacement.position = survivor.node.position
                    worldNode.addChild(replacement)
                    survivor.node.removeFromParent()
                    replacement.run(fell ? .sequence([dropMove(to: target), landingSquash()])
                                         : dropMove(to: target))
                    nextNodes[finalRow][col] = replacement
                }
            }
        }

        tileNodes = nextNodes
        for row in 0..<config.rows {
            for col in 0..<config.cols {
                displayTiles[row][col] = board.tile(at: Position(row: row, col: col))
            }
        }
    }

    // MARK: Juice / effects

    /// A drop animation that eases in (accelerating, like gravity).
    private func dropMove(to target: CGPoint) -> SKAction {
        let move = SKAction.move(to: target, duration: dropDuration)
        move.timingMode = .easeIn
        return move
    }

    /// A quick squash-and-stretch as a tile lands.
    private func landingSquash() -> SKAction {
        .sequence([
            .scaleX(to: 1.12, y: 0.86, duration: 0.06),
            .scaleX(to: 1, y: 1, duration: 0.09),
        ])
    }

    /// A soft radial-gradient dot used as the spark particle (generated once).
    private lazy var sparkTexture: SKTexture = {
        let d: CGFloat = 24
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: d, height: d))
        let image = renderer.image { ctx in
            let cg = ctx.cgContext
            let colors = [UIColor.white.cgColor,
                          UIColor.white.withAlphaComponent(0).cgColor] as CFArray
            guard let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(),
                                        colors: colors, locations: [0, 1]) else { return }
            let c = CGPoint(x: d / 2, y: d / 2)
            cg.drawRadialGradient(grad, startCenter: c, startRadius: 0,
                                  endCenter: c, endRadius: d / 2, options: [])
        }
        return SKTexture(image: image)
    }()

    /// Emits a short additive spark burst tinted to the cleared tile's colour.
    private func spawnBurst(at point: CGPoint, color: SKColor) {
        let emitter = SKEmitterNode()
        emitter.particleTexture = sparkTexture
        emitter.position = point
        emitter.zPosition = 20
        emitter.numParticlesToEmit = 16
        emitter.particleBirthRate = 1800
        emitter.particleLifetime = 0.5
        emitter.particleLifetimeRange = 0.2
        emitter.emissionAngleRange = .pi * 2
        emitter.particleSpeed = tileSize * 2.4
        emitter.particleSpeedRange = tileSize * 1.6
        emitter.particleScale = 0.55
        emitter.particleScaleRange = 0.3
        emitter.particleScaleSpeed = -0.9
        emitter.particleAlpha = 0.95
        emitter.particleAlphaSpeed = -1.7
        emitter.particleColor = color
        emitter.particleColorBlendFactor = 1
        emitter.particleBlendMode = .add
        worldNode.addChild(emitter)
        emitter.run(.sequence([.wait(forDuration: 0.8), .removeFromParent()]))
    }

    /// A floating "+N" that pops in, rises, and fades.
    private func spawnScorePop(_ amount: Int, at point: CGPoint) {
        let label = SKLabelNode(text: "+\(amount)")
        label.fontName = "TitanOne-Regular"
        label.fontSize = tileSize * 0.46
        label.fontColor = SKColor(red: 1.0, green: 0.95, blue: 0.55, alpha: 1)
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.position = point
        label.zPosition = 30
        label.setScale(0.3)
        worldNode.addChild(label)
        label.run(.sequence([
            .group([.scale(to: 1, duration: 0.16),
                    .moveBy(x: 0, y: tileSize * 0.5, duration: 0.5)]),
            .group([.fadeOut(withDuration: 0.22),
                    .moveBy(x: 0, y: tileSize * 0.35, duration: 0.22)]),
            .removeFromParent(),
        ]))
    }

    /// Nudges the whole board back and forth with decaying magnitude.
    private func shakeBoard(intensity: CGFloat) {
        guard intensity > 0 else { return }
        let steps = 7
        var actions: [SKAction] = []
        for i in 0..<steps {
            let damp = 1 - CGFloat(i) / CGFloat(steps)
            let mag = intensity * damp
            let dx = (i % 2 == 0 ? mag : -mag)
            let dy = (i % 2 == 0 ? -mag : mag) * 0.5
            let move = SKAction.move(to: CGPoint(x: dx, y: dy), duration: 0.035)
            move.timingMode = .easeOut
            actions.append(move)
        }
        actions.append(.move(to: .zero, duration: 0.04))
        worldNode.run(.sequence(actions), withKey: "shake")
    }

    // MARK: HUD & finish

    private func pushHUD() {
        var goals: [GoalChip] = []
        for goal in config.goals {
            switch goal {
            case let .collect(type, count):
                let current = min(session.collected[type, default: 0], count)
                goals.append(GoalChip(symbol: TileAppearance.assetName(for: type), current: current, target: count))
            case .clearIce:
                let total = config.ice.count
                goals.append(GoalChip(symbol: "🧊", current: total - session.iceRemaining.count, target: total))
            }
        }
        let isTimed: Bool
        if case .time = config.limit { isTimed = true } else { isTimed = false }
        onHUD?(LevelHUDState(
            movesRemaining: session.movesRemaining,
            timeRemaining: session.timeRemaining,
            isTimed: isTimed,
            goals: goals,
            score: session.score
        ))
    }

    private func checkFinish() {
        guard !isFinished, session.status != .playing else { return }
        isFinished = true
        let didWin = session.status == .won
        AudioManager.shared.play(didWin ? .win : .lose)
        HapticManager.shared.play(didWin ? .win : .lose)
        onFinish?(LevelFinish(didWin: didWin, stars: didWin ? max(1, session.stars) : 0, score: session.score))
    }
}
