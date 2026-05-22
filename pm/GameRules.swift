import CoreGraphics
import Foundation

struct LevelDefinition: Equatable {
    let id: String
    let name: String
    let subtitle: String
    let arenaSize: CGSize
    let obstacleCount: Int
    let playerSafeRadius: CGFloat
    let spawnIntervalMultiplier: TimeInterval
    let spawnCountBonus: Int
    let mapSeed: UInt64

    var isDebug: Bool {
        id == "debug_lab"
    }
}

enum LevelCatalog {
    static let levels: [LevelDefinition] = [
        LevelDefinition(
            id: "dark_streets",
            name: "Dark Streets",
            subtitle: "Wide paths, steady pressure",
            arenaSize: CGSize(width: 24000, height: 24000),
            obstacleCount: 240,
            playerSafeRadius: 460,
            spawnIntervalMultiplier: 1.08,
            spawnCountBonus: 0,
            mapSeed: 101
        ),
        LevelDefinition(
            id: "icy_alleys",
            name: "Icy Alleys",
            subtitle: "More cover, tighter movement",
            arenaSize: CGSize(width: 26400, height: 26400),
            obstacleCount: 340,
            playerSafeRadius: 420,
            spawnIntervalMultiplier: 1.0,
            spawnCountBonus: 1,
            mapSeed: 202
        ),
        LevelDefinition(
            id: "hellish_landscapes",
            name: "Hellish Landscapes",
            subtitle: "Large, dense, aggressive",
            arenaSize: CGSize(width: 28800, height: 28800),
            obstacleCount: 440,
            playerSafeRadius: 380,
            spawnIntervalMultiplier: 0.88,
            spawnCountBonus: 2,
            mapSeed: 303
        ),
        LevelDefinition(
            id: "debug_lab",
            name: "Debug Lab",
            subtitle: "Live tuning, spawns, weapons",
            arenaSize: CGSize(width: 20800, height: 20800),
            obstacleCount: 144,
            playerSafeRadius: 520,
            spawnIntervalMultiplier: 999,
            spawnCountBonus: 0,
            mapSeed: 909
        )
    ]

    static let defaultLevel = levels[0]

    static func level(withID id: String) -> LevelDefinition {
        levels.first { $0.id == id } ?? defaultLevel
    }
}

enum WeaponPattern: String, Codable, Equatable {
    case single
    case shotgun
    case taser
    case bat
    case knifeFan
    case molotov
    case nunchucks
}

struct WeaponDefinition: Codable {
    let id: String
    let name: String
    let pattern: WeaponPattern
    let projectileSpeed: CGFloat
    let projectileRadius: CGFloat
    let projectileLifetime: TimeInterval
    let baseDamage: Int
    let damagePerUpgrade: Int
    let baseCooldown: TimeInterval
    let cooldownReductionPerUpgrade: TimeInterval

    func damage(for upgradeLevel: Int) -> Int {
        baseDamage + max(upgradeLevel - 1, 0) * damagePerUpgrade
    }

    func cooldown(for upgradeLevel: Int) -> TimeInterval {
        max(0.18, baseCooldown - (Double(max(upgradeLevel - 1, 0)) * cooldownReductionPerUpgrade))
    }
}

struct EnemyArchetype: Codable {
    let id: String
    let name: String
    let radius: CGFloat
    let baseHealth: Int
    let healthScalePerMinute: Int
    let baseSpeed: CGFloat
    let speedScalePerMinute: CGFloat
    let baseContactDamage: Int
    let damageScalePerMinute: Int
    let experienceValue: Int

    func health(at elapsedTime: TimeInterval) -> Int {
        baseHealth + Int(elapsedTime / 60) * healthScalePerMinute
    }

    func speed(at elapsedTime: TimeInterval) -> CGFloat {
        baseSpeed + CGFloat(elapsedTime / 60) * speedScalePerMinute
    }

    func contactDamage(at elapsedTime: TimeInterval) -> Int {
        baseContactDamage + Int(elapsedTime / 60) * damageScalePerMinute
    }
}

