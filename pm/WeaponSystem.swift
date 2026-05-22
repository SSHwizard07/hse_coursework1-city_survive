import SpriteKit

struct WeaponSystem {
    private let targeting = WeaponTargeting()
    private let effects = WeaponEffects()

    func update(scene: GameScene) {
        fireProjectileIfNeeded(in: scene)
    }

    func fireProjectileIfNeeded(in scene: GameScene) {
        let target = targeting.nearestEnemy(in: scene)

        for weaponID in scene.player.progression.unlockedWeaponIDs {
            let weapon = GameBalance.weapon(for: weaponID)
            let interval = scene.player.progression.cooldown(for: weapon) / Double(scene.runState.debugAttackSpeedMultiplier)
            guard scene.runState.weaponAccumulators[weaponID, default: 0] >= interval else { continue }
            scene.runState.weaponAccumulators[weaponID, default: 0] -= interval
            fire(weapon: weapon, at: target, in: scene)
        }
    }

    func fireProjectiles(for weapon: WeaponDefinition, at target: EnemyNode?, in scene: GameScene) {
        fire(weapon: weapon, at: target, in: scene)
    }

    private func fire(weapon: WeaponDefinition, at target: EnemyNode?, in scene: GameScene) {
        switch weapon.pattern {
        case .single, .shotgun, .knifeFan:
            fireDirectionalProjectiles(for: weapon, at: target, in: scene)
        case .taser:
            triggerAreaPulse(for: weapon, in: scene)
        case .bat:
            triggerBat(for: weapon, in: scene)
        case .molotov:
            triggerFireTrail(for: weapon, in: scene)
        case .nunchucks:
            triggerOrbitingBlade(for: weapon, in: scene)
        }
    }

    private func fireDirectionalProjectiles(for weapon: WeaponDefinition, at target: EnemyNode?, in scene: GameScene) {
        guard let baseDirection = targeting.baseDirection(from: scene.player, to: target) else { return }
        let baseVelocity = CGVector(dx: baseDirection.dx * weapon.projectileSpeed, dy: baseDirection.dy * weapon.projectileSpeed)
        let projectileBonus = scene.player.progression.projectileBonus(for: weapon.id)
        let projectileCount: Int
        let spread: CGFloat

        switch weapon.pattern {
        case .single:
            projectileCount = 1 + projectileBonus
            spread = 0.42
        case .shotgun:
            projectileCount = 3 + projectileBonus
            spread = 0.72
        case .knifeFan:
            projectileCount = 5 + projectileBonus
            spread = 1.0
        default:
            return
        }

        for angle in targeting.spreadAngles(count: projectileCount, spread: spread) {
            ProjectileFactory().spawnPlayerProjectile(for: weapon, velocity: targeting.rotated(baseVelocity, by: angle), in: scene)
        }
    }

    private func triggerBat(for weapon: WeaponDefinition, in scene: GameScene) {
        let range = batAttackRange(for: weapon, progression: scene.player.progression)
        let damage = scene.player.progression.damage(for: weapon) * scene.runState.debugDamageMultiplier
        let baseDirection = targeting.facingVector(for: scene.player.facingDirection)
        let hitCount = 1 + scene.player.progression.projectileBonus(for: weapon.id)
        let attackDirection = scene.runState.batAttackDirection
        scene.runState.batAttackDirection *= -1

        for index in 0..<hitCount {
            let direction = targeting.batDirection(for: index, baseDirection: baseDirection)
            let hitSide = targeting.batSide(for: direction, attackDirection: attackDirection)
            let dimensionScale = targeting.batDimensionScale(for: index)
            let scaledRange = range * dimensionScale
            damageEnemiesInBatCone(range: scaledRange, damage: damage, direction: direction, side: hitSide, in: scene)
            damageDestructibleObstaclesInBatCone(range: scaledRange, damage: damage, direction: direction, side: hitSide, in: scene)
            effects.showBatSlash(range: scaledRange, side: hitSide, direction: direction, duration: weapon.projectileLifetime, dimensionScale: dimensionScale, in: scene)
        }
    }

    func batAttackRange(for weapon: WeaponDefinition, progression: PlayerProgression) -> CGFloat {
        let oldMaxBatAreaMultiplier = 1 + CGFloat(GameRules.maxUpgradeLevel) * 0.035
        let batAreaLevel = progression.weaponAreaLevels[weapon.id, default: 0]
        let batAreaMultiplier = 1 + CGFloat(batAreaLevel) * 0.12
        return weapon.projectileRadius * oldMaxBatAreaMultiplier * progression.areaMultiplier * batAreaMultiplier
    }

    private func triggerAreaPulse(for weapon: WeaponDefinition, in scene: GameScene) {
        let damage = scene.player.progression.damage(for: weapon)
        let radius = weapon.projectileRadius * scene.player.progression.areaMultiplier
        let positions = targeting.radialEffectPositions(
            center: scene.player.position,
            count: 1 + scene.player.progression.projectileBonus(for: weapon.id),
            spacing: radius * 0.72
        )
        for position in positions {
            damageEnemies(near: position, radius: radius, amount: damage, in: scene)
            damageDestructibleObstacles(near: position, radius: radius, amount: damage, in: scene)
            effects.showTaserImpact(at: position, radius: radius, duration: weapon.projectileLifetime, in: scene)
        }
    }

