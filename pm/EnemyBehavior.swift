import SpriteKit

protocol EnemyBehavior {
    func update(enemy: EnemyNode, in scene: GameScene, offset: CGVector, distance: CGFloat, deltaTime: TimeInterval)
}

enum EnemyBehaviorCatalog {
    static func behavior(for archetypeID: String) -> EnemyBehavior {
        switch archetypeID {
        case "sprinter":
            return SprinterBehavior()
        case "spitter":
            return SpitterBehavior()
        case "crawler":
            return CrawlerBehavior()
        case "warden":
            return WardenBehavior()
        default:
            return ChaseBehavior()
        }
    }
}

struct ChaseBehavior: EnemyBehavior {
    func update(enemy: EnemyNode, in scene: GameScene, offset: CGVector, distance: CGFloat, deltaTime: TimeInterval) {
        let step = min(distance, enemy.speedValue * deltaTime)
        scene.moveEnemy(enemy, desiredMovement: CGVector(dx: (offset.dx / distance) * step, dy: (offset.dy / distance) * step))
    }
}

struct CrawlerBehavior: EnemyBehavior {
    func update(enemy: EnemyNode, in scene: GameScene, offset: CGVector, distance: CGFloat, deltaTime: TimeInterval) {
        let wobble = sin(scene.runState.elapsedTime * 2.2 + Double(enemy.hashValue % 11)) * 0.28
        let forward = CGVector(dx: offset.dx / distance, dy: offset.dy / distance)
        let side = CGVector(dx: -forward.dy, dy: forward.dx)
        let step = min(distance, enemy.speedValue * deltaTime)
        scene.moveEnemy(
            enemy,
            desiredMovement: CGVector(
                dx: (forward.dx + side.dx * wobble) * step,
                dy: (forward.dy + side.dy * wobble) * step
            )
        )
    }
}

struct SprinterBehavior: EnemyBehavior {
    func update(enemy: EnemyNode, in scene: GameScene, offset: CGVector, distance: CGFloat, deltaTime: TimeInterval) {
        enemy.behaviorTimer -= deltaTime
        if enemy.isCharging {
            let step = min(distance, enemy.speedValue * 3.0 * deltaTime)
            let separation = sprinterSeparationVector(for: enemy, in: scene, radius: 96)
            let direction = normalized(
                CGVector(
                    dx: enemy.chargeVector.dx + separation.dx * 0.35,
                    dy: enemy.chargeVector.dy + separation.dy * 0.35
                ),
                fallback: enemy.chargeVector
            )
            scene.moveEnemy(enemy, desiredMovement: CGVector(dx: direction.dx * step, dy: direction.dy * step))
            if enemy.behaviorTimer <= 0 {
                enemy.isCharging = false
                enemy.behaviorTimer = 0.65
                enemy.chargeVector = .zero
            }
            return
        }

        let driftStep = min(distance, enemy.speedValue * 0.32 * deltaTime)
        let chaseDirection = CGVector(dx: offset.dx / distance, dy: offset.dy / distance)
        let separation = sprinterSeparationVector(for: enemy, in: scene, radius: 112)
        let direction = normalized(
            CGVector(
                dx: chaseDirection.dx + separation.dx * 1.15,
                dy: chaseDirection.dy + separation.dy * 1.15
            ),
            fallback: chaseDirection
        )
        scene.moveEnemy(enemy, desiredMovement: CGVector(dx: direction.dx * driftStep, dy: direction.dy * driftStep))
        guard enemy.behaviorTimer <= 0 else { return }
        enemy.isCharging = true
        enemy.behaviorTimer = 0.3
        enemy.chargeVector = direction
    }

    private func sprinterSeparationVector(for enemy: EnemyNode, in scene: GameScene, radius: CGFloat) -> CGVector {
        var push = CGVector.zero
        var neighborCount: CGFloat = 0
        for other in scene.worldState.enemies where other !== enemy && other.parent != nil && other.archetypeID == "sprinter" {
            let dx = enemy.position.x - other.position.x
            let dy = enemy.position.y - other.position.y
            let distance = hypot(dx, dy)
            guard distance > 0.1, distance < radius else { continue }
            let strength = (radius - distance) / radius
            push.dx += (dx / distance) * strength
            push.dy += (dy / distance) * strength
            neighborCount += 1
        }

        guard neighborCount > 0 else { return .zero }
        return normalized(CGVector(dx: push.dx / neighborCount, dy: push.dy / neighborCount), fallback: .zero)
    }

