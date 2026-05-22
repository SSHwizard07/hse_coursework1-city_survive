import SpriteKit

final class MenuScene: SKScene {
    private enum MenuMode {
        case main
        case normalLevels
    }

    private let rootNode = SKNode()
    private let backgroundNode = SKSpriteNode()
    private let startButtonNode = SKSpriteNode()
    private let devButtonNode = SKSpriteNode()
    private let backButtonNode = SKSpriteNode()
    private let startButtonFrameNames = [
        "Buttons/Startgm/stgm1",
        "Buttons/Startgm/stgm2",
        "Buttons/Startgm/stgm3",
        "Buttons/Startgm/stgm4"
    ]
    private let backPanel = SKShapeNode(rectOf: CGSize(width: 150, height: 48), cornerRadius: 14)
    private let backLabel = SKLabelNode(fontNamed: GameTheme.Fonts.body)
    private let totalCoinNode = SKNode()
    private let totalCoinIcon = SKSpriteNode()
    private let totalCoinColonLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    private let totalCoinValueLabel = SKLabelNode(fontNamed: GameTheme.Fonts.title)
    private var levelButtonNodes: [SKSpriteNode] = []
    private var levelButtonLevels: [LevelDefinition] = []
    private var mode: MenuMode = .main
    private var currentBackgroundTextureSize = CGSize.zero