enum UpgradeKind: String, Codable, CaseIterable {
    case purpleHeart
    case wings
    case projectileCount
    case weaponDamage
    case weaponSpeed
    case weaponProjectiles
    case weaponArea
    case weaponPower
    case energyDrink
    case area
    case experienceGain
    case armor
    case magnet
    case healthCollectible
    case coinReward
    case vitality
    case taser
    case shotgun
    case knifeFan
    case molotov
    case nunchucks
    case rpg
    case blaster
}

struct UpgradeDefinition: Codable, Equatable {
    let kind: UpgradeKind
    let name: String
    let description: String
    let weaponID: String?

    init(kind: UpgradeKind, name: String, description: String, weaponID: String? = nil) {
        self.kind = kind
        self.name = name
        self.description = description
        self.weaponID = weaponID
    }
}

struct SpawnDirective {
    let count: Int
    let archetypeID: String
}

struct EnemySpawnWeight: Equatable {
    let archetypeID: String
    let weight: Int
}

struct PlayerProgression {
    var level = 1
    var experience = 0
    var acquiredUpgradeCount = 0
    var maxHealthLevel = 0
    var movementSpeedLevel = 0
    var attackSpeedLevel = 0
    var projectileCountLevel = 0
    var areaLevel = 0
    var experienceGainLevel = 0
    var armorLevel = 0
    var magnetLevel = 0
    var unlockedWeaponIDs = GameBalance.starterWeaponIDs
    var weaponDamageLevels = Dictionary(uniqueKeysWithValues: GameBalance.starterWeaponIDs.map { ($0, 0) })
    var weaponSpeedLevels = Dictionary(uniqueKeysWithValues: GameBalance.starterWeaponIDs.map { ($0, 0) })
    var weaponProjectileLevels = Dictionary(uniqueKeysWithValues: GameBalance.starterWeaponIDs.map { ($0, 0) })
    var weaponAreaLevels = Dictionary(uniqueKeysWithValues: GameBalance.starterWeaponIDs.map { ($0, 0) })

    var pickupRadiusMultiplier: CGFloat {
        1 + (CGFloat(magnetLevel) * 0.04)
    }

    var maxHealth: Int {
        GameBalance.basePlayerHealth + (maxHealthLevel * 20)
    }

    var movementSpeedMultiplier: CGFloat {
        1 + (CGFloat(movementSpeedLevel) * 0.015)
    }

    var globalAttackSpeedMultiplier: Double {
        1 + (Double(attackSpeedLevel) * 0.015)
    }

    var areaMultiplier: CGFloat {
        1 + (CGFloat(areaLevel) * 0.018)
    }

    var experienceGainMultiplier: Double {
        1 + (Double(experienceGainLevel) * 0.02)
    }

    var armorDamageMultiplier: Double {
        max(0.82, 1 - (Double(armorLevel) * 0.02))
    }

    var nextUpgradeRequiresChest: Bool {
        (acquiredUpgradeCount + 1) % 5 == 0
    }

