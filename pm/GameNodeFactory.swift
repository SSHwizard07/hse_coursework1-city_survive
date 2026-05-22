import SpriteKit

enum GameNodeFactory {
    static func makePlayerPhysicsBody() -> SKPhysicsBody {
        let body = SKPhysicsBody(circleOfRadius: GameBalance.playerRadius)
        body.isDynamic = true
        body.allowsRotation = false
        body.categoryBitMask = GameScene.PhysicsCategory.player
        body.contactTestBitMask = GameScene.PhysicsCategory.enemy | GameScene.PhysicsCategory.pickup
        body.collisionBitMask = GameScene.PhysicsCategory.obstacle | GameScene.PhysicsCategory.enemy
        return body
    }

    static func makeEnemy(archetype: EnemyArchetype, elapsedTime: TimeInterval, position: CGPoint) -> EnemyNode {
        let enemy = EnemyNode(circleOfRadius: archetype.radius)
        enemy.archetypeID = archetype.id
        enemy.baseVisualRadius = archetype.radius
        enemy.health = archetype.health(at: elapsedTime)
        enemy.speedValue = archetype.speed(at: elapsedTime)
        enemy.contactRadius = archetype.radius
        enemy.contactDamage = archetype.contactDamage(at: elapsedTime)
        enemy.experienceValue = archetype.experienceValue
        enemy.position = position
        enemy.lineWidth = 2
        enemy.zPosition = 5
        enemy.refreshHitboxFromVisualSize()
        switch archetype.id {
        case "sprinter":
            enemy.behaviorTimer = 0.65
        case "spitter":
            enemy.behaviorTimer = 0.8
        case "warden":
            enemy.behaviorTimer = 2.0
        default:
            break
        }
        return enemy
    }

    static func makeProjectile(
        weapon: WeaponDefinition,
        damage: Int,
        position: CGPoint,
        velocity: CGVector,
        radius: CGFloat? = nil
    ) -> ProjectileNode {
        let projectileRadius = radius ?? weapon.projectileRadius
        let projectile = ProjectileNode(circleOfRadius: projectileRadius)
        projectile.damage = damage
        projectile.position = position
        switch weapon.id {
        case GameBalance.shotgunWeaponID:
            projectile.fillColor = GameTheme.Colors.arcProjectile
        case GameBalance.knifeFanWeaponID:
            projectile.fillColor = GameTheme.Colors.knifeProjectile
        case GameBalance.rpgWeaponID:
            projectile.fillColor = GameTheme.Colors.axeProjectile
        default:
            projectile.fillColor = GameTheme.Colors.emberProjectile
        }
        if let textureName = GameBalance.projectileTextureName(for: weapon.id) {
            applyProjectileTexture(textureName, to: projectile, radius: projectileRadius, weaponID: weapon.id, velocity: velocity)
        }
        projectile.strokeColor = .clear
        projectile.zPosition = 12
        projectile.lifetimeRemaining = weapon.projectileLifetime
        projectile.velocity = velocity
        projectile.physicsBody = SKPhysicsBody(circleOfRadius: projectileRadius)
        projectile.physicsBody?.isDynamic = true
        projectile.physicsBody?.allowsRotation = false
        projectile.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.projectile
        projectile.physicsBody?.contactTestBitMask = GameScene.PhysicsCategory.enemy | GameScene.PhysicsCategory.obstacle | GameScene.PhysicsCategory.healingCache
        projectile.physicsBody?.collisionBitMask = 0
        return projectile
    }

    private static func applyProjectileTexture(
        _ textureName: String,
        to projectile: ProjectileNode,
        radius: CGFloat,
        weaponID: String,
        velocity: CGVector
    ) {
        let texture = SKTexture(imageNamed: textureName)
        texture.filteringMode = .nearest
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = "projectileSprite"
        sprite.size = CGSize(width: radius * 4, height: radius * 4)
        sprite.zPosition = 1
        if shouldRotateProjectileSprite(for: weaponID) {
            sprite.zRotation = projectileRotation(for: velocity)
        }
        projectile.fillColor = .clear
        projectile.strokeColor = .clear
        projectile.addChild(sprite)
    }

    private static func shouldRotateProjectileSprite(for weaponID: String) -> Bool {
        weaponID == GameBalance.knifeFanWeaponID || weaponID == GameBalance.rpgWeaponID
    }

    private static func projectileRotation(for velocity: CGVector) -> CGFloat {
        guard velocity.dx != 0 || velocity.dy != 0 else { return 0 }
        return atan2(velocity.dy, velocity.dx) - (.pi / 2)
    }

