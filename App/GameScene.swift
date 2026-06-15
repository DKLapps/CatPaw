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

    private var isAnimating = false
    private var isFinished = false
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
        backgroundColor = SKColor(red: 0.36, green: 0.20, blue: 0.55, alpha: 1)
        scaleMode = .resizeFill
        // Set up the board only once; a re-presentation must not reset it.
        guard engine == nil else { return }
        setupEngine()
        layoutMetrics()
        applyBoosts()
        placeBoard(engine.board)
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
        placeBoard(engine.board)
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
                    node.alpha = 0
                    node.setScale(0.6)
                    node.run(.group([.fadeIn(withDuration: 0.25), .scale(to: 1, duration: 0.25)]))
                }
                addChild(node)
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
            addChild(node)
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
        var rng = SystemRandomNumberGenerator()
        engine.shuffle(using: &rng)
        onBoosterUsed?(.shuffle)
        placeBoard(engine.board, fadeIn: true)
        run(.wait(forDuration: 0.28)) { [weak self] in self?.isAnimating = false }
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
                // No match: swap the tiles back.
                fromNode.run(.move(to: self.point(for: from), duration: self.swapDuration))
                toNode.run(.move(to: self.point(for: to), duration: self.swapDuration)) { [weak self] in
                    guard let self else { return }
                    self.swapCells(from, to)
                    self.isAnimating = false
                }
            case let .resolved(steps):
                AudioManager.shared.play(.match)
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
            isAnimating = false
            pushHUD()
            checkFinish()
            return
        }
        applyStep(steps[index]) { [weak self] in
            self?.play(steps: steps, index: index + 1)
        }
    }

    /// Animates one cascade step: fade matched tiles, then fall + spawn.
    private func applyStep(_ step: ResolutionStep, completion: @escaping () -> Void) {
        session.apply(step: step)

        let fade = SKAction.group([
            .fadeOut(withDuration: clearDuration),
            .scale(to: 0.1, duration: clearDuration),
        ])
        for position in step.cleared {
            if let node = tileNodes[position.row][position.col] {
                node.run(.sequence([fade, .removeFromParent()]))
            }
            tileNodes[position.row][position.col] = nil
            displayTiles[position.row][position.col] = nil
            if let ice = iceNodes[position] {
                ice.run(.sequence([.fadeOut(withDuration: clearDuration), .removeFromParent()]))
                iceNodes[position] = nil
            }
        }

        run(.wait(forDuration: clearDuration)) { [weak self] in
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
                addChild(node)
                node.run(.move(to: target, duration: dropDuration))
                nextNodes[row][col] = node
            }

            // Surviving tiles keep their identity and fall to the remaining rows.
            for (offset, survivor) in survivors.enumerated() {
                let finalRow = holes + offset
                let position = Position(row: finalRow, col: col)
                guard let targetTile = board.tile(at: position) else { continue }
                let target = point(for: position)
                if survivor.tile == targetTile {
                    survivor.node.run(.move(to: target, duration: dropDuration))
                    nextNodes[finalRow][col] = survivor.node
                } else {
                    // The tile changed in place (e.g. it became a special piece):
                    // swap in a fresh node, animating from the old position.
                    let replacement = makeTileNode(for: targetTile)
                    replacement.position = survivor.node.position
                    addChild(replacement)
                    survivor.node.removeFromParent()
                    replacement.run(.move(to: target, duration: dropDuration))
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

    // MARK: HUD & finish

    private func pushHUD() {
        var goals: [GoalChip] = []
        for goal in config.goals {
            switch goal {
            case let .collect(type, count):
                let current = min(session.collected[type, default: 0], count)
                goals.append(GoalChip(symbol: TileAppearance.glyph(for: type), current: current, target: count))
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
        onFinish?(LevelFinish(didWin: didWin, stars: didWin ? max(1, session.stars) : 0, score: session.score))
    }
}
