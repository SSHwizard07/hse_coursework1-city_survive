import SpriteKit

final class GameScene: SKScene {
    enum PhysicsCategory {
        static let player: UInt32 = 1 << 0
        static let enemy: UInt32 = 1 << 1
        static let projectile: UInt32 = 1 << 2
        static let pickup: UInt32 = 1 << 3
        static let obstacle: UInt32 = 1 << 4
        static let healingCache: UInt32 = 1 << 5
    }

    let worldNode = SKNode()
    let arenaLayer = SKNode()
    let obstacleLayer = SKNode()
    let pickupLayer = SKNode()
    let enemyLayer = SKNode()
    let projectileLayer = SKNode()
    let cameraNode = SKCameraNode()
    let hudNode = SKNode()
    let hudTopMask = SKShapeNode()
    let overlayNode = SKNode()
    let overlayDimmer = SKShapeNode()
    let gameOverContainer = SKNode()
    let upgradeContainer = SKNode()
    let pauseContainer = SKNode()

    let player = PlayerNode(circleOfRadius: GameBalance.playerRadius)
    let playerLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let timerLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let gameOverLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let runOverTitleNode = SKSpriteNode()
    let survivedTitleNode = SKSpriteNode()
    let upgradeLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let restartPanel = SKShapeNode(rectOf: CGSize(width: 700, height: 178), cornerRadius: 18)
    let restartLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let menuPanel = SKShapeNode(rectOf: CGSize(width: 700, height: 178), cornerRadius: 18)
    let menuLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let pauseButtonPanel = SKShapeNode(rectOf: CGSize(width: 46, height: 34), cornerRadius: 8)
    let pauseTitleLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let pauseTitleNode = SKSpriteNode()
    let resumePanel = SKShapeNode(rectOf: CGSize(width: 700, height: 178), cornerRadius: 18)
    let resumeLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let endRunPanel = SKShapeNode(rectOf: CGSize(width: 700, height: 178), cornerRadius: 18)
    let endRunLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let debugTogglePanel = SKShapeNode(rectOf: CGSize(width: 88, height: 34), cornerRadius: 8)
    let debugToggleLabel = SKLabelNode(fontNamed: GameTheme.Fonts.caption)
    let upgradePromptLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let upgradeOptionPanels = [
        SKShapeNode(rectOf: CGSize(width: 280, height: 84), cornerRadius: 18),
        SKShapeNode(rectOf: CGSize(width: 280, height: 84), cornerRadius: 18),
        SKShapeNode(rectOf: CGSize(width: 280, height: 84), cornerRadius: 18)
    ]
    let upgradeOptionLabels = [
        SKLabelNode(fontNamed: GameTheme.Fonts.body),
        SKLabelNode(fontNamed: GameTheme.Fonts.body),
        SKLabelNode(fontNamed: GameTheme.Fonts.body)
    ]
    let upgradeOptionIconNodes = [
        SKSpriteNode(),
        SKSpriteNode(),
        SKSpriteNode()
    ]
    let joystickBase = SKShapeNode(circleOfRadius: 52)
    let joystickKnob = SKShapeNode(circleOfRadius: 24)
    let joystickActivationRadius: CGFloat = 40
    let hudSlotNode = SKNode()
    let weaponSlotNodes = (0..<GameBalance.maxWeaponSlots).map { _ in SKSpriteNode() }
    let statusSlotNodes = (0..<GameBalance.maxPassiveSlots).map { _ in SKSpriteNode() }
    let runCounterNode = SKNode()
    let killCounterIcon = SKSpriteNode()
    let killCounterColonLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let killCounterValueLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let coinCounterIcon = SKSpriteNode()
    let coinCounterColonLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let coinCounterValueLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    let debugPanel = SKNode()
    let debugEnemyPreviewNode = SKNode()
    let debugStatusLabel = SKLabelNode(fontNamed: GameTheme.Fonts.caption)
    let debugSpeedSliderTrack = SKShapeNode(rectOf: CGSize(width: 244, height: 6), cornerRadius: 3)
    let debugSpeedSliderKnob = SKShapeNode(circleOfRadius: 12)
    let debugSpeedSliderLabel = SKLabelNode(fontNamed: GameTheme.Fonts.caption)
    var debugButtons: [String: SKShapeNode] = [:]
    var debugButtonLabels: [String: SKLabelNode] = [:]
    var isDraggingDebugSpeedSlider = false

    let level: LevelDefinition
    let runtime = GameRuntime()
    let contactRouter = PhysicsContactRouter()
    var inputState = InputState()
    var runState = RunState()
    var worldState = WorldState()
    var mapState: MapState
    var lastSafeEnemyPositions: [ObjectIdentifier: CGPoint] = [:]

    init(size: CGSize, level: LevelDefinition = LevelCatalog.defaultLevel) {
        self.level = level
        self.mapState = MapGenerator.generate(
            arenaSize: level.arenaSize,
            obstacleCount: level.obstacleCount,
            playerSafeRadius: level.playerSafeRadius,
            seed: level.mapSeed
        )
        super.init(size: size)
    }

