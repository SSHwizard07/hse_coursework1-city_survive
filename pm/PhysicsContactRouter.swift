import SpriteKit

struct PhysicsContactRouter {
    func handle(_ contact: SKPhysicsContact, in scene: GameScene) {
        let bodies = [contact.bodyA, contact.bodyB]

        if let projectile = bodies.compactMap({ $0.node as? ProjectileNode }).first,
           projectile.isEnemyProjectile,
           bodies.contains(where: { $0.node === scene.player }),
           projectile.parent != nil {
            CombatSystem().playerDidTakeDamage(projectile.damage, in: scene)
            CombatSystem().removeProjectile(projectile, in: scene)
            return
        }

        if let projectile = bodies.compactMap({ $0.node as? ProjectileNode }).first,
           let enemy = bodies.compactMap({ $0.node as? EnemyNode }).first,
           !projectile.isEnemyProjectile,
           projectile.parent != nil,
           enemy.parent != nil {
            CombatSystem().damageEnemy(enemy, amount: projectile.damage, in: scene)
            CombatSystem().removeProjectile(projectile, in: scene)
            return
        }

        if let projectile = bodies.compactMap({ $0.node as? ProjectileNode }).first,
           let obstacle = bodies.compactMap({ $0.node as? ObstacleNode }).first,
           projectile.parent != nil,
           obstacle.parent != nil,
           obstacle.dropsHealing {
            CombatSystem().damageObstacle(obstacle, amount: projectile.damage, in: scene)
            CombatSystem().removeProjectile(projectile, in: scene)
            return
        }

        if let enemy = bodies.compactMap({ $0.node as? EnemyNode }).first,
           bodies.contains(where: { $0.node === scene.player }) {
            CombatSystem().playerDidTakeDamage(enemy.contactDamage, in: scene)
            return
        }

        if let chest = bodies.compactMap({ $0.node as? ChestNode }).first,
           bodies.contains(where: { $0.node === scene.player }) {
            scene.collectUpgradeChest(chest)
            return
        }

        if let pickup = bodies.compactMap({ $0.node as? ExperiencePickupNode }).first,
           bodies.contains(where: { $0.node === scene.player }) {
            scene.gainExperience(pickup.value)
            CombatSystem().removePickup(pickup, in: scene)
            return
        }

        if let pickup = bodies.compactMap({ $0.node as? HealingPickupNode }).first,
           bodies.contains(where: { $0.node === scene.player }) {
            CombatSystem().healPlayer(pickup.value, in: scene)
            CombatSystem().removeHealingPickup(pickup, in: scene)
            return
        }

        if let pickup = bodies.compactMap({ $0.node as? CoinPickupNode }).first,
           bodies.contains(where: { $0.node === scene.player }) {
            CombatSystem().collectCoinPickup(pickup, in: scene)
        }
    }
}
