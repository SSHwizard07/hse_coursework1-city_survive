import CoreGraphics
import SpriteKit

struct SpawnSystem {
    func update(scene: GameScene) {
        spawnEnemiesIfNeeded(in: scene)
        spawnShadeSwarmEventIfNeeded(in: scene)
        spawnWardenEventIfNeeded(in: scene)
    }

    func spawnEnemiesIfNeeded(in scene: GameScene) {
        if scene.level.isDebug {
            guard scene.runState.debugAutoSpawnEnabled else { return }
            while scene.runState.enemySpawnAccumulator >= 0.75 {
                scene.runState.enemySpawnAccumulator -= 0.75
                spawnDebugEnemies(count: 1, in: scene)
            }
            return
        }

        let interval = GameBalance.enemySpawnInterval(at: scene.runState.elapsedTime) * scene.level.spawnIntervalMultiplier
        while scene.runState.enemySpawnAccumulator >= interval {
            scene.runState.enemySpawnAccumulator -= interval

            let directive = GameBalance.spawnDirective(
                at: scene.runState.elapsedTime,
                sequence: scene.runState.enemySpawnSequence
            )
            scene.runState.enemySpawnSequence += 1
            let archetype = GameBalance.archetype(for: directive.archetypeID)
            let spawnCount = max(1, directive.count + scene.level.spawnCountBonus)
            for _ in 0..<spawnCount {
                let spawnPoint = scene.mapState.randomEnemySpawnPoint(
                    near: scene.player.position,
                    minimumDistance: max(scene.size.width, scene.size.height) * 0.65,
                    radius: archetype.radius
                )
                spawnEnemy(of: archetype, at: spawnPoint, in: scene)
            }
        }
    }

    func spawnEnemy(of archetype: EnemyArchetype, at position: CGPoint, in scene: GameScene) {
        let enemy = GameNodeFactory.makeEnemy(
            archetype: archetype,
            elapsedTime: scene.runState.elapsedTime,
            position: position
        )
        EnemyStyleCatalog.apply(to: enemy, archetype: archetype)
        if archetype.id == "warden" {
            let phase = scene.level.isDebug ? Int.random(in: 1...2) : 1
            enemy.configureWardenSpriteIfAvailable(levelID: directionalSkinLevelID(for: scene), phase: phase)
        } else if archetype.id == "drifter" || archetype.id == "sprinter" || archetype.id == "brute" || archetype.id == "crawler" || archetype.id == "spitter" || archetype.id == "shade" || archetype.id == "splitter" {
            enemy.configureDirectionalSpriteIfAvailable(levelID: directionalSkinLevelID(for: scene))
        }
        enemy.setHitboxDebugVisible(scene.level.isDebug)
        scene.worldState.enemies.append(enemy)
        scene.lastSafeEnemyPositions[ObjectIdentifier(enemy)] = enemy.position
        scene.enemyLayer.addChild(enemy)
    }

    private func spawnWardenEventIfNeeded(in scene: GameScene) {
        guard !scene.level.isDebug,
              scene.runState.wardenEventIndex < 2 else { return }

        let eventTimes: [TimeInterval] = [GameRules.runDuration * 0.5, GameRules.runDuration * 0.88]
        guard scene.runState.elapsedTime >= eventTimes[scene.runState.wardenEventIndex] else { return }

        let phase = scene.runState.wardenEventIndex + 1
        scene.runState.wardenEventIndex += 1
        spawnWarden(phase: phase, in: scene)
    }

    private func spawnWarden(phase: Int, in scene: GameScene) {
        let archetype = GameBalance.archetype(for: "warden")
        let angle = CGFloat(phase == 1 ? 0.35 : 0.82) * CGFloat.pi * 2
        let spawnDistance = max(scene.size.width, scene.size.height) * 0.78
        let spawnPoint = scene.mapState.clampToArena(
            CGPoint(
                x: scene.player.position.x + cos(angle) * spawnDistance,
                y: scene.player.position.y + sin(angle) * spawnDistance
            ),
            radius: archetype.radius
        )
        let enemy = GameNodeFactory.makeEnemy(archetype: archetype, elapsedTime: scene.runState.elapsedTime, position: spawnPoint)
        EnemyStyleCatalog.apply(to: enemy, archetype: archetype)
        enemy.configureWardenSpriteIfAvailable(levelID: scene.level.id, phase: phase)
        enemy.setHitboxDebugVisible(scene.level.isDebug)
        scene.worldState.enemies.append(enemy)
        scene.enemyLayer.addChild(enemy)
    }