    mutating func apply(_ upgrade: UpgradeDefinition) {
        switch upgrade.kind {
        case .purpleHeart, .vitality:
            maxHealthLevel += 1
            acquiredUpgradeCount += 1
        case .wings:
            movementSpeedLevel += 1
            acquiredUpgradeCount += 1
        case .projectileCount:
            projectileCountLevel += 1
            acquiredUpgradeCount += 1
        case .weaponPower, .weaponDamage:
            guard let weaponID = upgrade.weaponID ?? unlockedWeaponIDs.first,
                  weaponUpgradeLevel(for: weaponID) < GameRules.maxUpgradeLevel else { return }
            weaponDamageLevels[weaponID, default: 0] += 1
            acquiredUpgradeCount += 1
        case .weaponSpeed:
            guard let weaponID = upgrade.weaponID ?? unlockedWeaponIDs.first,
                  weaponUpgradeLevel(for: weaponID) < GameRules.maxUpgradeLevel else { return }
            weaponSpeedLevels[weaponID, default: 0] += 1
            acquiredUpgradeCount += 1
        case .weaponArea:
            guard let weaponID = upgrade.weaponID ?? unlockedWeaponIDs.first,
                  weaponUpgradeLevel(for: weaponID) < GameRules.maxUpgradeLevel else { return }
            weaponAreaLevels[weaponID, default: 0] += 1
            acquiredUpgradeCount += 1
        case .weaponProjectiles:
            guard let weaponID = upgrade.weaponID ?? unlockedWeaponIDs.first,
                  weaponUpgradeLevel(for: weaponID) < GameRules.maxUpgradeLevel else { return }
            weaponProjectileLevels[weaponID, default: 0] += 1
            acquiredUpgradeCount += 1
        case .energyDrink:
            attackSpeedLevel += 1
            acquiredUpgradeCount += 1
        case .area:
            areaLevel += 1
            acquiredUpgradeCount += 1
        case .experienceGain:
            experienceGainLevel += 1
            acquiredUpgradeCount += 1
        case .armor:
            armorLevel += 1
            acquiredUpgradeCount += 1
        case .magnet:
            magnetLevel += 1
            acquiredUpgradeCount += 1
        case .healthCollectible, .coinReward:
            return
        case .taser, .shotgun, .blaster, .knifeFan, .molotov, .nunchucks, .rpg:
            guard let weaponID = GameBalance.weaponID(unlockedBy: upgrade.kind),
                  !unlockedWeaponIDs.contains(weaponID) else { return }
            unlockedWeaponIDs.append(weaponID)
            weaponDamageLevels[weaponID] = 0
            weaponSpeedLevels[weaponID] = 0
            weaponProjectileLevels[weaponID] = 0
            weaponAreaLevels[weaponID] = 0
            acquiredUpgradeCount += 1
        }
    }

    func damage(for weapon: WeaponDefinition) -> Int {
        weapon.damage(for: weaponDamageLevels[weapon.id, default: 0] + 1)
    }

    func cooldown(for weapon: WeaponDefinition) -> TimeInterval {
        weapon.cooldown(for: weaponSpeedLevels[weapon.id, default: 0] + 1) / globalAttackSpeedMultiplier
    }

    func areaMultiplier(for weaponID: String) -> CGFloat {
        areaMultiplier * (1 + (CGFloat(weaponAreaLevels[weaponID, default: 0]) * 0.035))
    }

    func projectileBonus(for weaponID: String) -> Int {
        projectileCountLevel + weaponProjectileLevels[weaponID, default: 0]
    }

    func weaponUpgradeLevel(for weaponID: String) -> Int {
        min(
            GameRules.maxUpgradeLevel,
            weaponDamageLevels[weaponID, default: 0]
                + weaponSpeedLevels[weaponID, default: 0]
                + weaponAreaLevels[weaponID, default: 0]
        )
    }

    mutating func awardExperience(_ amount: Int) -> Int {
        var earnedLevels = 0
        experience += amount

        while experience >= GameRules.experienceRequired(for: level) {
            experience -= GameRules.experienceRequired(for: level)
            level += 1
            earnedLevels += 1
        }

        return earnedLevels
    }
}

enum GameRules {
    static let runDuration: TimeInterval = 30 * 60
    static let maxUpgradeLevel = 9

    static func enemySpawnInterval(at elapsedTime: TimeInterval) -> TimeInterval {
        let ramp = min(elapsedTime / runDuration, 1)
        return max(0.36, 0.95 - (0.42 * ramp))
    }

    static func spawnDirective(at elapsedTime: TimeInterval) -> SpawnDirective {
        spawnDirective(at: elapsedTime, sequence: 0)
    }

    static func spawnDirective(at elapsedTime: TimeInterval, sequence: Int) -> SpawnDirective {
        let baseCount = 3 + min(Int(elapsedTime / 300), 7)
        if let waveID = focusedWaveID(at: elapsedTime) {
            return SpawnDirective(count: baseCount + 3, archetypeID: waveID)
        }
        return SpawnDirective(count: baseCount, archetypeID: weightedEnemyID(at: elapsedTime, sequence: sequence))
    }