    private func normalized(_ vector: CGVector, fallback: CGVector) -> CGVector {
        let magnitude = hypot(vector.dx, vector.dy)
        guard magnitude > 0.001 else { return fallback }
        return CGVector(dx: vector.dx / magnitude, dy: vector.dy / magnitude)
    }
}

struct SpitterBehavior: EnemyBehavior {
    func update(enemy: EnemyNode, in scene: GameScene, offset: CGVector, distance: CGFloat, deltaTime: TimeInterval) {
        let preferredRange: CGFloat = 380
        if distance < preferredRange * 0.78 {
            let step = enemy.speedValue * deltaTime
            scene.moveEnemy(enemy, desiredMovement: CGVector(dx: -(offset.dx / distance) * step, dy: -(offset.dy / distance) * step))
        } else if distance > preferredRange * 1.18 {
            let step = min(distance - preferredRange, enemy.speedValue * 0.7 * deltaTime)
            scene.moveEnemy(enemy, desiredMovement: CGVector(dx: (offset.dx / distance) * step, dy: (offset.dy / distance) * step))
        }

        enemy.behaviorTimer -= deltaTime
        guard enemy.behaviorTimer <= 0 else { return }
        enemy.behaviorTimer = 1.55
        scene.spawnEnemyProjectile(from: enemy, offset: offset, distance: distance)
    }
}

struct WardenBehavior: EnemyBehavior {
    func update(enemy: EnemyNode, in scene: GameScene, offset: CGVector, distance: CGFloat, deltaTime: TimeInterval) {
        let step = min(distance, enemy.speedValue * deltaTime)
        scene.moveEnemy(enemy, desiredMovement: CGVector(dx: (offset.dx / distance) * step, dy: (offset.dy / distance) * step))

        enemy.behaviorTimer -= deltaTime
        guard enemy.behaviorTimer <= 0 else { return }
        enemy.behaviorTimer = 2.8
        scene.spawnWardensPulse(from: enemy)
    }
}

extension GameScene {
    func updateEnemies(deltaTime: TimeInterval) {
        for enemy in worldState.enemies where enemy.parent != nil {
            if enemy.isShadeSwarmMember {
                if level.isDebug && !runState.debugEnemyAggroEnabled {
                    applyEnemyContactIfNeeded(enemy)
                    continue
                }
                updateShadeSwarmMember(enemy, deltaTime: deltaTime)
                continue
            }

            let offset = CGVector(
                dx: player.position.x - enemy.position.x,
                dy: player.position.y - enemy.position.y
            )
            let distance = hypot(offset.dx, offset.dy)
            guard distance > 0 else { continue }

            enemy.face(dominantDirection(for: offset, current: enemy.facingDirection))
            if level.isDebug && !runState.debugEnemyAggroEnabled {
                applyEnemyContactIfNeeded(enemy)
                continue
            }
            EnemyBehaviorCatalog.behavior(for: enemy.archetypeID).update(
                enemy: enemy,
                in: self,
                offset: offset,
                distance: distance,
                deltaTime: deltaTime
            )
            applyEnemyContactIfNeeded(enemy)
        }
    }

    private func updateShadeSwarmMember(_ enemy: EnemyNode, deltaTime: TimeInterval) {
        moveEnemy(
            enemy,
            desiredMovement: CGVector(
                dx: enemy.shadeSwarmVelocity.dx * deltaTime,
                dy: enemy.shadeSwarmVelocity.dy * deltaTime
            )
        )
        enemy.shadeSwarmLifetimeRemaining -= deltaTime
        applyEnemyContactIfNeeded(enemy)

        guard enemy.shadeSwarmLifetimeRemaining <= 0 || isPastShadeSwarmDespawnBounds(enemy.position) else { return }
        worldState.enemies.removeAll { $0 === enemy }
        enemy.removeFromParent()
    }

    private func isPastShadeSwarmDespawnBounds(_ point: CGPoint) -> Bool {
        let margin: CGFloat = 360
        let frame = CGRect(
            x: cameraNode.position.x - size.width / 2 - margin,
            y: cameraNode.position.y - size.height / 2 - margin,
            width: size.width + margin * 2,
            height: size.height + margin * 2
        )
        return !frame.contains(point)
    }

    func applyEnemyContactIfNeeded(_ enemy: EnemyNode) {
        let distance = hypot(enemy.position.x - player.position.x, enemy.position.y - player.position.y)
        guard distance <= enemy.contactRadius + (GameBalance.playerRadius * 0.72) else { return }
        playerDidTakeDamage(enemy.contactDamage)
    }
}
