import SpriteKit

struct MovementSystem {
    func update(scene: GameScene, deltaTime: TimeInterval) {
        movePlayer(in: scene, deltaTime: deltaTime)
    }

    func movePlayer(in scene: GameScene, deltaTime: TimeInterval) {
        let movementMagnitude = hypot(scene.inputState.movementVector.dx, scene.inputState.movementVector.dy)
        guard movementMagnitude > 0.18 else {
            scene.player.showIdle(for: scene.player.facingDirection)
            return
        }

        let direction = dominantDirection(for: scene.inputState.movementVector, current: scene.player.facingDirection)
        scene.player.showRun(for: direction)

        let previousPosition = scene.player.position
        let movement = CGVector(
            dx: scene.inputState.movementVector.dx * GameBalance.playerSpeed * scene.player.progression.movementSpeedMultiplier * scene.runState.debugPlayerSpeedMultiplier * deltaTime,
            dy: scene.inputState.movementVector.dy * GameBalance.playerSpeed * scene.player.progression.movementSpeedMultiplier * scene.runState.debugPlayerSpeedMultiplier * deltaTime
        )
        moveNodeAvoidingObstacles(scene.player, movement: movement, radius: GameBalance.playerRadius, in: scene)
        scene.player.position = scene.mapState.clampToArena(scene.player.position, radius: GameBalance.playerRadius)
        if hypot(scene.player.position.x - previousPosition.x, scene.player.position.y - previousPosition.y) > 0.5 {
            scene.player.emitOutlineTrail(at: previousPosition, in: scene.worldNode)
        }
    }

    func moveEnemy(_ enemy: EnemyNode, desiredMovement: CGVector, in scene: GameScene) {
        let radius = max(enemy.frame.width, enemy.frame.height) / 2
        let candidates = [
            desiredMovement,
            CGVector(dx: desiredMovement.dx, dy: 0),
            CGVector(dx: 0, dy: desiredMovement.dy),
            CGVector(dx: -desiredMovement.dy * 0.75, dy: desiredMovement.dx * 0.75),
            CGVector(dx: desiredMovement.dy * 0.75, dy: -desiredMovement.dx * 0.75)
        ]

        for movement in candidates where canMove(enemy, by: movement, radius: radius, in: scene) {
            enemy.position.x += movement.dx
            enemy.position.y += movement.dy
            scene.lastSafeEnemyPositions[ObjectIdentifier(enemy)] = enemy.position
            return
        }
    }

    func moveNodeAvoidingObstacles(_ node: SKNode, movement: CGVector, radius: CGFloat, in scene: GameScene) {
        let candidates = [
            movement,
            CGVector(dx: movement.dx, dy: 0),
            CGVector(dx: 0, dy: movement.dy)
        ]

        for candidate in candidates where canMove(node, by: candidate, radius: radius, in: scene) {
            node.position.x += candidate.dx
            node.position.y += candidate.dy
            return
        }
    }

    func canMove(_ node: SKNode, by movement: CGVector, radius: CGFloat, in scene: GameScene) -> Bool {
        let candidate = CGPoint(x: node.position.x + movement.dx, y: node.position.y + movement.dy)
        return !isPointBlockedByCurrentMap(candidate, radius: radius, in: scene)
    }

    func dominantDirection(for movement: CGVector, current: PlayerDirection? = nil) -> PlayerDirection {
        let horizontal = abs(movement.dx)
        let vertical = abs(movement.dy)

        if abs(horizontal - vertical) < 0.12, let current {
            return current
        }

        if horizontal > vertical {
            return movement.dx >= 0 ? .east : .west
        }
        return movement.dy >= 0 ? .north : .south
    }

    func isPointBlockedByCurrentMap(_ point: CGPoint, radius: CGFloat = 0, in scene: GameScene) -> Bool {
        !scene.mapState.arenaRect.insetBy(dx: radius, dy: radius).contains(point) || scene.worldState.obstacles.contains { obstacle in
            obstacle.parent != nil && !obstacle.definition.isDestructible && obstacle.definition.blocks(point, radius: radius)
        }
    }
}

extension GameScene {
    func dominantDirection(for movement: CGVector, current: PlayerDirection? = nil) -> PlayerDirection {
        MovementSystem().dominantDirection(for: movement, current: current)
    }

    func moveEnemy(_ enemy: EnemyNode, desiredMovement: CGVector) {
        MovementSystem().moveEnemy(enemy, desiredMovement: desiredMovement, in: self)
    }

    func isPointBlockedByCurrentMap(_ point: CGPoint, radius: CGFloat = 0) -> Bool {
        MovementSystem().isPointBlockedByCurrentMap(point, radius: radius, in: self)
    }

    func keepEnemiesInsideCurrentMap() {
        let liveEnemyIDs = Set(worldState.enemies.filter { $0.parent != nil }.map { ObjectIdentifier($0) })
        lastSafeEnemyPositions = lastSafeEnemyPositions.filter { liveEnemyIDs.contains($0.key) }

        for enemy in worldState.enemies where enemy.parent != nil {
            let enemyID = ObjectIdentifier(enemy)
            let radius = max(enemy.frame.width, enemy.frame.height) / 2
            if !isPointBlockedByCurrentMap(enemy.position, radius: radius) {
                lastSafeEnemyPositions[enemyID] = enemy.position
                continue
            }

            if let lastSafe = lastSafeEnemyPositions[enemyID],
               !isPointBlockedByCurrentMap(lastSafe, radius: radius) {
                enemy.position = lastSafe
                continue
            }

            if let nearestOpenPoint = nearestOpenEnemyPoint(from: enemy.position, radius: radius) {
                enemy.position = nearestOpenPoint
                lastSafeEnemyPositions[enemyID] = nearestOpenPoint
            }
        }
    }

    private func nearestOpenEnemyPoint(from point: CGPoint, radius: CGFloat) -> CGPoint? {
        let clamped = mapState.clampToArena(point, radius: radius)
        if !isPointBlockedByCurrentMap(clamped, radius: radius) {
            return clamped
        }

        let steps: [CGFloat] = [24, 48, 72, 96, 144, 192]
        let directions = [
            CGVector(dx: 1, dy: 0),
            CGVector(dx: -1, dy: 0),
            CGVector(dx: 0, dy: 1),
            CGVector(dx: 0, dy: -1),
            CGVector(dx: 0.707, dy: 0.707),
            CGVector(dx: -0.707, dy: 0.707),
            CGVector(dx: 0.707, dy: -0.707),
            CGVector(dx: -0.707, dy: -0.707)
        ]

        for step in steps {
            for direction in directions {
                let candidate = mapState.clampToArena(
                    CGPoint(
                        x: point.x + direction.dx * step,
                        y: point.y + direction.dy * step
                    ),
                    radius: radius
                )
                if !isPointBlockedByCurrentMap(candidate, radius: radius) {
                    return candidate
                }
            }
        }

        return nil
    }
}