    static func focusedWaveID(at elapsedTime: TimeInterval) -> String? {
        let waves: [(start: TimeInterval, duration: TimeInterval, archetypeID: String)] = [
            (180, 35, "crawler"),
            (420, 35, "brute"),
            (660, 35, "sprinter"),
            (900, 35, "splitter"),
            (1140, 40, "spitter")
        ]
        return waves.first { elapsedTime >= $0.start && elapsedTime < $0.start + $0.duration }?.archetypeID
    }

    static func enemySpawnWeights(at elapsedTime: TimeInterval) -> [EnemySpawnWeight] {
        var weights = [EnemySpawnWeight(archetypeID: "drifter", weight: 18)]
        if elapsedTime >= 240 {
            weights.append(EnemySpawnWeight(archetypeID: "crawler", weight: 3))
        }
        if elapsedTime >= 480 {
            weights.append(EnemySpawnWeight(archetypeID: "brute", weight: 2))
            weights[0] = EnemySpawnWeight(archetypeID: "drifter", weight: 16)
        }
        if elapsedTime >= 720 {
            weights.append(EnemySpawnWeight(archetypeID: "sprinter", weight: 2))
        }
        if elapsedTime >= 960 {
            weights.append(EnemySpawnWeight(archetypeID: "splitter", weight: 2))
        }
        if elapsedTime >= 1200 {
            weights.append(EnemySpawnWeight(archetypeID: "spitter", weight: 2))
        }
        return weights
    }

    static func weightedEnemyID(at elapsedTime: TimeInterval, sequence: Int) -> String {
        let weights = enemySpawnWeights(at: elapsedTime)
        let totalWeight = weights.reduce(0) { $0 + max(0, $1.weight) }
        guard totalWeight > 0 else { return "drifter" }

        var slot = abs(sequence * 7 + Int(elapsedTime / 3)) % totalWeight
        for weight in weights {
            slot -= max(0, weight.weight)
            if slot < 0 {
                return weight.archetypeID
            }
        }
        return weights[0].archetypeID
    }

    static func experienceRequired(for level: Int) -> Int {
        guard level > 1 else { return 5 }
        let completedLevels = level - 1
        return 5 + (completedLevels * 3) + (completedLevels * completedLevels)
    }

    static func upgradeAwarded(at level: Int, upgrades: [UpgradeDefinition]) -> UpgradeDefinition {
        let fallbackProgression = PlayerProgression(level: level)
        return upgradeChoices(for: fallbackProgression, upgrades: upgrades).first
            ?? UpgradeDefinition(kind: .purpleHeart, name: "Purple Heart", description: "+35 max health")
    }

    static func upgradeChoices(for progression: PlayerProgression, upgrades: [UpgradeDefinition]) -> [UpgradeDefinition] {
        var candidates = passiveUpgradeChoices(for: progression)
        if progression.unlockedWeaponIDs.count < GameBalance.maxWeaponSlots {
            candidates.append(contentsOf: weaponUnlockChoices(for: progression))
        }
        candidates.append(contentsOf: weaponStatUpgradeChoices(for: progression))
        if candidates.isEmpty {
            return fullyUpgradedRewardChoices()
        }
        return Array(candidates.shuffled().prefix(3))
    }

    static func isWeaponUnlock(_ kind: UpgradeKind) -> Bool {
        switch kind {
        case .taser, .shotgun, .blaster, .knifeFan, .molotov, .nunchucks, .rpg:
            return true
        case .purpleHeart, .wings, .projectileCount, .weaponDamage, .weaponSpeed, .weaponProjectiles, .weaponArea, .weaponPower, .energyDrink, .area, .experienceGain, .armor, .magnet, .healthCollectible, .coinReward, .vitality:
            return false
        }
    }

