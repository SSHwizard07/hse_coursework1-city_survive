import SpriteKit

struct ProjectileFactory {
    func spawnPlayerProjectile(for weapon: WeaponDefinition, velocity: CGVector, in scene: GameScene) {
        let projectile = GameNodeFactory.makeProjectile(
            weapon: weapon,
            damage: scene.player.progression.damage(for: weapon) * scene.runState.debugDamageMultiplier,
            position: scene.player.position,
            velocity: velocity,
            radius: weapon.projectileRadius * scene.player.progression.areaMultiplier(for: weapon.id)
        )
        scene.worldState.projectiles.append(projectile)
        scene.projectileLayer.addChild(projectile)
    }

    func spawnEnemyProjectile(from enemy: EnemyNode, offset: CGVector, distance: CGFloat, in scene: GameScene) {
        let speed: CGFloat = 250
        let velocity = CGVector(dx: (offset.dx / distance) * speed, dy: (offset.dy / distance) * speed)
        let projectile = GameNodeFactory.makeEnemyProjectile(position: enemy.position, velocity: velocity, damage: max(3, enemy.contactDamage / 2))
        scene.worldState.projectiles.append(projectile)
        scene.projectileLayer.addChild(projectile)
    }

    func spawnWardenPulse(from enemy: EnemyNode, in scene: GameScene) {
        let offsets = [
            CGVector(dx: 1, dy: 0),
            CGVector(dx: -1, dy: 0),
            CGVector(dx: 0, dy: 1),
            CGVector(dx: 0, dy: -1)
        ]
        for offset in offsets {
            let projectile = GameNodeFactory.makeEnemyProjectile(
                position: enemy.position,
                velocity: CGVector(dx: offset.dx * 180, dy: offset.dy * 180),
                damage: max(4, enemy.contactDamage / 3)
            )
            scene.worldState.projectiles.append(projectile)
            scene.projectileLayer.addChild(projectile)
        }
    }
}

extension GameScene {
    func spawnEnemyProjectile(from enemy: EnemyNode, offset: CGVector, distance: CGFloat) {
        ProjectileFactory().spawnEnemyProjectile(from: enemy, offset: offset, distance: distance, in: self)
    }

    func spawnWardensPulse(from enemy: EnemyNode) {
        ProjectileFactory().spawnWardenPulse(from: enemy, in: self)
    }
}