    override func didMove(to view: SKView) {
        backgroundColor = GameTheme.Colors.sceneBackground
        anchorPoint = CGPoint(x: 0.5, y: 0.5)
        view.accessibilityIdentifier = "menuSceneView"
        view.accessibilityValue = "menu"

        if childNode(withName: "menuRoot") != nil {
            return
        }

        rootNode.name = "menuRoot"
        addChild(rootNode)
        showMainMenu()

        if ProcessInfo.processInfo.arguments.contains("UITestAutoStartGame") {
            DispatchQueue.main.async { [weak self] in
                self?.startGame(level: LevelCatalog.defaultLevel)
            }
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        resizeMenuBackground()
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let location = touch.location(in: self)

        switch mode {
        case .main:
            let selectedButton = selectedMenuButton(from: [startButtonNode, devButtonNode], contains: location)
            if selectedButton === startButtonNode {
                showLevelFolder(includeDebug: false, showsCoinCounter: true)
                return
            }
            if selectedButton === devButtonNode {
                startGame(level: LevelCatalog.level(withID: "debug_lab"))
                return
            }
        case .normalLevels:
            let selectedButton = selectedMenuButton(from: levelButtonNodes + [backButtonNode], contains: location)
            if selectedButton === backButtonNode {
                showMainMenu()
                return
            }
            if let index = levelButtonNodes.firstIndex(where: { $0 === selectedButton }) {
                startGame(level: levelButtonLevels[index])
                return
            }
        }
    }

    private func buildMenuBackground(named textureName: String) {
        let texture = SKTexture(imageNamed: textureName)
        texture.filteringMode = .nearest
        backgroundNode.removeAllActions()
        backgroundNode.texture = texture
        backgroundNode.name = "menuBackground"
        backgroundNode.position = .zero
        backgroundNode.zPosition = -10
        currentBackgroundTextureSize = texture.size()
        resizeMenuBackground()
        rootNode.addChild(backgroundNode)
    }

    private func resizeMenuBackground() {
        guard currentBackgroundTextureSize.width > 0, currentBackgroundTextureSize.height > 0 else { return }
        backgroundNode.size = aspectFillSize(for: currentBackgroundTextureSize, targetSize: size)
    }

    private func selectedMenuButton(from buttons: [SKSpriteNode], contains location: CGPoint) -> SKSpriteNode? {
        buttons
            .filter { button in
                !button.isHidden && button.frame.insetBy(dx: -10, dy: -10).contains(location)
            }
            .min { first, second in
                let firstDistance = hypot(location.x - first.position.x, location.y - first.position.y)
                let secondDistance = hypot(location.x - second.position.x, location.y - second.position.y)
                return firstDistance < secondDistance
            }
    }

    private func showMainMenu() {
        mode = .main
        rootNode.removeAllChildren()
        buildMenuBackground(named: "bckg1")

        buildStartButton()
        configureAnimatedButton(
            devButtonNode,
            frameNames: buttonFrameNames(folder: "dev", frameCount: 3),
            name: "debugLabButton",
            position: CGPoint(x: 0, y: -172),
            maxSize: CGSize(width: 405, height: 138)
        )
        rootNode.addChild(devButtonNode)
    }

    private func buildStartButton() {
        configureAnimatedButton(
            startButtonNode,
            frameNames: startButtonFrameNames,
            name: "startGameButton",
            position: CGPoint(x: 0, y: -48),
            maxSize: CGSize(width: 405, height: 138)
        )
        rootNode.addChild(startButtonNode)
    }

    private func showLevelFolder(includeDebug: Bool, showsCoinCounter: Bool) {
        mode = .normalLevels
        rootNode.removeAllChildren()
        levelButtonNodes.removeAll(keepingCapacity: true)
        levelButtonLevels.removeAll(keepingCapacity: true)
        buildMenuBackground(named: "bckg2")
        if showsCoinCounter {
            buildTotalCoinCounter()
        }

        let levels = includeDebug ? LevelCatalog.levels : LevelCatalog.levels.filter { !$0.isDebug }
        for (index, level) in levels.enumerated() {
            let button = SKSpriteNode()
            configureAnimatedButton(
                button,
                frameNames: levelButtonFrameNames(for: level),
                name: "levelButton:\(level.id)",
                position: CGPoint(x: 0, y: CGFloat(-30 - (index * 94))),
                maxSize: CGSize(width: 990, height: 204)
            )
            rootNode.addChild(button)
            levelButtonNodes.append(button)
            levelButtonLevels.append(level)
        }

        configureAnimatedButton(
            backButtonNode,
            frameNames: buttonFrameNames(folder: "bac", frameCount: 3),
            name: "backButton",
            position: CGPoint(x: 0, y: -344),
            maxSize: CGSize(width: 340, height: 116)
        )
        rootNode.addChild(backButtonNode)
    }

    private func configureAnimatedButton(
        _ button: SKSpriteNode,
        frameNames: [String],
        name: String,
        position: CGPoint,
        maxSize: CGSize
    ) {
        let frames = frameNames.map { textureName in
            let texture = SKTexture(imageNamed: textureName)
            texture.filteringMode = .nearest
            return texture
        }
        guard let firstFrame = frames.first else { return }

        button.removeAllActions()
        button.removeAllChildren()
        button.texture = firstFrame
        button.name = name
        button.position = position
        button.zPosition = 5
        button.size = aspectFitSize(for: firstFrame.size(), maxSize: maxSize)

        if frames.count > 1 {
            button.run(.repeatForever(.animate(with: frames, timePerFrame: 0.12, resize: false, restore: false)))
        }
    }

    private func levelButtonFrameNames(for level: LevelDefinition) -> [String] {
        switch level.id {
        case "dark_streets":
            return buttonFrameNames(folder: "dark", frameCount: 3)
        case "icy_alleys":
            return buttonFrameNames(folder: "icy", frameCount: 3)
        case "hellish_landscapes":
            return buttonFrameNames(folder: "hel", frameCount: 3)
        case "debug_lab":
            return buttonFrameNames(folder: "dev", frameCount: 3)
        default:
            return buttonFrameNames(folder: "dark", frameCount: 3)
        }
    }

    private func buttonFrameNames(folder: String, frameCount: Int) -> [String] {
        (1...frameCount).map { "Buttons/\(folder)/\(folder)\($0)" }
    }

    private func aspectFitSize(for sourceSize: CGSize, maxSize: CGSize) -> CGSize {
        guard sourceSize.width > 0, sourceSize.height > 0 else { return maxSize }
        let scale = min(maxSize.width / sourceSize.width, maxSize.height / sourceSize.height)
        return CGSize(width: sourceSize.width * scale, height: sourceSize.height * scale)
    }

    private func aspectFillSize(for sourceSize: CGSize, targetSize: CGSize) -> CGSize {
        guard sourceSize.width > 0, sourceSize.height > 0 else { return targetSize }
        let scale = max(targetSize.width / sourceSize.width, targetSize.height / sourceSize.height)
        return CGSize(width: sourceSize.width * scale, height: sourceSize.height * scale)
    }

    private func buildTotalCoinCounter() {
        totalCoinNode.removeAllChildren()
        totalCoinNode.position = CGPoint(x: 14, y: 64)
        totalCoinNode.zPosition = 5
        rootNode.addChild(totalCoinNode)
        HUDController.configureIconCounter(
            icon: totalCoinIcon,
            colonLabel: totalCoinColonLabel,
            valueLabel: totalCoinValueLabel,
            textureName: "stuff/coin",
            y: 0,
            parent: totalCoinNode
        )
        totalCoinValueLabel.text = "\(CoinBank.totalCoins)"
    }

    private func configurePanel(_ panel: SKShapeNode, fill: SKColor, stroke: SKColor) {
        panel.removeAllChildren()
        panel.fillColor = fill
        panel.strokeColor = stroke
        panel.lineWidth = 2.5
    }

    private func configureLabel(_ label: SKLabelNode, text: String, fontSize: CGFloat) {
        label.text = text
        label.fontSize = fontSize
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
    }

    private func startGame(level: LevelDefinition) {
        guard let view else { return }
        let scene = GameScene(size: view.bounds.size, level: level)
        scene.scaleMode = .resizeFill
        view.presentScene(scene, transition: .fade(withDuration: 0.2))
    }
}