    static func makeEnemyProjectile(position: CGPoint, velocity: CGVector, damage: Int) -> ProjectileNode {
        let projectile = ProjectileNode(circleOfRadius: 8)
        projectile.damage = damage
        projectile.position = position
        projectile.fillColor = .clear
        projectile.strokeColor = .clear
        projectile.zPosition = 12
        projectile.lifetimeRemaining = 2.0
        projectile.velocity = velocity
        let texture = SKTexture(imageNamed: "stuff/slimeorb")
        texture.filteringMode = .nearest
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = "enemyProjectileSprite"
        sprite.size = CGSize(width: 16, height: 16)
        sprite.zPosition = 1
        projectile.addChild(sprite)
        projectile.isEnemyProjectile = true
        projectile.physicsBody = SKPhysicsBody(circleOfRadius: 8)
        projectile.physicsBody?.isDynamic = true
        projectile.physicsBody?.allowsRotation = false
        projectile.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.projectile
        projectile.physicsBody?.contactTestBitMask = GameScene.PhysicsCategory.player
        projectile.physicsBody?.collisionBitMask = 0
        return projectile
    }

    static func makeObstacle(definition: ObstacleDefinition) -> ObstacleNode {
        let obstacle = ObstacleNode(definition: definition)
        obstacle.health = definition.isDestructible ? 1 : 0
        obstacle.dropsHealing = definition.isDestructible
        let visibleSize = definition.kind == .healingCache
            ? CGSize(width: definition.frame.width * 0.8, height: definition.frame.height * 0.8)
            : definition.frame.size
        obstacle.path = obstaclePath(for: definition.kind, size: visibleSize)
        obstacle.position = definition.center
        obstacle.fillColor = GameTheme.Colors.obstacleFill(for: definition.kind)
        obstacle.strokeColor = GameTheme.Colors.obstacleStroke
        obstacle.lineWidth = 3
        obstacle.zPosition = 2
        if definition.kind == .healingCache {
            let texture = SKTexture(imageNamed: "stuff/trshcn")
            texture.filteringMode = .nearest
            let sprite = SKSpriteNode(texture: texture)
            sprite.name = "healingCacheSprite"
            sprite.size = visibleSize
            sprite.zPosition = 1
            obstacle.fillColor = .clear
            obstacle.strokeColor = .clear
            obstacle.addChild(sprite)
        }
        obstacle.physicsBody = obstaclePhysicsBody(for: definition.kind, size: visibleSize)
        obstacle.physicsBody?.isDynamic = false
        obstacle.physicsBody?.categoryBitMask = definition.isDestructible ? GameScene.PhysicsCategory.healingCache : GameScene.PhysicsCategory.obstacle
        obstacle.physicsBody?.contactTestBitMask = definition.isDestructible ? GameScene.PhysicsCategory.projectile : 0
        obstacle.physicsBody?.collisionBitMask = definition.isDestructible ? 0 : GameScene.PhysicsCategory.player
        return obstacle
    }

    private static func obstaclePath(for kind: ObstacleKind, size: CGSize) -> CGPath {
        guard kind == .bracketVertical || kind == .bracketHorizontal else {
            return CGPath(rect: CGRect(origin: CGPoint(x: -size.width / 2, y: -size.height / 2), size: size), transform: nil)
        }

        let path = CGMutablePath()
        for frame in bracketFrames(for: kind, size: size) {
            path.addRect(frame)
        }
        return path
    }

    private static func obstaclePhysicsBody(for kind: ObstacleKind, size: CGSize) -> SKPhysicsBody {
        guard kind == .bracketVertical || kind == .bracketHorizontal else {
            return SKPhysicsBody(rectangleOf: size)
        }

        let bodies = bracketFrames(for: kind, size: size).map { frame in
            SKPhysicsBody(rectangleOf: frame.size, center: CGPoint(x: frame.midX, y: frame.midY))
        }
        return SKPhysicsBody(bodies: bodies)
    }

    private static func bracketFrames(for kind: ObstacleKind, size: CGSize) -> [CGRect] {
        let isVertical = kind == .bracketVertical
        let capLength = min(isVertical ? size.height * 0.42 : size.width * 0.42, 190)
        let capThickness = min(isVertical ? size.width : size.height, 72)

        if isVertical {
            let sideX = -size.width / 2 + capThickness / 2
            return [
                CGRect(x: sideX - capThickness / 2, y: -size.height / 2, width: capThickness, height: size.height),
                CGRect(x: sideX - capThickness / 2, y: size.height / 2 - capThickness, width: capLength, height: capThickness),
                CGRect(x: sideX - capThickness / 2, y: -size.height / 2, width: capLength, height: capThickness)
            ]
        }

        let sideY = size.height / 2 - capThickness / 2
        return [
            CGRect(x: -size.width / 2, y: sideY - capThickness / 2, width: size.width, height: capThickness),
            CGRect(x: -size.width / 2, y: sideY - capLength, width: capThickness, height: capLength),
            CGRect(x: size.width / 2 - capThickness, y: sideY - capLength, width: capThickness, height: capLength)
        ]
    }

