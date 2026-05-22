//
//  pmTests.swift
//  pmTests
//
//  Created by User on 10/1/26.
//

import CoreGraphics
import SpriteKit
import Testing
@testable import pm

@MainActor
struct pmTests {
    @Test func spawnIntervalRampsDownButStaysBounded() async throws {
        #expect(GameRules.runDuration == 1800)
        #expect(GameBalance.enemySpawnInterval(at: 0) == 0.95)
        #expect(GameBalance.enemySpawnInterval(at: 900) < 0.95)
        #expect(abs(GameBalance.enemySpawnInterval(at: 1800) - 0.53) < 0.000_1)
        let early = GameBalance.spawnDirective(at: 10)
        let crawlerWave = GameBalance.spawnDirective(at: 190)
        let bruteWave = GameBalance.spawnDirective(at: 430)
        let spitterWave = GameBalance.spawnDirective(at: 1150)

        #expect(early.archetypeID == "drifter")
        #expect(early.count == 3)
        #expect(crawlerWave.archetypeID == "crawler")
        #expect(bruteWave.archetypeID == "brute")
        #expect(spitterWave.archetypeID == "spitter")
        #expect(crawlerWave.count > early.count)

        let earlyIDs = GameRules.enemySpawnWeights(at: 20).map { $0.archetypeID }
        let crawlerIDs = GameRules.enemySpawnWeights(at: 260).map { $0.archetypeID }
        let bruteIDs = GameRules.enemySpawnWeights(at: 520).map { $0.archetypeID }
        let sprinterIDs = GameRules.enemySpawnWeights(at: 760).map { $0.archetypeID }
        let splitterIDs = GameRules.enemySpawnWeights(at: 1000).map { $0.archetypeID }
        let spitterIDs = GameRules.enemySpawnWeights(at: 1240).map { $0.archetypeID }
        let lateWaveIDs = GameRules.enemySpawnWeights(at: 1480).map { $0.archetypeID }

        #expect(earlyIDs.count == 1)
        #expect(earlyIDs.first == "drifter")
        #expect(crawlerIDs.contains("crawler"))
        #expect(bruteIDs.contains("brute"))
        #expect(sprinterIDs.contains("sprinter"))
        #expect(splitterIDs.contains("splitter"))
        #expect(spitterIDs.contains("spitter"))
        #expect(!lateWaveIDs.contains("warden"))

        let lateWeights = GameRules.enemySpawnWeights(at: 1500).map { $0.archetypeID }
        let lateIDs = Set((0..<36).map { GameBalance.spawnDirective(at: 1500, sequence: $0).archetypeID })
        #expect(!lateWeights.contains("warden"))
        #expect(lateIDs.contains("drifter"))
        #expect(lateIDs.count > 2)
    }

