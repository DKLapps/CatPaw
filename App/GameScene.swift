import SpriteKit
import GameCore

/// Renders one level's board, translates swipes into engine moves, and drives a
/// `LevelSession` (goals, move limit, win/lose). It's a view of the pure logic:
/// it animates the cascade steps the engine returns and pushes HUD updates out.
final class GameScene: SKScene {

    private let config: LevelConfig
    private var engine: GameEngine<RandomTileProvider<SystemRandomNumberGenerator>>!
    private let session: LevelSession

    private var tileNodes: [[SKNode?]] = []
    private var iceNodes: [Position: SKNode] = [:]

    private var tileSize: CGFloat = 0
    private var boardOrigin = CGPoint.zero

    private var isAnimating = false
    private var isFinished = false
    private var swipeStart: Position?
    private var swipeStartPoint: CGPoint?

    /// Pushes live HUD state (moves, goals, score) to SwiftUI.
    var onHUD: ((LevelHUDState) -> Void)?
    /// Fires once when the level is won or lost.
    var onFinish: ((LevelFinish) -> Void)?

    private let swapDuration = 0.16
    private let clearDuration = 0.18
    private let dropDuration = 0.22

    init(config: LevelConfig) {
        self.config = config
        self.session = LevelSession(config: config)
        super.init(size: .zero)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    // MARK: Setup

    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.36, green: 0.20, blue: 0.55, alpha: 1)
        scaleMode = .resizeFill
        setupEngine()
        layoutMetrics()
        rebuild(from: engine.board, animated: false)
        buildIce()
        pushHUD()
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
        guard engine != nil, size.width > 0 else { return }
        layoutMetrics()
        rebuild(from: engine.board, animated: false)
        buildIce()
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

    // MARK: Rendering

    private func makeTileNode(for tile: Tile) -> SKNode {
        let inset = tileSize * 0.08
        let rect = CGRect(
            x: -tileSize / 2 + inset, y: -tileSize / 2 + inset,
            width: tileSize - inset * 2, height: tileSize - inset * 2
        )
        let node = SKShapeNode(rect: rect, cornerRadius: tileSize * 0.22)
        node.fillColor = TileAppearance.color(for: tile.type)
        node.strokeColor = tile.isSpecial ? .white : .clear
        node.lineWidth = tile.isSpecial ? tileSize * 0.07 : 0
        node.zPosition = 1

        let label = SKLabelNode(text: TileAppearance.glyph(for: tile.type))
        label.fontSize = tileSize * 0.5
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        node.addChild(label)

        if let badge = TileAppearance.specialBadge(for: tile.special) {
            let badgeLabel = SKLabelNode(text: badge)
            badgeLabel.fontSize = tileSize * 0.3
            badgeLabel.verticalAlignmentMode = .top
            badgeLabel.horizontalAlignmentMode = .right
            badgeLabel.position = CGPoint(x: tileSize * 0.38, y: tileSize * 0.38)
            node.addChild(badgeLabel)
        }
        return node
    }

    private func rebuild(from board: Board, animated: Bool) {
        for row in tileNodes { for node in row { node?.removeFromParent() } }
        tileNodes = Array(repeating: Array(repeating: nil, count: config.cols), count: config.rows)

        for row in 0..<config.rows {
            for col in 0..<config.cols {
                let position = Position(row: row, col: col)
                guard let tile = board.tile(at: position) else { continue }
                let node = makeTileNode(for: tile)
                let target = point(for: position)
                node.position = animated
                    ? CGPoint(x: target.x, y: target.y + size.height * 0.6)
                    : target
                addChild(node)
                tileNodes[row][col] = node
                if animated { node.run(.move(to: target, duration: dropDuration)) }
            }
        }
    }

    /// Draws the ice overlay for cells that still hold ice.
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
        guard max(abs(dx), abs(dy)) > tileSize * 0.25 else { return }

        let target: Position
        if abs(dx) > abs(dy) {
            target = Position(row: start.row, col: start.col + (dx > 0 ? 1 : -1))
        } else {
            target = Position(row: start.row + (dy > 0 ? -1 : 1), col: start.col)
        }
        guard engine.board.contains(target) else { return }
        performSwap(from: start, to: target)
    }

    // MARK: Move resolution

    private func performSwap(from: Position, to: Position) {
        guard let fromNode = tileNodes[from.row][from.col],
              let toNode = tileNodes[to.row][to.col] else { return }

        isAnimating = true
        fromNode.run(.move(to: point(for: to), duration: swapDuration))
        toNode.run(.move(to: point(for: from), duration: swapDuration)) { [weak self] in
            guard let self else { return }
            self.tileNodes[to.row][to.col] = fromNode
            self.tileNodes[from.row][from.col] = toNode

            switch self.engine.attemptSwap(from, to) {
            case .invalid:
                self.revertSwap(from: from, to: to, fromNode: fromNode, toNode: toNode)
            case let .resolved(steps):
                self.session.consumeMove()
                self.play(steps: steps, index: 0)
            }
        }
    }

    private func revertSwap(from: Position, to: Position, fromNode: SKNode, toNode: SKNode) {
        fromNode.run(.move(to: point(for: from), duration: swapDuration))
        toNode.run(.move(to: point(for: to), duration: swapDuration)) { [weak self] in
            guard let self else { return }
            self.tileNodes[from.row][from.col] = fromNode
            self.tileNodes[to.row][to.col] = toNode
            self.isAnimating = false
        }
    }

    private func play(steps: [ResolutionStep], index: Int) {
        guard index < steps.count else {
            isAnimating = false
            pushHUD()
            checkFinish()
            return
        }
        let step = steps[index]
        session.apply(step: step)

        let clear = SKAction.group([
            .fadeOut(withDuration: clearDuration),
            .scale(to: 0.1, duration: clearDuration),
        ])
        for position in step.cleared {
            tileNodes[position.row][position.col]?.run(clear)
            iceNodes[position]?.run(.sequence([.fadeOut(withDuration: clearDuration), .removeFromParent()]))
            iceNodes[position] = nil
        }

        run(.wait(forDuration: clearDuration)) { [weak self] in
            guard let self else { return }
            self.rebuild(from: step.boardAfter, animated: true)
            self.pushHUD()
            self.run(.wait(forDuration: self.dropDuration)) { [weak self] in
                self?.play(steps: steps, index: index + 1)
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
        onHUD?(LevelHUDState(movesRemaining: session.movesRemaining, goals: goals, score: session.score))
    }

    private func checkFinish() {
        guard !isFinished, session.status != .playing else { return }
        isFinished = true
        let didWin = session.status == .won
        onFinish?(LevelFinish(didWin: didWin, stars: didWin ? max(1, session.stars) : 0, score: session.score))
    }
}
