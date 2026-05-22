import SpriteKit

struct WeaponTargeting {
    func nearestEnemy(in scene: GameScene) -> EnemyNode? {
        var closestEnemy: EnemyNode?
        var closestDistance = CGFloat.greatestFiniteMagnitude

        for enemy in scene.worldState.enemies where enemy.parent != nil {
            let distance = hypot(enemy.position.x - scene.player.position.x, enemy.position.y - scene.player.position.y)
            if distance < closestDistance {
                closestDistance = distance
                closestEnemy = enemy
            }
        }
        return closestEnemy
    }

    func baseDirection(from player: PlayerNode, to target: EnemyNode?) -> CGVector? {
        guard let target else { return CGVector(dx: 1, dy: 0) }
        let offset = CGVector(dx: target.position.x - player.position.x, dy: target.position.y - player.position.y)
        let distance = hypot(offset.dx, offset.dy)
        guard distance > 0 else { return nil }
        return CGVector(dx: offset.dx / distance, dy: offset.dy / distance)
    }

    func spreadAngles(count: Int, spread: CGFloat) -> [CGFloat] {
        guard count > 1 else { return [0] }
        let step = spread / CGFloat(count - 1)
        let start = -spread / 2
        return (0..<count).map { start + CGFloat($0) * step }
    }

    func radialEffectPositions(center: CGPoint, count: Int, spacing: CGFloat) -> [CGPoint] {
        guard count > 1 else { return [center] }
        return (0..<count).map { index in
            let angle = CGFloat(index) * (CGFloat.pi * 2 / CGFloat(count))
            return CGPoint(x: center.x + cos(angle) * spacing, y: center.y + sin(angle) * spacing)
        }
    }

    func rotated(_ vector: CGVector, by angle: CGFloat) -> CGVector {
        CGVector(
            dx: (vector.dx * cos(angle)) - (vector.dy * sin(angle)),
            dy: (vector.dx * sin(angle)) + (vector.dy * cos(angle))
        )
    }

    func facingVector(for direction: PlayerDirection) -> CGVector {
        switch direction {
        case .north:
            return CGVector(dx: 0, dy: 1)
        case .east:
            return CGVector(dx: 1, dy: 0)
        case .south:
            return CGVector(dx: 0, dy: -1)
        case .west:
            return CGVector(dx: -1, dy: 0)
        }
    }

    func dot(_ first: CGVector, _ second: CGVector) -> CGFloat {
        first.dx * second.dx + first.dy * second.dy
    }

    func batWidth(at forwardDistance: CGFloat, range: CGFloat) -> CGFloat {
        14 + (forwardDistance / range) * 18
    }

    func batDirection(for index: Int, baseDirection: CGVector) -> CGVector {
        index.isMultiple(of: 2) ? baseDirection : CGVector(dx: -baseDirection.dx, dy: -baseDirection.dy)
    }

    func batSide(for direction: CGVector, attackDirection: CGFloat) -> CGVector {
        CGVector(dx: -direction.dy * attackDirection, dy: direction.dx * attackDirection)
    }

    func batDimensionScale(for index: Int) -> CGFloat {
        1 + CGFloat(index) * 0.08
    }

    func damageFrame(for obstacle: ObstacleNode) -> CGRect {
        guard obstacle.definition.kind == .healingCache else { return obstacle.definition.frame }
        return obstacle.definition.frame.insetBy(dx: obstacle.definition.frame.width * 0.1, dy: obstacle.definition.frame.height * 0.1)
    }

    func distance(from point: CGPoint, to rect: CGRect) -> CGFloat {
        let dx = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return hypot(dx, dy)
    }
}