    private static func passiveUpgradeChoices(for progression: PlayerProgression) -> [UpgradeDefinition] {
        var choices: [UpgradeDefinition] = []
        let existingPassiveKinds = activePassiveKinds(for: progression)
        let canAddNewPassive = existingPassiveKinds.count < GameBalance.maxPassiveSlots

        if progression.maxHealthLevel < maxUpgradeLevel && (canAddNewPassive || progression.maxHealthLevel > 0) {
            choices.append(UpgradeDefinition(kind: .purpleHeart, name: progression.maxHealthLevel == 0 ? "Purple Heart" : "Purple Heart \(progression.maxHealthLevel + 1)", description: "+20 max health"))
        }
        if progression.movementSpeedLevel < maxUpgradeLevel && (canAddNewPassive || progression.movementSpeedLevel > 0) {
            choices.append(UpgradeDefinition(kind: .wings, name: progression.movementSpeedLevel == 0 ? "Wings" : "Wings \(progression.movementSpeedLevel + 1)", description: "Move 1.5% faster"))
        }
        if progression.attackSpeedLevel < maxUpgradeLevel && (canAddNewPassive || progression.attackSpeedLevel > 0) {
            choices.append(UpgradeDefinition(kind: .energyDrink, name: progression.attackSpeedLevel == 0 ? "Energy Drink" : "Energy Drink \(progression.attackSpeedLevel + 1)", description: "All weapons fire 1.5% faster"))
        }
        if progression.projectileCountLevel < maxUpgradeLevel && (canAddNewPassive || progression.projectileCountLevel > 0) {
            choices.append(UpgradeDefinition(kind: .projectileCount, name: progression.projectileCountLevel == 0 ? "Extra Projectiles" : "Extra Projectiles \(progression.projectileCountLevel + 1)", description: "+1 projectile or strike for every weapon"))
        }
        if progression.areaLevel < maxUpgradeLevel && (canAddNewPassive || progression.areaLevel > 0) {
            choices.append(UpgradeDefinition(kind: .area, name: progression.areaLevel == 0 ? "Area" : "Area \(progression.areaLevel + 1)", description: "Weapon areas grow 1.8%"))
        }
        if progression.experienceGainLevel < maxUpgradeLevel && (canAddNewPassive || progression.experienceGainLevel > 0) {
            choices.append(UpgradeDefinition(kind: .experienceGain, name: progression.experienceGainLevel == 0 ? "XP Gain" : "XP Gain \(progression.experienceGainLevel + 1)", description: "Gain 2% more XP"))
        }
        if progression.armorLevel < maxUpgradeLevel && (canAddNewPassive || progression.armorLevel > 0) {
            choices.append(UpgradeDefinition(kind: .armor, name: progression.armorLevel == 0 ? "Armor" : "Armor \(progression.armorLevel + 1)", description: "Take 2% less damage"))
        }
        if progression.magnetLevel < maxUpgradeLevel && (canAddNewPassive || progression.magnetLevel > 0) {
            choices.append(UpgradeDefinition(kind: .magnet, name: progression.magnetLevel == 0 ? "Magnet" : "Magnet \(progression.magnetLevel + 1)", description: "Pickups pull from slightly farther away"))
        }
        return choices
    }

    private static func activePassiveKinds(for progression: PlayerProgression) -> [UpgradeKind] {
        var kinds: [UpgradeKind] = []
        if progression.maxHealthLevel > 0 { kinds.append(.purpleHeart) }
        if progression.movementSpeedLevel > 0 { kinds.append(.wings) }
        if progression.attackSpeedLevel > 0 { kinds.append(.energyDrink) }
        if progression.areaLevel > 0 { kinds.append(.area) }
        if progression.experienceGainLevel > 0 { kinds.append(.experienceGain) }
        if progression.armorLevel > 0 { kinds.append(.armor) }
        if progression.projectileCountLevel > 0 { kinds.append(.projectileCount) }
        if progression.magnetLevel > 0 { kinds.append(.magnet) }
        return kinds
    }

    private static func fullyUpgradedRewardChoices() -> [UpgradeDefinition] {
        [
            UpgradeDefinition(kind: .healthCollectible, name: "Donut", description: "Restore \(GameBalance.healingPickupValue) health"),
            UpgradeDefinition(kind: .coinReward, name: "Coins", description: "+5 coins")
        ]
    }

