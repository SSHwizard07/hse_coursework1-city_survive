import SpriteKit

enum PlayerAssets {
    static let runAnimationNamespace = "Running-c62102f1"
    static let runFrameCount = 4

    static func idleTextureName(for direction: PlayerDirection) -> String {
        direction.rawValue
    }

    static func runTextureName(for direction: PlayerDirection, frame: Int) -> String {
        "\(runAnimationNamespace)/\(direction.rawValue)/frame_\(String(format: "%03d", frame))"
    }
}

enum EnemyAssets {
    private static var directionalTexturesByFolder: [String: [PlayerDirection: SKTexture]] = [:]

    static func directionalTexture(for archetypeID: String, direction: PlayerDirection, levelID: String) -> SKTexture? {
        guard let folder = directionalFolderName(for: archetypeID, levelID: levelID) else { return nil }
        return directionalTexture(for: direction, folder: folder)
    }

    static func wardenTexture(for direction: PlayerDirection, levelID: String, phase: Int) -> SKTexture? {
        directionalTexture(for: direction, folder: wardenFolderName(for: levelID, phase: phase))
    }

    static func previewTexture(folder: String, direction: PlayerDirection = .south) -> SKTexture {
        directionalTexture(for: direction, folder: folder)
    }

    static func previewFolderName(archetypeID: String, levelID: String, phase: Int = 1) -> String? {
        archetypeID == "warden" ? wardenFolderName(for: levelID, phase: phase) : directionalFolderName(for: archetypeID, levelID: levelID)
    }

    private static func directionalTexture(for direction: PlayerDirection, folder: String) -> SKTexture {
        if let cachedTextures = directionalTexturesByFolder[folder] {
            return cachedTextures[direction] ?? SKTexture()
        }

        let textures = Dictionary(uniqueKeysWithValues: PlayerDirection.allCases.map { direction in
            let texture = SKTexture(imageNamed: directionalTextureName(for: direction, folder: folder))
            texture.filteringMode = .nearest
            texture.preload { }
            return (direction, texture)
        })
        directionalTexturesByFolder[folder] = textures
        return textures[direction] ?? SKTexture()
    }

    private static func directionalFolderName(for archetypeID: String, levelID: String) -> String? {
        let prefix: String
        switch archetypeID {
        case "drifter":
            prefix = "Medusa"
        case "sprinter":
            prefix = "Sprinter"
        case "brute":
            prefix = "Brute"
        case "crawler":
            prefix = "Crawler"
        case "spitter":
            prefix = "Spitter"
        case "shade":
            prefix = "Shade"
        case "splitter":
            prefix = "Splitter"
        case "warden":
            prefix = "Warden"
        default:
            return nil
        }

        if prefix == "Warden" {
            return wardenFolderName(for: levelID, phase: 1)
        }

        switch levelID {
        case "dark_streets":
            return "\(prefix)1"
        case "icy_alleys":
            return "\(prefix)2"
        case "hellish_landscapes":
            return "\(prefix)3"
        default:
            return "\(prefix)2"
        }
    }

    static func levelSkinNumber(for levelID: String) -> Int {
        switch levelID {
        case "dark_streets":
            return 1
        case "icy_alleys":
            return 2
        case "hellish_landscapes":
            return 3
        default:
            return 2
        }
    }

    private static func wardenFolderName(for levelID: String, phase: Int) -> String {
        "Warden\(levelSkinNumber(for: levelID))\(max(1, min(phase, 2)))"
    }

    private static func directionalTextureName(for direction: PlayerDirection, folder: String) -> String {
        switch direction {
        case .north:
            return "\(folder)/north-east"
        case .east:
            return "\(folder)/south-east"
        case .south:
            return "\(folder)/south-west"
        case .west:
            return "\(folder)/north-west"
        }
    }
}

enum PlayerDirection: String, CaseIterable {
    case north
    case east
    case south
    case west
}