    @Test func wardenEventsSpawnMiddleAndFinalWardens() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "icy_alleys"))
        let spawnSystem = SpawnSystem()

        scene.runState.elapsedTime = GameRules.runDuration * 0.5
        spawnSystem.update(scene: scene)

        let firstWarden = try #require(scene.worldState.enemies.first { $0.archetypeID == "warden" })
        #expect(firstWarden.experienceValue == 60)
        #expect(firstWarden.spriteNode.texture != nil)
        #expect(scene.runState.wardenEventIndex == 1)

        scene.runState.elapsedTime = GameRules.runDuration * 0.88
        spawnSystem.update(scene: scene)

        #expect(scene.worldState.enemies.filter { $0.archetypeID == "warden" }.count == 2)
        #expect(scene.runState.wardenEventIndex == 2)
    }

    @Test func enemyPreviewOnlyAppearsInDebugLabWithoutPhysics() async throws {
        let normalScene = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.defaultLevel)
        normalScene.buildHUD()
        #expect(normalScene.worldNode.childNode(withName: "debugEnemyPreview") == nil)

        let debugScene = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "debug_lab"))
        debugScene.buildHUD()
        let preview = try #require(debugScene.worldNode.childNode(withName: "debugEnemyPreview"))
        let enemies = preview.children.compactMap { $0 as? EnemyNode }

        #expect(debugScene.hudNode.childNode(withName: "debugEnemyPreview") == nil)
        #expect(preview.childNode(withName: "debugEnemyPreviewGrid") != nil)
        #expect(enemies.count == 27)
        #expect(preview.childNode(withName: "debugEnemyPreview:dark_streets:warden:1") != nil)
        #expect(preview.childNode(withName: "debugEnemyPreview:dark_streets:warden:2") != nil)
        #expect(enemies.allSatisfy { $0.physicsBody == nil })
        #expect(enemies.allSatisfy { $0.childNode(withName: "enemyHitboxDebug") == nil })
        #expect(enemies.allSatisfy {
            abs($0.spriteNode.size.width - $0.renderedVisualSize.width) < 0.001 &&
                abs($0.spriteNode.size.height - $0.renderedVisualSize.height) < 0.001
        })
    }

    @Test func shadeSwarmEventPhasesThroughScreenAndDespawns() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.runState.elapsedTime = scene.runState.nextShadeSwarmEventTime

        SpawnSystem().update(scene: scene)

        let swarm = scene.worldState.enemies.filter(\.isShadeSwarmMember)
        #expect(swarm.count == 24)
        #expect(swarm.allSatisfy { $0.archetypeID == "shade" })
        #expect(swarm.allSatisfy { hypot($0.shadeSwarmVelocity.dx, $0.shadeSwarmVelocity.dy) > 0 })
        #expect(scene.runState.nextShadeSwarmEventTime > scene.runState.elapsedTime)

        scene.updateEnemies(deltaTime: 10)

        #expect(scene.worldState.enemies.filter(\.isShadeSwarmMember).isEmpty)
    }

    @Test func levelCatalogUsesCurrentNamesAndIDs() async throws {
        #expect(LevelCatalog.levels[0].id == "dark_streets")
        #expect(LevelCatalog.levels[0].name == "Dark Streets")
        #expect(LevelCatalog.levels[1].id == "icy_alleys")
        #expect(LevelCatalog.levels[1].name == "Icy Alleys")
        #expect(LevelCatalog.levels[2].id == "hellish_landscapes")
        #expect(LevelCatalog.levels[2].name == "Hellish Landscapes")
    }

    @Test func debugLevelIsAvailableFromLevelCatalog() async throws {
        let debugLevel = LevelCatalog.level(withID: "debug_lab")

        #expect(debugLevel.isDebug)
        #expect(LevelCatalog.levels.contains { $0.isDebug })
        #expect(debugLevel.spawnIntervalMultiplier > 100)
    }

    @Test func debugCommandsTuneRuntimeState() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "debug_lab"))

        scene.buildHUD()
        scene.buildDebugControlsIfNeeded()
        scene.configureDebugRunIfNeeded()
        scene.performDebugAction("enemyAggroOff")
        scene.performDebugAction("passive:\(UpgradeKind.wings.rawValue)")
        scene.performDebugAction("enemy:warden")
        for _ in 0..<GameRules.maxUpgradeLevel {
            scene.performDebugAction("weapon:\(GameBalance.rpgWeaponID)")
        }
        scene.performDebugAction("openSpawnMenu")

        #expect(scene.runState.isPaused)
        #expect(scene.debugButtons["speedUp"] == nil)
        #expect(scene.debugButtons["attackUp"] == nil)
        #expect(scene.debugButtons["damageUp"] == nil)
        #expect(scene.debugButtons["xp"] == nil)
        #expect(scene.debugButtons["time"] == nil)
        #expect(scene.debugButtons["map"] == nil)
        #expect(scene.debugButtons["closeDebug"] != nil)
        #expect(scene.debugButtons["enemyAggroOn"] != nil)
        #expect(scene.debugButtons["enemyAggroOff"] != nil)
        #expect(scene.debugButtons["fullUpgrade"] == nil)
        #expect(scene.debugButtons["fullDeupgrade"] == nil)
        #expect(scene.debugButtons["openSpawnMenu"] != nil)
        #expect(scene.debugButtons["backToDebugMain"] != nil)
        #expect(scene.runState.debugSpawnMenuVisible)
        #expect(scene.debugButtons["openSpawnMenu"]?.isHidden == true)
        #expect(scene.debugButtons["spawnSelected"]?.isHidden == false)
        #expect(!scene.runState.debugEnemyAggroEnabled)
        #expect(scene.runState.debugSelectedEnemyID == "warden")
        #expect(scene.player.progression.unlockedWeaponIDs.contains(GameBalance.batWeaponID))
        #expect(scene.player.progression.movementSpeedLevel == 1)
        #expect(scene.player.progression.unlockedWeaponIDs.contains(GameBalance.rpgWeaponID))
        #expect(scene.player.progression.weaponUpgradeLevel(for: GameBalance.rpgWeaponID) == GameRules.maxUpgradeLevel)
        #expect(scene.player.progression.weaponDamageLevels[GameBalance.rpgWeaponID] == 3)
        #expect(scene.player.progression.weaponSpeedLevels[GameBalance.rpgWeaponID] == 3)
        #expect(scene.player.progression.weaponAreaLevels[GameBalance.rpgWeaponID] == 3)
        #expect(scene.player.progression.weaponProjectileLevels[GameBalance.rpgWeaponID] == 0)

        scene.performDebugAction("weapon:\(GameBalance.rpgWeaponID)")
        #expect(!scene.player.progression.unlockedWeaponIDs.contains(GameBalance.rpgWeaponID))

        scene.performDebugAction("backToDebugMain")
        #expect(!scene.runState.debugSpawnMenuVisible)
        #expect(scene.debugButtons["openSpawnMenu"]?.isHidden == false)
        #expect(scene.debugButtons["spawnSelected"]?.isHidden == true)
    }

    @Test func autoshooterFiresWithoutEnemies() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        let weapon = GameBalance.weapon(for: GameBalance.blasterWeaponID)

        scene.player.progression.unlockedWeaponIDs = [GameBalance.blasterWeaponID]
        scene.player.facingDirection = .west
        scene.runState.weaponAccumulators[GameBalance.blasterWeaponID] = weapon.cooldown(for: 1)
        scene.fireProjectileIfNeeded()

        #expect(scene.worldState.projectiles.count == 1)
        #expect(scene.worldState.projectiles[0].velocity.dx > 0)
        #expect(abs(scene.worldState.projectiles[0].velocity.dy) < 0.000_1)
    }

    @Test func pauseAndEndRunCommandsUpdateState() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))

        scene.showPauseOverlay()
        #expect(scene.runState.isPaused)

        scene.resumeRun()
        #expect(!scene.runState.isPaused)

        scene.showPauseOverlay()
        scene.endRunFromPause()
        #expect(!scene.runState.isPaused)
        #expect(scene.runState.isGameOver)
    }

    @Test func debugMenuPausesWhenShownAndRunsWhenHidden() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "debug_lab"))

        scene.configureDebugRunIfNeeded()
        #expect(!scene.runState.isDebugPanelHidden)
        #expect(scene.runState.isPaused)

        scene.performDebugAction("toggleDebugPanel")
        #expect(scene.runState.isDebugPanelHidden)
        #expect(!scene.runState.isPaused)

        scene.performDebugAction("toggleDebugPanel")
        #expect(!scene.runState.isDebugPanelHidden)
        #expect(scene.runState.isPaused)
    }

    @Test func playerDamageUpdatesVisualFeedback() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.buildPlayer()
        scene.player.health = scene.player.progression.maxHealth
        scene.updateHUD()

        #expect(scene.player.childNode(withName: "playerOutline") != nil)
        #expect(scene.player.childNode(withName: "playerOutline7") != nil)
        #expect(scene.player.healthBarFillNode.xScale == 1)
        #expect(scene.player.childNode(withName: "playerExperienceBarBackground") != nil)

        scene.playerDidTakeDamage(100)

        #expect(scene.player.healthBarFillNode.xScale < 1)
        #expect(scene.worldNode.children.contains { $0.name == "playerDamageParticles" })

        scene.healPlayer(999)
        #expect(abs(scene.player.healthBarFillNode.xScale - 1) < 0.000_1)
    }

    @Test func playerExperienceBarTracksCurrentLevelProgress() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.buildPlayer()
        scene.player.progression.experience = GameBalance.experienceRequired(for: scene.player.progression.level) / 2

        scene.updateHUD()

        #expect(scene.player.childNode(withName: "playerExperienceBarBackground") != nil)
        #expect(abs(scene.player.experienceBarFillNode.xScale - 0.4) < 0.001)
    }

    @Test func sprinterPausesThenCharges() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        let sprinter = GameNodeFactory.makeEnemy(archetype: GameBalance.archetype(for: "sprinter"), elapsedTime: 0, position: CGPoint(x: -180, y: 0))
        scene.worldState.enemies.append(sprinter)
        scene.enemyLayer.addChild(sprinter)

        scene.updateEnemies(deltaTime: 0.1)
        #expect(!sprinter.isCharging)

        scene.updateEnemies(deltaTime: 0.7)
        #expect(sprinter.isCharging)
        scene.updateEnemies(deltaTime: 0.1)
        #expect(sprinter.position.x > -180)
    }

    @Test func splitterDiesIntoTwoSmallEnemies() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        let splitter = GameNodeFactory.makeEnemy(archetype: GameBalance.archetype(for: "splitter"), elapsedTime: 0, position: .zero)
        scene.worldState.enemies.append(splitter)
        scene.enemyLayer.addChild(splitter)

        scene.damageEnemy(splitter, amount: 999)

        #expect(scene.worldState.enemies.count == 2)
        #expect(scene.worldState.enemies.allSatisfy { $0.archetypeID == "shade" })
    }

    @Test func enemyHitboxesUseVisualSizeAndDebugOverlay() async throws {
        let debugScene = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "debug_lab"))
        let splitter = GameNodeFactory.makeEnemy(archetype: GameBalance.archetype(for: "splitter"), elapsedTime: 0, position: .zero)
        let crawler = GameNodeFactory.makeEnemy(archetype: GameBalance.archetype(for: "crawler"), elapsedTime: 0, position: .zero)
        let warden = GameNodeFactory.makeEnemy(archetype: GameBalance.archetype(for: "warden"), elapsedTime: 0, position: .zero)
        let oldSplitterContactRadius = GameBalance.archetype(for: "splitter").radius * 0.52
        let oldCrawlerContactRadius = GameBalance.archetype(for: "crawler").radius * 0.52

        #expect(splitter.contactRadius > oldSplitterContactRadius)
        #expect(crawler.contactRadius > oldCrawlerContactRadius)
        #expect(warden.contactRadius > GameBalance.archetype(for: "warden").radius)
        #expect(splitter.physicsBody?.collisionBitMask == GameScene.PhysicsCategory.player | GameScene.PhysicsCategory.enemy)
        #expect((splitter.physicsBody?.collisionBitMask ?? 0) & GameScene.PhysicsCategory.enemy != 0)
        #expect(GameNodeFactory.makePlayerPhysicsBody().collisionBitMask & GameScene.PhysicsCategory.enemy != 0)

        SpawnSystem().spawnEnemy(of: GameBalance.archetype(for: "splitter"), at: .zero, in: debugScene)

        let spawned = try #require(debugScene.worldState.enemies.first)
        #expect(spawned.childNode(withName: "enemyHitboxDebug") != nil)
    }

    @Test func killCountTracksEnemyDeathsForCurrentRun() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.buildHUD()
        let enemy = GameNodeFactory.makeEnemy(archetype: GameBalance.archetype(for: "drifter"), elapsedTime: 0, position: .zero)
        scene.worldState.enemies.append(enemy)
        scene.enemyLayer.addChild(enemy)

        scene.damageEnemy(enemy, amount: 999)

        #expect(scene.runState.killCount == 1)
        #expect(scene.killCounterValueLabel.text == "1")

        scene.runState.resetForNewRun()
        #expect(scene.runState.killCount == 0)
    }

    @Test func everyFortiethKillDropsCollectibleCoin() async throws {
        CoinBank.resetForTesting()
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.buildHUD()
        let archetype = GameBalance.archetype(for: "drifter")

        for index in 0..<40 {
            let enemy = GameNodeFactory.makeEnemy(archetype: archetype, elapsedTime: 0, position: CGPoint(x: index, y: 0))
            scene.worldState.enemies.append(enemy)
            scene.enemyLayer.addChild(enemy)
            scene.damageEnemy(enemy, amount: 999)
        }

        let coin = try #require(scene.worldState.coinPickups.first)
        #expect(scene.runState.killCount == 40)
        #expect(scene.runState.coinCount == 0)
        #expect(scene.killCounterValueLabel.text == "40")
        #expect(coin.childNode(withName: "coinPickupSprite") != nil)

        CombatSystem().collectCoinPickup(coin, in: scene)

        #expect(scene.runState.coinCount == 1)
        #expect(CoinBank.totalCoins == 1)
        #expect(scene.coinCounterValueLabel.text == "1")
        #expect(scene.worldState.coinPickups.isEmpty)
    }

    @Test func spitterKeepsRangeAndShootsProjectiles() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        let spitter = GameNodeFactory.makeEnemy(archetype: GameBalance.archetype(for: "spitter"), elapsedTime: 0, position: CGPoint(x: 360, y: 0))
        scene.worldState.enemies.append(spitter)
        scene.enemyLayer.addChild(spitter)

        scene.updateEnemies(deltaTime: 1.5)

        #expect(scene.worldState.projectiles.count == 1)
        #expect(scene.worldState.projectiles[0].isEnemyProjectile)
        #expect(scene.worldState.projectiles[0].velocity.dx < 0)
    }

    @Test func contentDefinesExpandedEnemyRoster() async throws {
        let enemyIDs = Set(GameBalance.enemyArchetypes.map(\.id))

        #expect(enemyIDs.isSuperset(of: ["crawler", "sprinter", "splitter", "spitter", "warden"]))
        #expect(GameBalance.archetype(for: "warden").experienceValue == 60)
        #expect(GameBalance.weapon(for: GameBalance.batWeaponID).projectileRadius == 84)
        #expect(GameBalance.weapon(for: GameBalance.taserWeaponID).projectileRadius == 62)
        #expect(GameBalance.archetype(for: "sprinter").baseSpeed > GameBalance.archetype(for: "drifter").baseSpeed)
    }

    @Test func enemyHealthTuningKeepsBasicEnemiesLightAndWardenTanky() async throws {
        #expect(GameBalance.archetype(for: "drifter").baseHealth == 1)
        #expect(GameBalance.archetype(for: "shade").baseHealth == 1)
        #expect(GameBalance.archetype(for: "crawler").baseHealth == 8)
        #expect(GameBalance.archetype(for: "brute").baseHealth == 14)
        #expect(GameBalance.archetype(for: "sprinter").baseHealth == 6)
        #expect(GameBalance.archetype(for: "splitter").baseHealth == 10)
        #expect(GameBalance.archetype(for: "spitter").baseHealth == 8)
        #expect(GameBalance.archetype(for: "warden").baseHealth == 240)
        #expect(GameBalance.archetype(for: "warden").health(at: 60) == 320)
    }

    @Test func progressionCurvesRewardLeveling() async throws {
        let starterWeapon = GameBalance.weapon(for: GameBalance.batWeaponID)
        #expect(GameBalance.experienceRequired(for: 1) == 5)
        #expect(GameBalance.experienceRequired(for: 5) == 33)
        #expect(starterWeapon.damage(for: 1) == 2)
        #expect(starterWeapon.damage(for: 4) == 5)
        #expect(starterWeapon.pattern == .bat)
        #expect(abs(starterWeapon.cooldown(for: 10) - 0.618) < 0.000_1)
    }

    @Test func upgradeChoicesOfferThreeRandomEligibleOptions() async throws {
        let choices = GameBalance.upgradeChoices(for: PlayerProgression(level: 2))

        #expect(choices.count == 3)
        #expect(Set(choices.map(\.kind)).count == choices.count)
        #expect(choices.allSatisfy { $0.kind != .healthCollectible && $0.kind != .coinReward })
    }

    @Test func weaponUpgradeChoicesUseNineTotalLevelsAcrossTraitGroups() async throws {
        var progression = PlayerProgression()
        progression.maxHealthLevel = GameRules.maxUpgradeLevel
        progression.movementSpeedLevel = GameRules.maxUpgradeLevel
        progression.attackSpeedLevel = GameRules.maxUpgradeLevel
        progression.projectileCountLevel = GameRules.maxUpgradeLevel
        progression.areaLevel = GameRules.maxUpgradeLevel
        progression.experienceGainLevel = GameRules.maxUpgradeLevel
        progression.armorLevel = GameRules.maxUpgradeLevel
        progression.magnetLevel = GameRules.maxUpgradeLevel
        progression.unlockedWeaponIDs = GameBalance.weaponDefinitions.map(\.id)

        for weaponID in progression.unlockedWeaponIDs where weaponID != GameBalance.batWeaponID {
            progression.weaponDamageLevels[weaponID] = 3
            progression.weaponSpeedLevels[weaponID] = 3
            progression.weaponAreaLevels[weaponID] = 3
        }
        progression.weaponDamageLevels[GameBalance.batWeaponID] = 8

        let choices = GameBalance.upgradeChoices(for: progression)

        #expect(progression.weaponUpgradeLevel(for: GameBalance.batWeaponID) == 8)
        #expect(Set(choices.map(\.kind)) == Set([.weaponDamage, .weaponSpeed, .weaponArea]))
        #expect(choices.allSatisfy { $0.weaponID == GameBalance.batWeaponID })
    }

    @Test func passiveEffectsCanUpgradeNineTinyLevels() async throws {
        var progression = PlayerProgression()
        for _ in 0..<GameRules.maxUpgradeLevel {
            progression.apply(UpgradeDefinition(kind: .energyDrink, name: "Energy Drink", description: ""))
            progression.apply(UpgradeDefinition(kind: .area, name: "Area", description: ""))
        }

        #expect(progression.attackSpeedLevel == GameRules.maxUpgradeLevel)
        #expect(progression.areaLevel == GameRules.maxUpgradeLevel)
        #expect(abs(progression.globalAttackSpeedMultiplier - 1.135) < 0.000_1)
        #expect(abs(progression.areaMultiplier - 1.162) < 0.000_1)
    }

    @Test func projectileCountAddsOneProjectileEveryLevel() async throws {
        var progression = PlayerProgression()
        for expectedBonus in 1...GameRules.maxUpgradeLevel {
            progression.apply(UpgradeDefinition(kind: .projectileCount, name: "Extra Projectiles", description: ""))
            #expect(progression.projectileBonus(for: GameBalance.batWeaponID) == expectedBonus)
        }
    }

    @Test func batExtraStrikesAlternateFrontAndBackOnly() async throws {
        let targeting = WeaponTargeting()
        let baseDirection = CGVector(dx: 1, dy: 0)
        let directions = (0..<5).map { targeting.batDirection(for: $0, baseDirection: baseDirection) }
        let roundedDirections = Set(directions.map { "\(Int(round($0.dx * 1000))):\(Int(round($0.dy * 1000)))" })

        #expect(roundedDirections.count == 2)
        #expect(abs(directions[0].dx - 1) < 0.000_1)
        #expect(abs(directions[1].dx + 1) < 0.000_1)
        #expect(abs(directions[2].dx - 1) < 0.000_1)
        #expect(abs(directions[3].dx + 1) < 0.000_1)
        #expect(abs(directions[4].dx - 1) < 0.000_1)
    }

    @Test func batAttackRangeStartsAtOldMaxAndScalesLargely() async throws {
        let weapon = GameBalance.weapon(for: GameBalance.batWeaponID)
        let weaponSystem = WeaponSystem()
        var progression = PlayerProgression()
        let oldMaxRange = weapon.projectileRadius * (1 + CGFloat(GameRules.maxUpgradeLevel) * 0.035)

        #expect(abs(weaponSystem.batAttackRange(for: weapon, progression: progression) - oldMaxRange) < 0.000_1)

        progression.weaponAreaLevels[GameBalance.batWeaponID] = 3
        let upgradedRange = weaponSystem.batAttackRange(for: weapon, progression: progression)

        #expect(upgradedRange > oldMaxRange * 1.35)
    }

    @Test func progressionAppliesUpgradeEffects() async throws {
        var progression = PlayerProgression()

        progression.apply(UpgradeDefinition(kind: .purpleHeart, name: "Purple Heart", description: ""))
        progression.apply(UpgradeDefinition(kind: .wings, name: "Wings", description: ""))
        progression.apply(UpgradeDefinition(kind: .energyDrink, name: "Energy Drink", description: ""))
        progression.apply(UpgradeDefinition(kind: .projectileCount, name: "Extra Projectiles", description: ""))
        progression.apply(UpgradeDefinition(kind: .area, name: "Area", description: ""))
        progression.apply(UpgradeDefinition(kind: .experienceGain, name: "XP Gain", description: ""))
        progression.apply(UpgradeDefinition(kind: .armor, name: "Armor", description: ""))
        progression.apply(UpgradeDefinition(kind: .magnet, name: "Magnet", description: ""))
        progression.apply(UpgradeDefinition(kind: .weaponDamage, name: "Bat Damage", description: "", weaponID: GameBalance.batWeaponID))
        progression.apply(UpgradeDefinition(kind: .weaponSpeed, name: "Bat Speed", description: "", weaponID: GameBalance.batWeaponID))
        progression.apply(UpgradeDefinition(kind: .weaponArea, name: "Bat Area", description: "", weaponID: GameBalance.batWeaponID))

        #expect(progression.maxHealthLevel == 1)
        #expect(progression.movementSpeedLevel == 1)
        #expect(progression.attackSpeedLevel == 1)
        #expect(progression.projectileCountLevel == 1)
        #expect(progression.areaLevel == 1)
        #expect(progression.experienceGainLevel == 1)
        #expect(progression.armorLevel == 1)
        #expect(progression.magnetLevel == 1)
        #expect(progression.maxHealth == 520)
        #expect(progression.movementSpeedMultiplier > 1)
        #expect(progression.areaMultiplier > 1)
        #expect(progression.areaMultiplier(for: GameBalance.batWeaponID) > progression.areaMultiplier)
        #expect(progression.experienceGainMultiplier > 1)
        #expect(progression.armorDamageMultiplier < 1)
        #expect(progression.damage(for: GameBalance.weapon(for: GameBalance.batWeaponID)) == 3)
        #expect(progression.cooldown(for: GameBalance.weapon(for: GameBalance.batWeaponID)) < GameBalance.weapon(for: GameBalance.batWeaponID).baseCooldown)
        #expect(progression.projectileBonus(for: GameBalance.batWeaponID) == 1)
        #expect(progression.acquiredUpgradeCount == 11)
    }

    @Test func experienceAwardsMultipleLevelsAndCarriesRemainder() async throws {
        var progression = PlayerProgression()

        let levelUps = progression.awardExperience(15)

        #expect(progression.level == 3)
        #expect(progression.experience == 1)
        #expect(levelUps == 2)
        #expect(progression.acquiredUpgradeCount == 0)
        #expect(progression.attackSpeedLevel == 0)
    }

    @Test func experienceBelowThresholdDoesNotLevelUp() async throws {
        var progression = PlayerProgression()

        let levelUps = progression.awardExperience(4)

        #expect(progression.level == 1)
        #expect(progression.experience == 4)
        #expect(levelUps == 0)
    }

    @Test func armorPassiveReducesIncomingDamage() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.buildPlayer()
        scene.player.health = 100
        scene.player.progression.armorLevel = 2

        scene.playerDidTakeDamage(50)

        #expect(scene.player.health == 52)
    }

    @Test func experienceGainPassiveSpeedsLeveling() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.player.progression.experienceGainLevel = 1

        scene.gainExperience(13)

        #expect(scene.player.progression.level == 2)
        #expect(scene.player.progression.experience == 8)
    }

    @Test func areaPassiveScalesPlayerProjectileRadius() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.player.progression.areaLevel = 2
        let weapon = GameBalance.weapon(for: GameBalance.blasterWeaponID)

        ProjectileFactory().spawnPlayerProjectile(for: weapon, velocity: CGVector(dx: 100, dy: 0), in: scene)

        let projectile = try #require(scene.worldState.projectiles.first)
        let sprite = try #require(projectile.childNode(withName: "projectileSprite") as? SKSpriteNode)
        #expect(abs(sprite.size.width - weapon.projectileRadius * scene.player.progression.areaMultiplier * 4) < 0.000_1)
    }

    @Test func firstLevelUpShowsUpgradeMenuImmediately() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))

        scene.gainExperience(GameBalance.experienceRequired(for: 1))

        #expect(scene.worldState.upgradeChest == nil)
        #expect(scene.runState.pendingUpgradeSelectionCount == 1)
        #expect(scene.runState.isUpgradeSelectionPresented)
        #expect(!scene.runState.currentUpgradeChoices.isEmpty)
    }

    @Test func everyFifthUpgradeSpawnsChestBeforeUpgradeMenu() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.player.progression.apply(UpgradeDefinition(kind: .purpleHeart, name: "Purple Heart", description: ""))
        scene.player.progression.apply(UpgradeDefinition(kind: .wings, name: "Wings", description: ""))
        scene.player.progression.apply(UpgradeDefinition(kind: .energyDrink, name: "Energy Drink", description: ""))
        scene.player.progression.apply(UpgradeDefinition(kind: .projectileCount, name: "Extra Projectiles", description: ""))
        scene.gainExperience(GameBalance.experienceRequired(for: 1))
        let chest = try #require(scene.worldState.upgradeChest)

        #expect(chest.parent === scene.pickupLayer)
        #expect(!scene.runState.isUpgradeSelectionPresented)
        #expect(!scene.mapState.isPointBlocked(chest.position, radius: 44))

        scene.collectUpgradeChest(chest)

        #expect(scene.worldState.upgradeChest == nil)
        #expect(scene.runState.isUpgradeSelectionPresented)
        #expect(!scene.runState.currentUpgradeChoices.isEmpty)
    }

    @Test func levelsBuildTheirOwnTileFloors() async throws {
        let firstLevel = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.defaultLevel)
        firstLevel.buildArena()
        let firstRoot = try #require(firstLevel.arenaLayer.childNode(withName: "levelFloorChunks"))
        #expect(firstRoot.children.contains { $0.name == "levelOneFloor" })
        #expect(firstRoot.children.count == 25)
        #expect(firstRoot.zPosition == 0)
        #expect(firstRoot.children.allSatisfy { $0.zPosition > -11 })

        let secondLevel = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "icy_alleys"))
        secondLevel.buildArena()
        let secondRoot = try #require(secondLevel.arenaLayer.childNode(withName: "levelFloorChunks"))
        #expect(secondRoot.children.contains { $0.name == "levelTwoFloor" })
        #expect(secondRoot.children.contains { $0.name == "levelTwoFloorOverlay" })

        let thirdLevel = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "hellish_landscapes"))
        thirdLevel.buildArena()
        let thirdRoot = try #require(thirdLevel.arenaLayer.childNode(withName: "levelFloorChunks"))
        #expect(thirdRoot.children.contains { $0.name == "levelThreeFloor" })
        #expect(thirdRoot.children.contains { $0.name == "levelThreeFloorOverlay" })
    }

    @Test func balanceGuardsCooldownFloorAndConfiguredLookups() async throws {
        let highLevelBatCooldown = GameBalance.weapon(for: GameBalance.batWeaponID).cooldown(for: 30)
        #expect(abs(highLevelBatCooldown - 0.258) < 0.000_1)
        #expect(highLevelBatCooldown > 0.18)
        #expect(GameBalance.archetype(for: "drifter").id == "drifter")
        #expect(GameBalance.weapon(for: GameBalance.shotgunWeaponID).pattern == .shotgun)
        #expect(GameBalance.weapon(for: GameBalance.blasterWeaponID).pattern == .single)
        #expect(GameBalance.weapon(for: GameBalance.knifeFanWeaponID).pattern == .knifeFan)
        #expect(GameBalance.weapon(for: GameBalance.molotovWeaponID).pattern == .molotov)
        #expect(GameBalance.weapon(for: GameBalance.nunchucksWeaponID).pattern == .nunchucks)
        #expect(GameBalance.weapon(for: GameBalance.rpgWeaponID).pattern == .single)
    }

    @Test func configuredTexturesBackProjectileAndExperienceNodes() async throws {
        #expect(GameBalance.projectileTextureName(for: GameBalance.knifeFanWeaponID) == "stuff/knifpr")
        #expect(GameBalance.projectileTextureName(for: GameBalance.blasterWeaponID) == "stuff/blstrpr")
        #expect(GameBalance.projectileTextureName(for: GameBalance.rpgWeaponID) == "stuff/rpgpr")
        #expect(GameBalance.projectileTextureName(for: GameBalance.shotgunWeaponID) == "stuff/shgnpr")

        let projectile = GameNodeFactory.makeProjectile(
            weapon: GameBalance.weapon(for: GameBalance.blasterWeaponID),
            damage: 1,
            position: .zero,
            velocity: .zero
        )
        let pickup = GameNodeFactory.makeExperiencePickup(value: 1, position: .zero)
        let pickupSprite = try #require(pickup.childNode(withName: "experiencePickupSprite") as? SKSpriteNode)

        #expect(projectile.childNode(withName: "projectileSprite") != nil)
        #expect(pickupSprite.size == CGSize(width: 22, height: 22))

        let enemyProjectile = GameNodeFactory.makeEnemyProjectile(position: .zero, velocity: .zero, damage: 1)
        let enemyProjectileSprite = try #require(enemyProjectile.childNode(withName: "enemyProjectileSprite") as? SKSpriteNode)
        #expect(enemyProjectileSprite.size == CGSize(width: 16, height: 16))
    }

    @Test func weaponEffectsUsePreparedAttackSprites() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.player.facingDirection = .east

        scene.fireProjectiles(for: GameBalance.weapon(for: GameBalance.batWeaponID), at: nil)
        scene.fireProjectiles(for: GameBalance.weapon(for: GameBalance.taserWeaponID), at: nil)
        scene.fireProjectiles(for: GameBalance.weapon(for: GameBalance.nunchucksWeaponID), at: nil)
        WeaponEffects().showMolotovImpact(at: .zero, radius: 58, duration: 0.45, in: scene)

        let batTrace = try #require(scene.worldNode.childNode(withName: "batSwingTrace") as? SKSpriteNode)
        #expect(scene.worldNode.children.contains { $0 is SKShapeNode && $0.name != "batSwingTrace" } == false)
        let taserImpact = try #require(scene.worldNode.childNode(withName: "taserImpact") as? SKSpriteNode)
        let nunchucksImpact = try #require(scene.worldNode.childNode(withName: "nunchucksImpact") as? SKSpriteNode)
        let molotovImpact = try #require(scene.worldNode.childNode(withName: "molotovImpact") as? SKSpriteNode)

        #expect(abs(batTrace.size.width - 110.46) < 0.001)
        #expect(batTrace.size.height == 64)
        #expect(taserImpact.size == CGSize(width: 124, height: 124))
        #expect(nunchucksImpact.size == CGSize(width: 48, height: 48))
        #expect(molotovImpact.size == CGSize(width: 116, height: 116))
    }

    @Test func directionalProjectileSpritesPointAwayFromPlayer() async throws {
        let knife = GameNodeFactory.makeProjectile(
            weapon: GameBalance.weapon(for: GameBalance.knifeFanWeaponID),
            damage: 1,
            position: .zero,
            velocity: CGVector(dx: 100, dy: 0)
        )
        let rpg = GameNodeFactory.makeProjectile(
            weapon: GameBalance.weapon(for: GameBalance.rpgWeaponID),
            damage: 1,
            position: .zero,
            velocity: CGVector(dx: 0, dy: -100)
        )
        let blaster = GameNodeFactory.makeProjectile(
            weapon: GameBalance.weapon(for: GameBalance.blasterWeaponID),
            damage: 1,
            position: .zero,
            velocity: CGVector(dx: 100, dy: 0)
        )

        let knifeSprite = try #require(knife.childNode(withName: "projectileSprite") as? SKSpriteNode)
        let rpgSprite = try #require(rpg.childNode(withName: "projectileSprite") as? SKSpriteNode)
        let blasterSprite = try #require(blaster.childNode(withName: "projectileSprite") as? SKSpriteNode)

        #expect(abs(knifeSprite.zRotation + (.pi / 2)) < 0.000_1)
        #expect(abs(rpgSprite.zRotation + .pi) < 0.000_1)
        #expect(blasterSprite.zRotation == 0)
    }

    @Test func hudLoadoutTracksActiveWeaponsAndPassives() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.buildHUD()
        scene.player.progression.apply(UpgradeDefinition(kind: .blaster, name: "Blaster", description: ""))
        scene.player.progression.apply(UpgradeDefinition(kind: .purpleHeart, name: "Purple Heart", description: ""))
        scene.player.progression.apply(UpgradeDefinition(kind: .energyDrink, name: "Energy Drink", description: ""))

        scene.updateHUD()

        #expect(scene.runState.activeLoadout.weaponIDs == [GameBalance.batWeaponID, GameBalance.blasterWeaponID])
        #expect(scene.runState.activeLoadout.passiveKinds == [.purpleHeart, .energyDrink])
        #expect(scene.weaponSlotNodes[1].childNode(withName: "slotIcon") != nil)
        #expect(scene.statusSlotNodes[0].childNode(withName: "slotIcon") != nil)
        #expect(GameBalance.weaponIconTextureName(for: GameBalance.taserWeaponID) == "icons/shock")
        #expect(GameBalance.weaponIconTextureName(for: GameBalance.nunchucksWeaponID) == "icons/nunch")
        #expect(GameBalance.weaponIconTextureName(for: GameBalance.molotovWeaponID) == "icons/molotov")
    }

    @Test func upgradeSelectionShowsLeftSideUpgradeIcons() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.buildOverlay()
        let choice = UpgradeDefinition(kind: .taser, name: "Taser", description: "Unlocks Taser", weaponID: GameBalance.taserWeaponID)

        scene.showUpgradeSelection([choice])

        #expect(scene.upgradeOptionIconNodes[0].parent === scene.upgradeOptionPanels[0])
        #expect(!scene.upgradeOptionIconNodes[0].isHidden)
        #expect(scene.upgradeOptionLabels[0].horizontalAlignmentMode == .left)
    }

    @Test func weaponUnlockUpgradesAddWeapons() async throws {
        var progression = PlayerProgression()

        progression.apply(UpgradeDefinition(kind: .shotgun, name: "Shotgun", description: ""))
        progression.apply(UpgradeDefinition(kind: .blaster, name: "Blaster", description: ""))
        progression.apply(UpgradeDefinition(kind: .knifeFan, name: "Knife Fan", description: ""))
        progression.apply(UpgradeDefinition(kind: .molotov, name: "Molotov", description: ""))
        progression.apply(UpgradeDefinition(kind: .nunchucks, name: "Nunchucks", description: ""))
        progression.apply(UpgradeDefinition(kind: .rpg, name: "RPG", description: ""))

        #expect(progression.unlockedWeaponIDs.contains(GameBalance.shotgunWeaponID))
        #expect(progression.unlockedWeaponIDs.contains(GameBalance.blasterWeaponID))
        #expect(progression.unlockedWeaponIDs.contains(GameBalance.knifeFanWeaponID))
        #expect(progression.unlockedWeaponIDs.contains(GameBalance.molotovWeaponID))
        #expect(progression.unlockedWeaponIDs.contains(GameBalance.nunchucksWeaponID))
        #expect(progression.unlockedWeaponIDs.contains(GameBalance.rpgWeaponID))
    }

    @Test func simpleProjectileWeaponIsSeparateFromRPG() async throws {
        let blaster = GameBalance.weapon(for: GameBalance.blasterWeaponID)
        let rpg = GameBalance.weapon(for: GameBalance.rpgWeaponID)

        #expect(blaster.pattern == .single)
        #expect(rpg.pattern == .single)
        #expect(blaster.projectileSpeed > rpg.projectileSpeed)
        #expect(blaster.baseCooldown < rpg.baseCooldown)
    }

    @Test func upgradeChoicesHideUnlockedWeapons() async throws {
        var progression = PlayerProgression()
        progression.level = 5
        progression.maxHealthLevel = GameRules.maxUpgradeLevel
        progression.movementSpeedLevel = GameRules.maxUpgradeLevel
        progression.attackSpeedLevel = GameRules.maxUpgradeLevel
        progression.areaLevel = GameRules.maxUpgradeLevel
        progression.experienceGainLevel = GameRules.maxUpgradeLevel
        progression.armorLevel = GameRules.maxUpgradeLevel
        progression.projectileCountLevel = GameRules.maxUpgradeLevel
        let freshChoices = GameBalance.upgradeChoices(for: progression)

        let unlockChoice = try #require(freshChoices.first { GameRules.isWeaponUnlock($0.kind) })
        let unlockedWeaponID = try #require(GameBalance.weaponID(unlockedBy: unlockChoice.kind))
        progression.apply(unlockChoice)
        let postUnlockChoices = GameBalance.upgradeChoices(for: progression)

        #expect(progression.unlockedWeaponIDs.contains(unlockedWeaponID))
        #expect(!postUnlockChoices.contains(where: { $0.kind == unlockChoice.kind }))

        progression.maxHealthLevel = GameRules.maxUpgradeLevel
        progression.movementSpeedLevel = GameRules.maxUpgradeLevel
        progression.attackSpeedLevel = GameRules.maxUpgradeLevel
        progression.areaLevel = GameRules.maxUpgradeLevel
        progression.experienceGainLevel = GameRules.maxUpgradeLevel
        progression.projectileCountLevel = GameRules.maxUpgradeLevel
        progression.unlockedWeaponIDs = GameBalance.weaponDefinitions.map(\.id)
        let statChoices = GameBalance.upgradeChoices(for: progression)
        #expect(statChoices.contains(where: { [.weaponDamage, .weaponSpeed, .weaponArea].contains($0.kind) }))
    }

    @Test func dominantDirectionStaysStableForNearDiagonalInput() async throws {
        let scene = GameScene(size: CGSize(width: 800, height: 600))

        #expect(scene.dominantDirection(for: CGVector(dx: 0.55, dy: 0.51), current: .south) == .south)
        #expect(scene.dominantDirection(for: CGVector(dx: 0.9, dy: 0.2), current: .south) == .east)
        #expect(scene.dominantDirection(for: CGVector(dx: -0.1, dy: -0.8), current: .east) == .south)
    }

    @Test func mapGenerationIsDeterministicForSeed() async throws {
        let first = MapGenerator.generate(obstacleCount: 12, seed: 42)
        let second = MapGenerator.generate(obstacleCount: 12, seed: 42)

        #expect(first.obstacles == second.obstacles)
    }

    @Test func mapGenerationKeepsPlayerStartClear() async throws {
        let map = MapGenerator.generate(obstacleCount: 30, playerSafeRadius: 320, seed: 7)

        #expect(!map.isPointBlocked(.zero, radius: GameBalance.playerRadius))
        #expect(map.obstacles.allSatisfy { !map.isInsidePlayerSafeZone($0.center, radius: max($0.frame.width, $0.frame.height) / 2) })
    }

    @Test func mapGenerationProducesExpectedObstacleCount() async throws {
        let map = MapGenerator.generate(obstacleCount: 24, seed: 99)

        #expect(map.obstacles.count == 24)
    }

    @Test func mapGenerationAddsSparseHealingCaches() async throws {
        let map = MapGenerator.generate(obstacleCount: 36, seed: 99)
        let healingCaches = map.obstacles.filter { $0.kind == .healingCache }

        #expect(healingCaches.count == 7)
        #expect(healingCaches.filter { !$0.isDestructible }.isEmpty)
    }

    @Test func enemyPhysicsPushCorrectionRestoresLastSafePosition() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.mapState = MapState(
            arenaSize: CGSize(width: 900, height: 700),
            playerSafeRadius: 0,
            obstacles: [
                ObstacleDefinition(
                    id: 0,
                    kind: .stone,
                    frame: CGRect(x: -90, y: -90, width: 180, height: 180)
                )
            ]
        )
        scene.buildMapObstacles()
        let enemy = GameNodeFactory.makeEnemy(archetype: GameBalance.archetype(for: "drifter"), elapsedTime: 0, position: .zero)
        let lastSafePosition = CGPoint(x: 260, y: 0)
        scene.worldState.enemies.append(enemy)
        scene.enemyLayer.addChild(enemy)
        scene.lastSafeEnemyPositions[ObjectIdentifier(enemy)] = lastSafePosition

        scene.keepEnemiesInsideCurrentMap()

        #expect(enemy.position == lastSafePosition)
    }

    @Test func levelsUseTheirOwnObstacleTileTextures() async throws {
        let firstLevel = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.defaultLevel)
        firstLevel.buildMapObstacles()
        let firstObstacle = try #require(firstLevel.worldState.obstacles.first)
        #expect(firstObstacle.childNode(withName: "obstacleTiles") != nil)

        let secondLevel = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "icy_alleys"))
        secondLevel.buildMapObstacles()
        let secondObstacle = try #require(secondLevel.worldState.obstacles.first)
        #expect(secondObstacle.childNode(withName: "obstacleTiles") != nil)

        let thirdLevel = GameScene(size: CGSize(width: 900, height: 700), level: LevelCatalog.level(withID: "hellish_landscapes"))
        thirdLevel.buildMapObstacles()
        let thirdObstacle = try #require(thirdLevel.worldState.obstacles.first)
        #expect(thirdObstacle.childNode(withName: "obstacleTiles") != nil)
    }

    @Test func healingCacheBreaksIntoHealingPickup() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.buildMapObstacles()
        let cache = try #require(scene.worldState.obstacles.first { $0.dropsHealing })
        let cachePosition = cache.position

        let cacheSprite = try #require(cache.childNode(withName: "healingCacheSprite") as? SKSpriteNode)
        #expect(abs(cacheSprite.size.width - cache.definition.frame.width * 0.8) < 0.000_1)
        #expect(abs(cacheSprite.size.height - cache.definition.frame.height * 0.8) < 0.000_1)
        #expect(!scene.isPointBlockedByCurrentMap(cachePosition, radius: 1))
        #expect(cache.physicsBody?.categoryBitMask == GameScene.PhysicsCategory.healingCache)
        #expect(cache.physicsBody?.collisionBitMask == 0)
        scene.damageObstacle(cache, amount: 1)

        #expect(cache.parent == nil)
        #expect(scene.worldState.healingPickups.count == 1)
        #expect(scene.worldState.healingPickups[0].position == cachePosition)
        #expect(scene.worldState.healingPickups[0].childNode(withName: "healingPickupSprite") != nil)
        #expect(!scene.isPointBlockedByCurrentMap(cachePosition, radius: 1))
    }

    @Test func nonProjectileWeaponsCanBreakHealingCaches() async throws {
        let weaponCases: [(String, CGPoint, PlayerDirection)] = [
            (GameBalance.batWeaponID, CGPoint(x: 70, y: 0), .east),
            (GameBalance.taserWeaponID, CGPoint(x: 60, y: 0), .east),
            (GameBalance.nunchucksWeaponID, CGPoint(x: cos(1.15) * 92, y: sin(1.15) * 92), .east)
        ]

        for weaponCase in weaponCases {
            let scene = GameScene(size: CGSize(width: 900, height: 700))
            scene.player.facingDirection = weaponCase.2
            let definition = ObstacleDefinition(
                id: 100,
                kind: .healingCache,
                frame: CGRect(x: weaponCase.1.x - 24, y: weaponCase.1.y - 24, width: 48, height: 48)
            )
            let cache = GameNodeFactory.makeObstacle(definition: definition)
            scene.worldState.obstacles.append(cache)
            scene.obstacleLayer.addChild(cache)

            scene.fireProjectiles(for: GameBalance.weapon(for: weaponCase.0), at: nil)

            #expect(cache.parent == nil)
            #expect(scene.worldState.healingPickups.count == 1)
        }
    }

    @Test func molotovThrowsVisibleBottleBeforeImpact() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.player.facingDirection = .east

        scene.fireProjectiles(for: GameBalance.weapon(for: GameBalance.molotovWeaponID), at: nil)

        #expect(scene.worldNode.childNode(withName: "molotovThrow") != nil)
    }

    @Test func healingPickupRestoresHealthWithoutOverhealing() async throws {
        let scene = GameScene(size: CGSize(width: 900, height: 700))
        scene.player.health = 50

        scene.healPlayer(GameBalance.healingPickupValue)
        #expect(scene.player.health == 68)

        scene.healPlayer(999)
        #expect(scene.player.health == scene.player.progression.maxHealth)
    }

    @Test func enemySpawnPointsAvoidObstaclesAndSafeZone() async throws {
        let map = MapGenerator.generate(obstacleCount: 30, seed: 11)

        for _ in 0..<20 {
            let spawnPoint = map.randomEnemySpawnPoint(near: .zero, minimumDistance: 500, radius: 22)
            #expect(!map.isPointBlocked(spawnPoint, radius: 34))
            #expect(!map.isInsidePlayerSafeZone(spawnPoint, radius: 22))
        }
    }
}