    required init?(coder aDecoder: NSCoder) {
        self.level = LevelCatalog.defaultLevel
        self.mapState = MapGenerator.generate(
            arenaSize: LevelCatalog.defaultLevel.arenaSize,
            obstacleCount: LevelCatalog.defaultLevel.obstacleCount,
            playerSafeRadius: LevelCatalog.defaultLevel.playerSafeRadius,
            seed: LevelCatalog.defaultLevel.mapSeed
        )
        super.init(coder: aDecoder)
    }

    override func didMove(to view: SKView) {
        configureScene(on: view)
        assembleSceneGraph()
        buildArena()
        buildMapObstacles()
        buildPlayer()
        buildHUD()
        buildOverlay()
        buildDebugControlsIfNeeded()
        configureDebugRunIfNeeded()
        applyUITestLaunchArguments()
    }

    private func configureScene(on view: SKView) {
        backgroundColor = GameTheme.Colors.sceneBackground
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        physicsWorld.gravity = .zero
        physicsWorld.contactDelegate = self
        view.accessibilityIdentifier = "gameSceneView"
        view.accessibilityValue = "running"
    }

    private func assembleSceneGraph() {
        addChild(worldNode)
        worldNode.addChild(arenaLayer)
        worldNode.addChild(obstacleLayer)
        worldNode.addChild(pickupLayer)
        worldNode.addChild(enemyLayer)
        worldNode.addChild(projectileLayer)
        addChild(cameraNode)
        camera = cameraNode
        cameraNode.addChild(hudNode)
        cameraNode.addChild(overlayNode)
    }

    private func applyUITestLaunchArguments() {
        let arguments = ProcessInfo.processInfo.arguments
        guard arguments.contains("UITestShowGameOver") else { return }

        runState.isGameOver = true
        configureGameOverSummary(survivedTime: "00:00")
        showGameOverOverlay()

        if arguments.contains("UITestAutoReturnToMenu") {
            DispatchQueue.main.async { [weak self] in
                self?.returnToMenu()
            }
        } else if arguments.contains("UITestAutoRestartFromGameOver") {
            DispatchQueue.main.async { [weak self] in
                self?.restartRun()
            }
        }
    }

    override func update(_ currentTime: TimeInterval) {
        if runState.lastUpdateTime == 0 {
            runState.lastUpdateTime = currentTime
            return
        }

        let deltaTime = min(currentTime - runState.lastUpdateTime, 1.0 / 20.0)
        runState.lastUpdateTime = currentTime

        guard !runState.isPaused, !runState.isGameOver, !runState.isUpgradeSelectionPresented else { return }

        runtime.update(scene: self, deltaTime: deltaTime)
    }

    override func didSimulatePhysics() {
        keepEnemiesInsideCurrentMap()
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        updateUILayout()
    }
}

extension GameScene {
    func buildMapObstacles() {
        obstacleLayer.removeAllChildren()
        worldState.obstacles.removeAll(keepingCapacity: true)
        let renderer = MapRenderer(level: level)
        let debugGalleryExclusionFrame = debugEnemyPreviewFrame(padding: 220)

        for obstacleDefinition in mapState.obstacles {
            if let debugGalleryExclusionFrame,
               obstacleDefinition.frame.intersects(debugGalleryExclusionFrame) {
                continue
            }
            let obstacle = GameNodeFactory.makeObstacle(definition: obstacleDefinition)
            renderer.decorateObstacleIfNeeded(obstacle)
            worldState.obstacles.append(obstacle)
            obstacleLayer.addChild(obstacle)
        }
    }

    func regenerateMap() {
        mapState = MapGenerator.generate(
            arenaSize: level.arenaSize,
            obstacleCount: level.obstacleCount,
            playerSafeRadius: level.playerSafeRadius
        )
        buildMapObstacles()
    }

    func buildLevelFloorTilesIfNeeded() {
        MapRenderer(level: level).buildLevelFloorTilesIfNeeded(in: arenaLayer, playerPosition: player.position)
    }

    func updateVisibleFloorTilesIfNeeded(force: Bool = false) {
        MapRenderer(level: level).updateVisibleFloorTilesIfNeeded(in: arenaLayer, playerPosition: player.position, force: force)
    }

    func debugEnemyPreviewFrame(padding: CGFloat = 0) -> CGRect? {
        guard level.isDebug else { return nil }

        let tableWidth = CGFloat(148 + 9 * 142)
        let tableHeight = CGFloat(46 + LevelCatalog.levels.filter { !$0.isDebug }.count * 168)
        let lowerLeft = CGPoint(x: player.position.x - 50, y: player.position.y + 130)
        return CGRect(
            x: lowerLeft.x - padding,
            y: lowerLeft.y - padding,
            width: tableWidth + padding * 2,
            height: tableHeight + padding * 2
        )
    }
}

extension GameScene: SKPhysicsContactDelegate {
    func didBegin(_ contact: SKPhysicsContact) {
        contactRouter.handle(contact, in: self)
    }
}
