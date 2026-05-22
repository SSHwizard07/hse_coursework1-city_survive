import CoreGraphics
import Foundation
import UIKit

struct InputState {
    var joystickTouch: UITouch?
    var movementVector = CGVector.zero

    mutating func reset() {
        joystickTouch = nil
        movementVector = .zero
    }
}

struct ActiveLoadoutState {
    var weaponIDs = GameBalance.starterWeaponIDs
    var passiveKinds: [UpgradeKind] = []

    mutating func sync(with progression: PlayerProgression) {
        weaponIDs = Array(progression.unlockedWeaponIDs.prefix(5))
        passiveKinds = []
        if progression.maxHealthLevel > 0 { passiveKinds.append(.purpleHeart) }
        if progression.movementSpeedLevel > 0 { passiveKinds.append(.wings) }
        if progression.attackSpeedLevel > 0 { passiveKinds.append(.energyDrink) }
        if progression.areaLevel > 0 { passiveKinds.append(.area) }
        if progression.experienceGainLevel > 0 { passiveKinds.append(.experienceGain) }
        if progression.armorLevel > 0 { passiveKinds.append(.armor) }
        if progression.projectileCountLevel > 0 { passiveKinds.append(.projectileCount) }
        if progression.magnetLevel > 0 { passiveKinds.append(.magnet) }
    }
}

enum CoinBank {
    private static let totalCoinsKey = "totalCoins"

    static var totalCoins: Int {
        UserDefaults.standard.integer(forKey: totalCoinsKey)
    }

    static func add(_ amount: Int) {
        UserDefaults.standard.set(totalCoins + amount, forKey: totalCoinsKey)
    }

    static func resetForTesting() {
        UserDefaults.standard.removeObject(forKey: totalCoinsKey)
    }
}

struct RunState {
    var lastUpdateTime: TimeInterval = 0
    var elapsedTime: TimeInterval = 0
    var killCount = 0
    var coinCount = 0
    var enemySpawnAccumulator: TimeInterval = 0
    var enemySpawnSequence = 0
    var shadeSwarmEventSequence = 0
    var nextShadeSwarmEventTime: TimeInterval = 55
    var wardenEventIndex = 0
    var weaponAccumulators: [String: TimeInterval] = Dictionary(uniqueKeysWithValues: GameBalance.starterWeaponIDs.map { ($0, 0) })
    var damageCooldown: TimeInterval = 0
    var batAttackDirection: CGFloat = 1
    var orbitAngle: CGFloat = 0
    var debugPlayerSpeedMultiplier: CGFloat = 1
    var debugAttackSpeedMultiplier: CGFloat = 1
    var debugDamageMultiplier = 1
    var debugAutoSpawnEnabled = false
    var debugEnemyAggroEnabled = true
    var debugSelectedEnemyID = "drifter"
    var debugSpawnMenuVisible = false
    var isDebugPanelHidden = false
    var isPaused = false
    var isGameOver = false
    var isUpgradeSelectionPresented = false
    var pendingUpgradeSelectionCount = 0
    var currentUpgradeChoices: [UpgradeDefinition] = []
    var activeLoadout = ActiveLoadoutState()

    mutating func resetForNewRun() {
        self = RunState()
    }
}

struct WorldState {
    var enemies: [EnemyNode] = []
    var projectiles: [ProjectileNode] = []
    var pickups: [ExperiencePickupNode] = []
    var healingPickups: [HealingPickupNode] = []
    var coinPickups: [CoinPickupNode] = []
    var obstacles: [ObstacleNode] = []
    var upgradeChest: ChestNode?

    mutating func reset() {
        enemies.removeAll(keepingCapacity: false)
        projectiles.removeAll(keepingCapacity: false)
        pickups.removeAll(keepingCapacity: false)
        healingPickups.removeAll(keepingCapacity: false)
        coinPickups.removeAll(keepingCapacity: false)
        obstacles.removeAll(keepingCapacity: false)
        upgradeChest = nil
    }
}