final class PlayerNode: SKShapeNode {
    private enum AnimationState: Equatable {
        case idle(PlayerDirection)
        case running(PlayerDirection)
    }

    var progression = PlayerProgression()
    var health = GameBalance.basePlayerHealth
    let shadowNode = SKShapeNode(ellipseOf: CGSize(width: 34, height: 9))
    let outlineNodes = (0..<8).map { _ in SKSpriteNode() }
    let spriteNode = SKSpriteNode()
    let healthBarBackgroundNode = SKSpriteNode(color: SKColor.black.withAlphaComponent(0.65), size: CGSize(width: 44, height: 8))
    let healthBarFillNode = SKSpriteNode(color: .red, size: CGSize(width: 38, height: 5))
    let experienceBarBackgroundNode = SKSpriteNode(color: SKColor.black.withAlphaComponent(0.65), size: CGSize(width: 44, height: 8))
    let experienceBarFillNode = SKSpriteNode(color: SKColor(red: 0.18, green: 0.58, blue: 1, alpha: 1), size: CGSize(width: 38, height: 5))
    var facingDirection: PlayerDirection = .south
    private var animationState: AnimationState?
    private lazy var idleTextures = Self.makeIdleTextures()
    private lazy var runTextures = Self.makeRunTextures()

    func showIdle(for direction: PlayerDirection) {
        ensureConfigured()
        let state = AnimationState.idle(direction)
        guard animationState != state else { return }

        facingDirection = direction
        animationState = state
        spriteNode.removeAction(forKey: "playerAnimation")
        removeOutlineAnimation()
        spriteNode.texture = idleTextures[direction]
        spriteNode.size = spriteNode.texture?.size() ?? .zero
        syncOutlineToPlayerSprite()
    }

    func showRun(for direction: PlayerDirection) {
        ensureConfigured()
        let state = AnimationState.running(direction)
        guard animationState != state else { return }

        facingDirection = direction
        animationState = state

        let frames = runTextures[direction, default: []]
        guard let firstFrame = frames.first else { return }
        spriteNode.removeAction(forKey: "playerAnimation")
        removeOutlineAnimation()
        spriteNode.texture = firstFrame
        spriteNode.size = spriteNode.texture?.size() ?? .zero
        syncOutlineToPlayerSprite()

        let run = SKAction.repeatForever(
            SKAction.animate(with: frames, timePerFrame: 0.12, resize: false, restore: false)
        )
        spriteNode.run(run, withKey: "playerAnimation")
        runOutlineAnimation(with: frames)
    }

    func emitOutlineTrail(at position: CGPoint, in parent: SKNode) {
        guard let texture = spriteNode.texture else { return }

        let trail = SKSpriteNode(texture: texture)
        trail.position = position
        trail.size = spriteNode.size
        trail.zPosition = zPosition - 1
        trail.color = .black
        trail.colorBlendFactor = 1
        trail.alpha = 0.12
        trail.setScale(spriteNode.xScale * 1.08)
        parent.addChild(trail)
        trail.run(.sequence([
            .group([
                .fadeOut(withDuration: 0.26),
                .scale(to: spriteNode.xScale * 1.18, duration: 0.26)
            ]),
            .removeFromParent()
        ]))
    }

    func resetAnimation() {
        animationState = nil
        showIdle(for: .south)
    }

    func updateHealthBar(maxHealth: Int) {
        let ratio = maxHealth > 0 ? CGFloat(health) / CGFloat(maxHealth) : 0
        healthBarFillNode.xScale = max(0, min(1, ratio))
    }

    func updateExperienceBar(requiredExperience: Int) {
        let ratio = requiredExperience > 0 ? CGFloat(progression.experience) / CGFloat(requiredExperience) : 0
        experienceBarFillNode.xScale = max(0, min(1, ratio))
    }

