import Foundation
import SpriteKit

struct GameRuntime {
    private let movementSystem = MovementSystem()
    private let spawnSystem = SpawnSystem()
    private let combatSystem = CombatSystem()

    func update(scene: GameScene, deltaTime: TimeInterval) {
        scene.advanceRunClock(deltaTime: deltaTime)
        guard !scene.completeRunIfNeeded() else { return }
        movementSystem.update(scene: scene, deltaTime: deltaTime)
        scene.updateEnemies(deltaTime: deltaTime)
        spawnSystem.update(scene: scene)
        combatSystem.update(scene: scene, deltaTime: deltaTime)
        scene.attractExperience(deltaTime: deltaTime)
        scene.updateCamera()
        scene.updateHUD()
    }
}

extension GameScene {
    func advanceRunClock(deltaTime: TimeInterval) {
        runState.elapsedTime += deltaTime
        runState.enemySpawnAccumulator += deltaTime
        for weaponID in player.progression.unlockedWeaponIDs {
            runState.weaponAccumulators[weaponID, default: 0] += deltaTime
        }
        runState.damageCooldown = max(0, runState.damageCooldown - deltaTime)
    }

    func completeRunIfNeeded() -> Bool {
        guard runState.elapsedTime >= GameRules.runDuration else { return false }
        runState.elapsedTime = GameRules.runDuration
        runState.isGameOver = true
        configureGameOverSummary(survivedTime: "30:00")
        showGameOverOverlay()
        return true
    }
}