    static func makeExperiencePickup(value: Int, position: CGPoint) -> ExperiencePickupNode {
        let pickup = ExperiencePickupNode(value: value)
        pickup.path = CGPath(ellipseIn: CGRect(x: -7, y: -7, width: 14, height: 14), transform: nil)
        pickup.position = position
        pickup.fillColor = .clear
        pickup.strokeColor = .clear
        pickup.zPosition = 4
        let texture = SKTexture(imageNamed: "stuff/xpjewe")
        texture.filteringMode = .nearest
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = "experiencePickupSprite"
        sprite.size = CGSize(width: 22, height: 22)
        sprite.zPosition = 1
        pickup.addChild(sprite)
        pickup.physicsBody = SKPhysicsBody(circleOfRadius: 7)
        pickup.physicsBody?.isDynamic = false
        pickup.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.pickup
        pickup.physicsBody?.contactTestBitMask = GameScene.PhysicsCategory.player
        pickup.physicsBody?.collisionBitMask = 0
        return pickup
    }

    static func makeHealingPickup(value: Int, position: CGPoint) -> HealingPickupNode {
        let pickup = HealingPickupNode(value: value)
        pickup.path = CGPath(ellipseIn: CGRect(x: -10, y: -10, width: 20, height: 20), transform: nil)
        pickup.position = position
        pickup.fillColor = .clear
        pickup.strokeColor = .clear
        pickup.lineWidth = 0
        pickup.zPosition = 4
        let texture = SKTexture(imageNamed: "stuff/dnt")
        texture.filteringMode = .nearest
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = "healingPickupSprite"
        sprite.size = CGSize(width: 26, height: 26)
        sprite.zPosition = 1
        pickup.addChild(sprite)
        pickup.physicsBody = SKPhysicsBody(circleOfRadius: 10)
        pickup.physicsBody?.isDynamic = false
        pickup.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.pickup
        pickup.physicsBody?.contactTestBitMask = GameScene.PhysicsCategory.player
        pickup.physicsBody?.collisionBitMask = 0
        return pickup
    }

    static func makeCoinPickup(value: Int = 1, position: CGPoint) -> CoinPickupNode {
        let pickup = CoinPickupNode(value: value)
        pickup.path = CGPath(ellipseIn: CGRect(x: -10, y: -10, width: 20, height: 20), transform: nil)
        pickup.position = position
        pickup.fillColor = .clear
        pickup.strokeColor = .clear
        pickup.zPosition = 4
        let texture = SKTexture(imageNamed: "stuff/coin")
        texture.filteringMode = .nearest
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = "coinPickupSprite"
        sprite.size = CGSize(width: 24, height: 24)
        sprite.zPosition = 1
        pickup.addChild(sprite)
        pickup.physicsBody = SKPhysicsBody(circleOfRadius: 10)
        pickup.physicsBody?.isDynamic = false
        pickup.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.pickup
        pickup.physicsBody?.contactTestBitMask = GameScene.PhysicsCategory.player
        pickup.physicsBody?.collisionBitMask = 0
        return pickup
    }

    static func makeUpgradeChest(position: CGPoint) -> ChestNode {
        let texture = SKTexture(imageNamed: "stuff/chest")
        texture.filteringMode = .nearest
        let chest = ChestNode(texture: texture)
        chest.name = "upgradeChest"
        chest.position = position
        chest.zPosition = 6
        chest.setScale(1.7)
        chest.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 44, height: 34))
        chest.physicsBody?.isDynamic = false
        chest.physicsBody?.categoryBitMask = GameScene.PhysicsCategory.pickup
        chest.physicsBody?.contactTestBitMask = GameScene.PhysicsCategory.player
        chest.physicsBody?.collisionBitMask = 0

        let arrow = SKSpriteNode(texture: SKTexture(imageNamed: "chestarrow/default/rotations/south"))
        arrow.name = "upgradeChestArrow"
        arrow.zPosition = 1
        arrow.position = CGPoint(x: 0, y: 78)
        arrow.setScale(1.6)
        let frames = ["south", "south-east", "east", "north-east", "north", "north-west", "west", "south-west"].map { name in
            let frame = SKTexture(imageNamed: "chestarrow/default/rotations/\(name)")
            frame.filteringMode = .nearest
            return frame
        }
        arrow.run(.group([
            .repeatForever(.animate(with: frames, timePerFrame: 0.18, resize: false, restore: false)),
            .repeatForever(.sequence([
                .moveBy(x: 0, y: 16, duration: 0.9),
                .moveBy(x: 0, y: -16, duration: 0.9)
            ]))
        ]))
        chest.addChild(arrow)
        return chest
    }
}