    private func ensureConfigured() {
        guard spriteNode.parent == nil else { return }
        shadowNode.fillColor = SKColor.black.withAlphaComponent(0.22)
        shadowNode.strokeColor = .clear
        shadowNode.position = CGPoint(x: 0, y: -24)
        shadowNode.zPosition = 0
        addChild(shadowNode)

        configureOutlineNodes()

        spriteNode.zPosition = 1
        spriteNode.setScale(1.4)
        addChild(spriteNode)

        healthBarBackgroundNode.name = "playerHealthBarBackground"
        healthBarBackgroundNode.position = CGPoint(x: 0, y: -42)
        healthBarBackgroundNode.zPosition = 3
        addChild(healthBarBackgroundNode)

        healthBarFillNode.name = "playerHealthBarFill"
        healthBarFillNode.anchorPoint = CGPoint(x: 0, y: 0.5)
        healthBarFillNode.position = CGPoint(x: -19, y: 0)
        healthBarFillNode.zPosition = 4
        healthBarBackgroundNode.addChild(healthBarFillNode)
        updateHealthBar(maxHealth: progression.maxHealth)

        experienceBarBackgroundNode.name = "playerExperienceBarBackground"
        experienceBarBackgroundNode.position = CGPoint(x: 0, y: -51)
        experienceBarBackgroundNode.zPosition = 3
        addChild(experienceBarBackgroundNode)

        experienceBarFillNode.name = "playerExperienceBarFill"
        experienceBarFillNode.anchorPoint = CGPoint(x: 0, y: 0.5)
        experienceBarFillNode.position = CGPoint(x: -19, y: 0)
        experienceBarFillNode.zPosition = 4
        experienceBarBackgroundNode.addChild(experienceBarFillNode)
        updateExperienceBar(requiredExperience: GameBalance.experienceRequired(for: progression.level))

        showIdle(for: .south)
    }

    private func configureOutlineNodes() {
        let offsets = [
            CGPoint(x: -2.5, y: 0),
            CGPoint(x: 2.5, y: 0),
            CGPoint(x: 0, y: -2.5),
            CGPoint(x: 0, y: 2.5),
            CGPoint(x: -1.8, y: -1.8),
            CGPoint(x: -1.8, y: 1.8),
            CGPoint(x: 1.8, y: -1.8),
            CGPoint(x: 1.8, y: 1.8)
        ]

        for (index, node) in outlineNodes.enumerated() {
            node.name = index == 0 ? "playerOutline" : "playerOutline\(index)"
            node.position = offsets[index]
            node.zPosition = 0.8
            node.color = SKColor(red: 9 / 255, green: 249 / 255, blue: 252 / 255, alpha: 1)
            node.colorBlendFactor = 1
            node.setScale(1.4)
            addChild(node)
        }
    }

    private func syncOutlineToPlayerSprite() {
        for node in outlineNodes {
            node.texture = spriteNode.texture
            node.size = spriteNode.size
        }
    }

    private func removeOutlineAnimation() {
        for node in outlineNodes {
            node.removeAction(forKey: "playerOutlineAnimation")
        }
    }

    private func runOutlineAnimation(with frames: [SKTexture]) {
        for node in outlineNodes {
            let action = SKAction.repeatForever(
                SKAction.animate(with: frames, timePerFrame: 0.12, resize: false, restore: false)
            )
            node.run(action, withKey: "playerOutlineAnimation")
        }
    }

    private static func makeIdleTextures() -> [PlayerDirection: SKTexture] {
        Dictionary(uniqueKeysWithValues: PlayerDirection.allCases.map { direction in
            (direction, configuredTexture(named: PlayerAssets.idleTextureName(for: direction)))
        })
    }

    private static func makeRunTextures() -> [PlayerDirection: [SKTexture]] {
        Dictionary(uniqueKeysWithValues: PlayerDirection.allCases.map { direction in
            let frames = (0..<PlayerAssets.runFrameCount).map { frame in
                configuredTexture(named: PlayerAssets.runTextureName(for: direction, frame: frame))
            }
            return (direction, frames)
        })
    }

