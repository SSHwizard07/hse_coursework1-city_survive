import SpriteKit

struct CombatSystem {
    func update(scene: GameScene, deltaTime: TimeInterval) {
        updateProjectiles(in: scene, deltaTime: deltaTime)
        WeaponSystem().update(scene: scene)
    }

    func updateProjectiles(in scene: GameScene, deltaTime: TimeInterval) {
        var projectilesToRemove: [ProjectileNode] = []

        for projectile in scene.worldState.projectiles where projectile.parent != nil {
            projectile.position.x += projectile.velocity.dx * deltaTime
            projectile.position.y += projectile.velocity.dy * deltaTime
            projectile.lifetimeRemaining -= deltaTime

            if projectile.lifetimeRemaining <= 0 {
                projectilesToRemove.append(projectile)
            }
        }

        for projectile in projectilesToRemove {
            removeProjectile(projectile, in: scene)
        }
    }

    func damageEnemy(_ enemy: EnemyNode, amount: Int, in scene: GameScene) {
        guard enemy.parent != nil else { return }
        enemy.health -= amount
        if enemy.health <= 0 {
            enemyDidDie(enemy, in: scene)
        }
    }

    func enemyDidDie(_ enemy: EnemyNode, in scene: GameScene) {
        guard enemy.parent != nil else { return }
        let deathPosition = enemy.position
        let shouldSplit = enemy.archetypeID == "splitter"
        scene.runState.killCount += 1
        let pickup = GameNodeFactory.makeExperiencePickup(value: enemy.experienceValue, position: deathPosition)
        scene.worldState.pickups.append(pickup)
        scene.pickupLayer.addChild(pickup)
        if scene.runState.killCount.isMultiple(of: 40) {
            let coin = GameNodeFactory.makeCoinPickup(position: deathPosition)
            scene.worldState.coinPickups.append(coin)
            scene.pickupLayer.addChild(coin)
        }
        scene.updateHUD()
        removeEnemy(enemy, in: scene)
        if shouldSplit {
            spawnSplitters(at: deathPosition, in: scene)
        }
    }

    func spawnSplitters(at position: CGPoint, in scene: GameScene) {
        let archetype = GameBalance.archetype(for: "shade")
        let offsets = [CGPoint(x: -28, y: 0), CGPoint(x: 28, y: 0)]
        for offset in offsets {
            let spawnPoint = scene.mapState.clampToArena(
                CGPoint(x: position.x + offset.x, y: position.y + offset.y),
                radius: archetype.radius
            )
            SpawnSystem().spawnEnemy(of: archetype, at: spawnPoint, in: scene)
        }
    }

    func playerDidTakeDamage(_ amount: Int, in scene: GameScene) {
        guard scene.runState.damageCooldown == 0 else { return }
        scene.runState.damageCooldown = 0.35
        let reducedDamage = max(1, Int((Double(amount) * scene.player.progression.armorDamageMultiplier).rounded()))
        scene.player.health = max(0, scene.player.health - reducedDamage)
        scene.player.updateHealthBar(maxHealth: scene.player.progression.maxHealth)
        scene.emitPlayerDamageParticles()
        let flash = SKAction.sequence([
            SKAction.fadeAlpha(to: 0.35, duration: 0.08),
            SKAction.fadeAlpha(to: 1, duration: 0.08)
        ])
        scene.player.run(flash)

        if scene.player.health == 0 {
            scene.runState.isGameOver = true
            scene.configureGameOverSummary(survivedTime: scene.formattedTime(scene.runState.elapsedTime))
            scene.showGameOverOverlay()
        }
    }

    func healPlayer(_ amount: Int, in scene: GameScene) {
        scene.player.health = min(scene.player.progression.maxHealth, scene.player.health + amount)
        scene.player.updateHealthBar(maxHealth: scene.player.progression.maxHealth)
        scene.updateHUD()
    }

    func damageObstacle(_ obstacle: ObstacleNode, amount: Int, in scene: GameScene) {
        guard obstacle.parent != nil, obstacle.dropsHealing else { return }
        obstacle.health -= amount
        if obstacle.health <= 0 {
            obstacleDidBreak(obstacle, in: scene)
        }
    }

    func obstacleDidBreak(_ obstacle: ObstacleNode, in scene: GameScene) {
        let pickup = GameNodeFactory.makeHealingPickup(value: GameBalance.healingPickupValue, position: obstacle.position)
        scene.worldState.healingPickups.append(pickup)
        scene.pickupLayer.addChild(pickup)
        removeObstacle(obstacle, in: scene)
    }

    func removeEnemy(_ enemy: EnemyNode, in scene: GameScene) {
        scene.worldState.enemies.removeAll { $0 === enemy }
        enemy.removeFromParent()
    }

    func removeProjectile(_ projectile: ProjectileNode, in scene: GameScene) {
        scene.worldState.projectiles.removeAll { $0 === projectile }
        projectile.removeFromParent()
    }

    func removePickup(_ pickup: ExperiencePickupNode, in scene: GameScene) {
        scene.worldState.pickups.removeAll { $0 === pickup }
        pickup.removeFromParent()
    }

    func removeHealingPickup(_ pickup: HealingPickupNode, in scene: GameScene) {
        scene.worldState.healingPickups.removeAll { $0 === pickup }
        pickup.removeFromParent()
    }

    func collectCoinPickup(_ pickup: CoinPickupNode, in scene: GameScene) {
        scene.runState.coinCount += pickup.value
        CoinBank.add(pickup.value)
        scene.worldState.coinPickups.removeAll { $0 === pickup }
        pickup.removeFromParent()
        scene.updateHUD()
    }

    func removeObstacle(_ obstacle: ObstacleNode, in scene: GameScene) {
        scene.worldState.obstacles.removeAll { $0 === obstacle }
        obstacle.removeFromParent()
    }
}

extension GameScene {
    func emitPlayerDamageParticles() {
        let burst = SKNode()
        burst.name = "playerDamageParticles"
        burst.position = player.position
        burst.zPosition = 18
        worldNode.addChild(burst)

        for index in 0..<18 {
            let particle = SKShapeNode(circleOfRadius: index % 3 == 0 ? 4 : 3)
            particle.fillColor = .red
            particle.strokeColor = .clear
            particle.alpha = 0.95
            particle.zPosition = 1
            burst.addChild(particle)

            let angle = CGFloat(index) / 18 * .pi * 2
            let distance = CGFloat(34 + (index % 4) * 8)
            particle.run(.sequence([
                .group([
                    .moveBy(x: cos(angle) * distance, y: sin(angle) * distance, duration: 0.32),
                    .fadeOut(withDuration: 0.32),
                    .scale(to: 0.35, duration: 0.32)
                ]),
                .removeFromParent()
            ]))
        }

        burst.run(.sequence([
            .wait(forDuration: 0.36),
            .removeFromParent()
        ]))
    }

    func damageEnemy(_ enemy: EnemyNode, amount: Int) {
        CombatSystem().damageEnemy(enemy, amount: amount, in: self)
    }

    func playerDidTakeDamage(_ amount: Int) {
        CombatSystem().playerDidTakeDamage(amount, in: self)
    }

    func healPlayer(_ amount: Int) {
        CombatSystem().healPlayer(amount, in: self)
    }

    func damageObstacle(_ obstacle: ObstacleNode, amount: Int) {
        CombatSystem().damageObstacle(obstacle, amount: amount, in: self)
    }
}