    private func triggerFireTrail(for weapon: WeaponDefinition, in scene: GameScene) {
        let direction = targeting.facingVector(for: scene.player.facingDirection)
        let side = CGVector(dx: -direction.dy, dy: direction.dx)
        let damage = scene.player.progression.damage(for: weapon)
        let radius = weapon.projectileRadius * scene.player.progression.areaMultiplier
        let hitCount = 1 + scene.player.progression.projectileBonus(for: weapon.id)
        for index in 0..<hitCount {
            let centeredIndex = CGFloat(index) - CGFloat(hitCount - 1) / 2
            let sideOffset = centeredIndex * radius * 1.35
            let forwardOffset = CGFloat(index) * radius * 0.42
            let start = CGPoint(
                x: scene.player.position.x + side.dx * centeredIndex * 10,
                y: scene.player.position.y + side.dy * centeredIndex * 10
            )
            let landingPosition = CGPoint(
                x: scene.player.position.x + direction.dx * (radius * 1.15 + forwardOffset) + side.dx * sideOffset,
                y: scene.player.position.y + direction.dy * (radius * 1.15 + forwardOffset) + side.dy * sideOffset
            )
            let zigzagSide = centeredIndex == 0 ? side : CGVector(dx: side.dx * (centeredIndex > 0 ? 1 : -1), dy: side.dy * (centeredIndex > 0 ? 1 : -1))
            let travelTime = max(0.28, weapon.projectileLifetime * 0.85)
            effects.showMolotovThrow(from: start, to: landingPosition, side: zigzagSide, duration: travelTime, in: scene)
            scene.run(.sequence([
                .wait(forDuration: travelTime),
                .run {
                    damageEnemies(near: landingPosition, radius: radius, amount: damage, in: scene)
                    damageDestructibleObstacles(near: landingPosition, radius: radius, amount: damage, in: scene)
                    effects.showMolotovImpact(at: landingPosition, radius: radius, duration: weapon.projectileLifetime, in: scene)
                }
            ]))
        }
    }

    private func triggerOrbitingBlade(for weapon: WeaponDefinition, in scene: GameScene) {
        scene.runState.orbitAngle += 1.15
        let distance: CGFloat = 92 * scene.player.progression.areaMultiplier(for: weapon.id)
        let damage = scene.player.progression.damage(for: weapon)
        let radius = weapon.projectileRadius * scene.player.progression.areaMultiplier
        let hitCount = 1 + scene.player.progression.projectileBonus(for: weapon.id)
        for index in 0..<hitCount {
            let angle = scene.runState.orbitAngle + (CGFloat(index) * (CGFloat.pi * 2 / CGFloat(hitCount)))
            let hitPosition = CGPoint(
                x: scene.player.position.x + cos(angle) * distance,
                y: scene.player.position.y + sin(angle) * distance
            )
            damageEnemies(near: hitPosition, radius: radius, amount: damage, in: scene)
            damageDestructibleObstacles(near: hitPosition, radius: radius, amount: damage, in: scene)
            effects.showNunchucksImpact(at: hitPosition, radius: radius, duration: weapon.projectileLifetime, in: scene)
        }
    }

    private func damageEnemies(near position: CGPoint, radius: CGFloat, amount: Int, in scene: GameScene) {
        for enemy in scene.worldState.enemies where enemy.parent != nil {
            let distance = hypot(enemy.position.x - position.x, enemy.position.y - position.y)
            guard distance <= radius else { continue }
            CombatSystem().damageEnemy(enemy, amount: amount, in: scene)
        }
    }

    private func damageEnemiesInBatCone(range: CGFloat, damage: Int, direction: CGVector, side: CGVector, in scene: GameScene) {
        for enemy in scene.worldState.enemies where enemy.parent != nil {
            let offset = CGVector(dx: enemy.position.x - scene.player.position.x, dy: enemy.position.y - scene.player.position.y)
            let forwardDistance = targeting.dot(offset, direction)
            let sideDistance = abs(targeting.dot(offset, side))
            guard forwardDistance > 0,
                  forwardDistance <= range,
                  sideDistance <= targeting.batWidth(at: forwardDistance, range: range) else { continue }
            CombatSystem().damageEnemy(enemy, amount: damage, in: scene)
        }
    }

    private func damageDestructibleObstacles(near position: CGPoint, radius: CGFloat, amount: Int, in scene: GameScene) {
        for obstacle in scene.worldState.obstacles where obstacle.parent != nil && obstacle.dropsHealing {
            guard targeting.distance(from: position, to: targeting.damageFrame(for: obstacle)) <= radius else { continue }
            CombatSystem().damageObstacle(obstacle, amount: amount, in: scene)
        }
    }

    private func damageDestructibleObstaclesInBatCone(range: CGFloat, damage: Int, direction: CGVector, side: CGVector, in scene: GameScene) {
        for obstacle in scene.worldState.obstacles where obstacle.parent != nil && obstacle.dropsHealing {
            let offset = CGVector(dx: obstacle.position.x - scene.player.position.x, dy: obstacle.position.y - scene.player.position.y)
            let forwardDistance = targeting.dot(offset, direction)
            let sideDistance = abs(targeting.dot(offset, side))
            let frame = targeting.damageFrame(for: obstacle)
            let obstacleRadius = max(frame.width, frame.height) / 2
            guard forwardDistance > 0,
                  forwardDistance <= range + obstacleRadius,
                  sideDistance <= targeting.batWidth(at: min(forwardDistance, range), range: range) + obstacleRadius else { continue }
            CombatSystem().damageObstacle(obstacle, amount: damage, in: scene)
        }
    }
}

extension GameScene {
    func fireProjectileIfNeeded() {
        WeaponSystem().fireProjectileIfNeeded(in: self)
    }

    func fireProjectiles(for weapon: WeaponDefinition, at target: EnemyNode?) {
        WeaponSystem().fireProjectiles(for: weapon, at: target, in: self)
    }
}