    private static func configuredTexture(named name: String) -> SKTexture {
        let texture = SKTexture(imageNamed: name)
        texture.filteringMode = .nearest
        texture.preload { }
        return texture
    }
}

final class EnemyNode: SKShapeNode {
    private enum SizeTuning {
        static let visualScaleMultiplier: CGFloat = 0.58
        static let hitboxToVisualWidthMultiplier: CGFloat = 0.21
        static let minimumHitboxRadius: CGFloat = 9
    }

    var archetypeID = ""
    var baseVisualRadius: CGFloat = 0
    var health = 1
    var speedValue: CGFloat = 0
    var contactRadius: CGFloat = 0
    var contactDamage = 1
    var experienceValue = 1
    var behaviorTimer: TimeInterval = 0
    var isCharging = false
    var chargeVector = CGVector.zero
    var isShadeSwarmMember = false
    var shadeSwarmVelocity = CGVector.zero
    var shadeSwarmLifetimeRemaining: TimeInterval = 0
    let shadowNode = SKShapeNode()
    let spriteNode = SKSpriteNode()
    var facingDirection: PlayerDirection = .south
    private var usesDirectionalSprite = false
    private var directionalSpriteLevelID = LevelCatalog.defaultLevel.id
    private var directionalSpriteArchetypeID = ""
    private let hitboxDebugNode = SKShapeNode()

    func configureDirectionalSpriteIfAvailable(levelID: String) {
        guard !usesDirectionalSprite,
              let texture = EnemyAssets.directionalTexture(for: archetypeID, direction: .south, levelID: levelID) else { return }
        configureDirectionalSprite(texture: texture, levelID: levelID, archetypeID: archetypeID)
    }

    func configureWardenSpriteIfAvailable(levelID: String, phase: Int) {
        guard !usesDirectionalSprite,
              let texture = EnemyAssets.wardenTexture(for: .south, levelID: levelID, phase: phase) else { return }
        configureDirectionalSprite(texture: texture, levelID: levelID, archetypeID: "warden:\(phase)")
    }

    private func configureDirectionalSprite(texture: SKTexture, levelID: String, archetypeID: String) {
        usesDirectionalSprite = true
        directionalSpriteLevelID = levelID
        directionalSpriteArchetypeID = archetypeID
        fillColor = .clear
        strokeColor = .clear
        lineWidth = 0
        configureShadow()
        spriteNode.texture = texture
        spriteNode.size = renderedVisualSize
        spriteNode.zPosition = 1
        spriteNode.setScale(1)
        addChild(spriteNode)
        refreshHitboxFromVisualSize()
        startRockingAnimation()
    }

    func face(_ direction: PlayerDirection) {
        guard usesDirectionalSprite, facingDirection != direction else { return }
        let texture: SKTexture?
        if directionalSpriteArchetypeID.hasPrefix("warden:") {
            let phaseText = directionalSpriteArchetypeID.split(separator: ":").last ?? "1"
            texture = EnemyAssets.wardenTexture(for: direction, levelID: directionalSpriteLevelID, phase: Int(phaseText) ?? 1)
        } else {
            texture = EnemyAssets.directionalTexture(for: directionalSpriteArchetypeID, direction: direction, levelID: directionalSpriteLevelID)
        }
        guard let texture else { return }
        facingDirection = direction
        spriteNode.texture = texture
        spriteNode.size = renderedVisualSize
        refreshHitboxFromVisualSize()
    }

    var renderedVisualSize: CGSize {
        let minimumSize: CGFloat
        let scale: CGFloat
        switch archetypeID {
        case "splitter":
            minimumSize = 112
            scale = 10.0
        case "crawler":
            minimumSize = 72
            scale = 7.2
        case "sprinter":
            minimumSize = 82
            scale = 8.2
        default:
            minimumSize = 55
            scale = 6.5
        }
        let size = max(minimumSize, baseVisualRadius * scale) * SizeTuning.visualScaleMultiplier
        return CGSize(width: size, height: size)
    }