    func spawnDebugEnemies(count: Int, in scene: GameScene) {
        let archetype = GameBalance.archetype(for: scene.runState.debugSelectedEnemyID)
        for index in 0..<count {
            let angle = (CGFloat(index) / CGFloat(max(count, 1))) * CGFloat.pi * 2
            let position = scene.mapState.clampToArena(
                CGPoint(
                    x: scene.player.position.x + cos(angle) * 260,
                    y: scene.player.position.y + sin(angle) * 260
                ),
                radius: archetype.radius + 20
            )
            spawnEnemy(of: archetype, at: position, in: scene)
        }
    }

    private func spawnShadeSwarmEventIfNeeded(in scene: GameScene) {
        guard !scene.level.isDebug,
              scene.runState.elapsedTime >= scene.runState.nextShadeSwarmEventTime else { return }

        spawnShadeSwarm(in: scene, sequence: scene.runState.shadeSwarmEventSequence)
        scene.runState.shadeSwarmEventSequence += 1
        let nextOffset = [0.0, 18.0, 31.0, 9.0][scene.runState.shadeSwarmEventSequence % 4]
        scene.runState.nextShadeSwarmEventTime = scene.runState.elapsedTime + 78 + nextOffset
    }

    private func spawnShadeSwarm(in scene: GameScene, sequence: Int) {
        let archetype = GameBalance.archetype(for: "shade")
        let cameraCenter = scene.cameraNode.position
        let halfWidth = scene.size.width / 2
        let halfHeight = scene.size.height / 2
        let side = sequence % 4
        let startCenter: CGPoint
        switch side {
        case 0:
            startCenter = CGPoint(x: cameraCenter.x - halfWidth - 160, y: cameraCenter.y + CGFloat((sequence % 5) - 2) * 54)
        case 1:
            startCenter = CGPoint(x: cameraCenter.x + halfWidth + 160, y: cameraCenter.y + CGFloat((sequence % 5) - 2) * 54)
        case 2:
            startCenter = CGPoint(x: cameraCenter.x + CGFloat((sequence % 5) - 2) * 68, y: cameraCenter.y + halfHeight + 160)
        default:
            startCenter = CGPoint(x: cameraCenter.x + CGFloat((sequence % 5) - 2) * 68, y: cameraCenter.y - halfHeight - 160)
        }

        let target = scene.player.position
        let targetVector = CGVector(dx: target.x - startCenter.x, dy: target.y - startCenter.y)
        let targetDistance = max(1, hypot(targetVector.dx, targetVector.dy))
        let direction = CGVector(dx: targetVector.dx / targetDistance, dy: targetVector.dy / targetDistance)
        let sideVector = CGVector(dx: -direction.dy, dy: direction.dx)
        let speed: CGFloat = 430
        let travelPadding = max(scene.size.width, scene.size.height) + 520
        let lifetime = TimeInterval((targetDistance + travelPadding) / speed)

        for index in 0..<24 {
            let row = index / 6
            let column = index % 6
            let along = CGFloat(row - 2) * 18
            let across = CGFloat(column) * 16 - 40
            let jitter = CGFloat(((index * 37 + sequence * 13) % 11) - 5) * 2
            let position = CGPoint(
                x: startCenter.x + direction.dx * along + sideVector.dx * (across + jitter),
                y: startCenter.y + direction.dy * along + sideVector.dy * (across + jitter)
            )
            let enemy = GameNodeFactory.makeEnemy(archetype: archetype, elapsedTime: scene.runState.elapsedTime, position: position)
            EnemyStyleCatalog.apply(to: enemy, archetype: archetype)
            enemy.configureDirectionalSpriteIfAvailable(levelID: directionalSkinLevelID(for: scene))
            enemy.isShadeSwarmMember = true
            enemy.shadeSwarmVelocity = CGVector(dx: direction.dx * speed, dy: direction.dy * speed)
            enemy.shadeSwarmLifetimeRemaining = lifetime + TimeInterval(index % 3) * 0.12
            enemy.setHitboxDebugVisible(scene.level.isDebug)
            scene.worldState.enemies.append(enemy)
            scene.enemyLayer.addChild(enemy)
        }
    }

    private func directionalSkinLevelID(for scene: GameScene) -> String {
        guard scene.level.isDebug else { return scene.level.id }
        return ["dark_streets", "icy_alleys", "hellish_landscapes"].randomElement() ?? scene.level.id
    }
}