    private static func weaponUnlockChoices(for progression: PlayerProgression) -> [UpgradeDefinition] {
        GameBalance.weaponDefinitions
            .filter { !GameBalance.starterWeaponIDs.contains($0.id) && !progression.unlockedWeaponIDs.contains($0.id) }
            .map { weapon in
                UpgradeDefinition(
                    kind: GameBalance.upgradeKind(unlocking: weapon.id),
                    name: weapon.name,
                    description: "Unlocks \(weapon.name)",
                    weaponID: weapon.id
                )
            }
    }

    private static func weaponStatUpgradeChoices(for progression: PlayerProgression) -> [UpgradeDefinition] {
        var choices: [UpgradeDefinition] = []
        for weaponID in progression.unlockedWeaponIDs {
            let weaponLevel = progression.weaponUpgradeLevel(for: weaponID)
            guard weaponLevel < maxUpgradeLevel else { continue }

            let weapon = GameBalance.weapon(for: weaponID)
            let nextLevel = weaponLevel + 1
            if progression.weaponDamageLevels[weaponID, default: 0] < maxUpgradeLevel {
                choices.append(UpgradeDefinition(kind: .weaponDamage, name: "\(weapon.name) Damage \(nextLevel)", description: "+\(weapon.damagePerUpgrade) \(weapon.name) damage", weaponID: weaponID))
            }
            if progression.weaponSpeedLevels[weaponID, default: 0] < maxUpgradeLevel {
                choices.append(UpgradeDefinition(kind: .weaponSpeed, name: "\(weapon.name) Speed \(nextLevel)", description: "\(weapon.name) fires slightly faster", weaponID: weaponID))
            }
            if progression.weaponAreaLevels[weaponID, default: 0] < maxUpgradeLevel {
                choices.append(UpgradeDefinition(kind: .weaponArea, name: "\(weapon.name) Area \(nextLevel)", description: "\(weapon.name) area grows slightly", weaponID: weaponID))
            }
        }
        return choices
    }
}

struct GameBalance {
    static let maxWeaponSlots = 5
    static let maxPassiveSlots = 5
    static let playerSpeed: CGFloat = 285
    static let playerRadius: CGFloat = 22
    static let basePlayerHealth = 500
    static let healingPickupValue = 18
    static let batWeaponID = "bat"
    static let taserWeaponID = "taser"
    static let shotgunWeaponID = "shotgun"
    static let blasterWeaponID = "blaster"
    static let starterWeaponIDs = [batWeaponID]
    static let knifeFanWeaponID = "knife_fan"
    static let molotovWeaponID = "molotov"
    static let nunchucksWeaponID = "nunchucks"
    static let rpgWeaponID = "rpg"

    private static let content = GameContentLoader.load()

    static let weaponDefinitions: [WeaponDefinition] = content.weapons
    static let enemyArchetypes: [EnemyArchetype] = content.enemyArchetypes
    static let upgrades: [UpgradeDefinition] = content.upgrades

    static func enemySpawnInterval(at elapsedTime: TimeInterval) -> TimeInterval {
        GameRules.enemySpawnInterval(at: elapsedTime)
    }

    static func spawnDirective(at elapsedTime: TimeInterval) -> SpawnDirective {
        GameRules.spawnDirective(at: elapsedTime)
    }

    static func spawnDirective(at elapsedTime: TimeInterval, sequence: Int) -> SpawnDirective {
        GameRules.spawnDirective(at: elapsedTime, sequence: sequence)
    }

    static func experienceRequired(for level: Int) -> Int {
        GameRules.experienceRequired(for: level)
    }

    static func upgradeAwarded(at level: Int) -> UpgradeDefinition {
        GameRules.upgradeAwarded(at: level, upgrades: upgrades)
    }

    static func upgradeChoices(for progression: PlayerProgression) -> [UpgradeDefinition] {
        GameRules.upgradeChoices(for: progression, upgrades: upgrades)
    }

    static func weaponID(unlockedBy kind: UpgradeKind) -> String? {
        switch kind {
        case .taser:
            return taserWeaponID
        case .shotgun:
            return shotgunWeaponID
        case .blaster:
            return blasterWeaponID
        case .knifeFan:
            return knifeFanWeaponID
        case .molotov:
            return molotovWeaponID
        case .nunchucks:
            return nunchucksWeaponID
        case .rpg:
            return rpgWeaponID
        case .purpleHeart, .wings, .projectileCount, .weaponDamage, .weaponSpeed, .weaponProjectiles, .weaponArea, .weaponPower, .energyDrink, .area, .experienceGain, .armor, .magnet, .healthCollectible, .coinReward, .vitality:
            return nil
        }
    }