    var visualHitboxRadius: CGFloat {
        let multiplier = archetypeID == "warden" ? 0.3 : SizeTuning.hitboxToVisualWidthMultiplier
        return max(SizeTuning.minimumHitboxRadius, max(renderedVisualSize.width, renderedVisualSize.height) * multiplier)
    }

    func refreshHitboxFromVisualSize() {
        contactRadius = visualHitboxRadius
        let body = SKPhysicsBody(circleOfRadius: contactRadius)
        body.isDynamic = true
        body.allowsRotation = false
        body.restitution = 0
        body.friction = 0
        body.linearDamping = 6
        body.categoryBitMask = GameScene.PhysicsCategory.enemy
        body.contactTestBitMask = GameScene.PhysicsCategory.player | GameScene.PhysicsCategory.projectile
        body.collisionBitMask = GameScene.PhysicsCategory.player | GameScene.PhysicsCategory.enemy
        physicsBody = body
        updateHitboxDebugOverlay()
    }

    func setHitboxDebugVisible(_ isVisible: Bool) {
        if isVisible {
            if hitboxDebugNode.parent == nil {
                hitboxDebugNode.name = "enemyHitboxDebug"
                hitboxDebugNode.fillColor = SKColor.clear
                hitboxDebugNode.strokeColor = SKColor.yellow.withAlphaComponent(0.85)
                hitboxDebugNode.lineWidth = 2
                hitboxDebugNode.zPosition = 20
                addChild(hitboxDebugNode)
            }
            updateHitboxDebugOverlay()
        } else {
            hitboxDebugNode.removeFromParent()
        }
    }

    private func updateHitboxDebugOverlay() {
        guard hitboxDebugNode.parent != nil else { return }
        hitboxDebugNode.path = CGPath(
            ellipseIn: CGRect(x: -contactRadius, y: -contactRadius, width: contactRadius * 2, height: contactRadius * 2),
            transform: nil
        )
    }

    private func configureShadow() {
        shadowNode.path = CGPath(ellipseIn: CGRect(x: -renderedVisualSize.width * 0.22, y: -renderedVisualSize.height * 0.43, width: renderedVisualSize.width * 0.44, height: renderedVisualSize.height * 0.12), transform: nil)
        shadowNode.fillColor = SKColor.black.withAlphaComponent(0.2)
        shadowNode.strokeColor = .clear
        shadowNode.zPosition = 0
        addChild(shadowNode)
    }

    private func startRockingAnimation() {
        guard spriteNode.action(forKey: "enemyRock") == nil else { return }
        let delay = Double(abs(hashValue % 7)) * 0.04
        let rock = SKAction.repeatForever(.sequence([
            .moveBy(x: 5, y: 0, duration: 0.38),
            .moveBy(x: -10, y: 0, duration: 0.76),
            .moveBy(x: 5, y: 0, duration: 0.38)
        ]))
        spriteNode.run(.sequence([.wait(forDuration: delay), rock]), withKey: "enemyRock")
    }
}

final class ProjectileNode: SKShapeNode {
    var velocity = CGVector.zero
    var damage = 1
    var lifetimeRemaining = GameBalance.weapon(for: GameBalance.batWeaponID).projectileLifetime
    var isEnemyProjectile = false
}

final class ObstacleNode: SKShapeNode {
    let definition: ObstacleDefinition
    var health = 0
    var dropsHealing = false

    init(definition: ObstacleDefinition) {
        self.definition = definition
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class ExperiencePickupNode: SKShapeNode {
    let value: Int

    init(value: Int) {
        self.value = value
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class HealingPickupNode: SKShapeNode {
    let value: Int

    init(value: Int) {
        self.value = value
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class CoinPickupNode: SKShapeNode {
    let value: Int

    init(value: Int) {
        self.value = value
        super.init()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

final class ChestNode: SKSpriteNode { }