    static func upgradeKind(unlocking weaponID: String) -> UpgradeKind {
        switch weaponID {
        case taserWeaponID:
            return .taser
        case shotgunWeaponID:
            return .shotgun
        case blasterWeaponID:
            return .blaster
        case knifeFanWeaponID:
            return .knifeFan
        case molotovWeaponID:
            return .molotov
        case nunchucksWeaponID:
            return .nunchucks
        case rpgWeaponID:
            return .rpg
        default:
            return .blaster
        }
    }

    static func archetype(for id: String) -> EnemyArchetype {
        guard let archetype = enemyArchetypes.first(where: { $0.id == id }) else {
            fatalError("Missing enemy archetype: \(id)")
        }
        return archetype
    }

    static func weapon(for id: String) -> WeaponDefinition {
        guard let weapon = weaponDefinitions.first(where: { $0.id == id }) else {
            fatalError("Missing weapon: \(id)")
        }
        return weapon
    }

    static func projectileTextureName(for weaponID: String) -> String? {
        switch weaponID {
        case knifeFanWeaponID:
            return "stuff/knifpr"
        case blasterWeaponID:
            return "stuff/blstrpr"
        case rpgWeaponID:
            return "stuff/rpgpr"
        case shotgunWeaponID:
            return "stuff/shgnpr"
        default:
            return nil
        }
    }

    static func weaponIconTextureName(for weaponID: String) -> String? {
        switch weaponID {
        case batWeaponID:
            return "icons/bat"
        case blasterWeaponID:
            return "icons/blaster"
        case knifeFanWeaponID:
            return "icons/knf"
        case molotovWeaponID:
            return "icons/molotov"
        case nunchucksWeaponID:
            return "icons/nunch"
        case rpgWeaponID:
            return "icons/rpg"
        case taserWeaponID:
            return "icons/shock"
        case shotgunWeaponID:
            return "icons/shotgun"
        default:
            return nil
        }
    }

    static func hudWeaponTextureName(for weaponID: String) -> String? {
        weaponIconTextureName(for: weaponID)
    }

    static func passiveIconTextureName(for kind: UpgradeKind) -> String? {
        switch kind {
        case .purpleHeart, .vitality:
            return "icons/purpleheart"
        case .wings:
            return "icons/wings"
        case .energyDrink:
            return "icons/energydrink"
        case .area:
            return "icons/area"
        case .experienceGain:
            return "icons/xpmulti"
        case .armor:
            return "icons/armor"
        case .projectileCount:
            return "icons/projectilemulti"
        case .magnet:
            return "icons/magnet"
        case .healthCollectible:
            return "stuff/dnt"
        case .coinReward:
            return "stuff/coin"
        case .weaponDamage, .weaponSpeed, .weaponProjectiles, .weaponArea, .weaponPower, .taser, .shotgun, .blaster, .knifeFan, .molotov, .nunchucks, .rpg:
            return nil
        }
    }

    static func hudPassiveSymbol(for kind: UpgradeKind) -> String {
        switch kind {
        case .purpleHeart, .vitality:
            return "PH"
        case .wings:
            return "WG"
        case .energyDrink:
            return "ED"
        case .area:
            return "AR"
        case .experienceGain:
            return "XP"
        case .armor:
            return "AR"
        case .projectileCount:
            return "+1"
        case .magnet:
            return "MG"
        case .healthCollectible:
            return "HP"
        case .coinReward:
            return "$"
        case .weaponDamage:
            return "DM"
        case .weaponSpeed:
            return "SP"
        case .weaponProjectiles:
            return "CT"
        case .weaponArea:
            return "AR"
        case .weaponPower:
            return "PW"
        case .taser, .shotgun, .blaster, .knifeFan, .molotov, .nunchucks, .rpg:
            return "WP"
        }
    }
}
