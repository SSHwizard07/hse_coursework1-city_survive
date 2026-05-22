import SpriteKit

extension GameScene {
    func attractExperience(deltaTime: TimeInterval) {
        let activePickups = worldState.pickups.filter { $0.parent != nil }
        for pickup in activePickups {
            let offset = CGVector(
                dx: player.position.x - pickup.position.x,
                dy: player.position.y - pickup.position.y
            )
            let distance = hypot(offset.dx, offset.dy)
            let pickupRadius = 120 * player.progression.pickupRadiusMultiplier
            guard distance < pickupRadius, distance > 0 else { continue }

            let pullSpeed = max(220, 540 - distance)
            let step = min(distance, pullSpeed * deltaTime)
            pickup.position.x += (offset.dx / distance) * step
            pickup.position.y += (offset.dy / distance) * step
        }
    }

    func gainExperience(_ amount: Int) {
        let scaledAmount = max(1, Int((Double(amount) * player.progression.experienceGainMultiplier).rounded()))
        let levelUps = player.progression.awardExperience(scaledAmount)
        guard levelUps > 0 else { return }

        runState.pendingUpgradeSelectionCount += levelUps
        player.health = min(player.progression.maxHealth, player.health + (12 * levelUps))
        presentOrSpawnNextUpgrade()
    }

    func presentOrSpawnNextUpgrade() {
        guard runState.pendingUpgradeSelectionCount > 0,
              !runState.isUpgradeSelectionPresented,
              worldState.upgradeChest?.parent == nil else { return }

        if player.progression.nextUpgradeRequiresChest {
            spawnUpgradeChestIfNeeded()
        } else {
            presentNextUpgradeSelectionIfNeeded()
        }
    }

    func spawnUpgradeChestIfNeeded() {
        guard runState.pendingUpgradeSelectionCount > 0,
              player.progression.nextUpgradeRequiresChest,
              worldState.upgradeChest?.parent == nil else { return }

        let chest = GameNodeFactory.makeUpgradeChest(position: upgradeChestSpawnPoint())
        worldState.upgradeChest = chest
        pickupLayer.addChild(chest)
    }

    func collectUpgradeChest(_ chest: ChestNode) {
        guard chest.parent != nil else { return }
        chest.removeFromParent()
        worldState.upgradeChest = nil
        presentNextUpgradeSelectionIfNeeded()
    }

    func presentNextUpgradeSelectionIfNeeded() {
        guard runState.pendingUpgradeSelectionCount > 0 else { return }
        runState.isUpgradeSelectionPresented = true
        runState.currentUpgradeChoices = GameBalance.upgradeChoices(for: player.progression)
        showUpgradeSelection(runState.currentUpgradeChoices)
    }

    func upgradeChestSpawnPoint() -> CGPoint {
        let radius: CGFloat = 44
        let distances: [CGFloat] = [190, 270, 360, 460]
        let directions = stride(from: 0, to: CGFloat.pi * 2, by: CGFloat.pi / 4).map { angle in
            CGVector(dx: cos(angle), dy: sin(angle))
        }
        let offset = Int(runState.elapsedTime * 10) % directions.count

        for distance in distances {
            for index in directions.indices {
                let direction = directions[(index + offset) % directions.count]
                let candidate = CGPoint(
                    x: player.position.x + direction.dx * distance,
                    y: player.position.y + direction.dy * distance
                )
                let clamped = mapState.clampToArena(candidate, radius: radius)
                guard !mapState.isPointBlocked(clamped, radius: radius),
                      !mapState.intersectsObstacle(CGRect(x: clamped.x - radius, y: clamped.y - radius, width: radius * 2, height: radius * 2), padding: 18) else { continue }
                return clamped
            }
        }

        let fallback = mapState.clampToArena(CGPoint(x: player.position.x + 220, y: player.position.y), radius: radius)
        return mapState.isPointBlocked(fallback, radius: radius) ? .zero : fallback
    }

    func applySelectedUpgrade(at index: Int) {
        guard index < runState.currentUpgradeChoices.count else { return }

        let upgrade = runState.currentUpgradeChoices[index]
        applyUpgradeRewardIfNeeded(upgrade)
        showUpgradeBanner(upgrade)
        runState.pendingUpgradeSelectionCount -= 1
        if let weaponID = GameBalance.weaponID(unlockedBy: upgrade.kind) {
            runState.weaponAccumulators[weaponID] = 0
        } else if let weaponID = upgrade.weaponID {
            runState.weaponAccumulators[weaponID, default: 0] = 0
        }

        if runState.pendingUpgradeSelectionCount > 0 {
            runState.isUpgradeSelectionPresented = false
            runState.currentUpgradeChoices = []
            hideOverlay()
            presentOrSpawnNextUpgrade()
        } else {
            runState.isUpgradeSelectionPresented = false
            runState.currentUpgradeChoices = []
            hideOverlay()
        }
        updateHUD()
    }

    private func applyUpgradeRewardIfNeeded(_ upgrade: UpgradeDefinition) {
        switch upgrade.kind {
        case .healthCollectible:
            CombatSystem().healPlayer(GameBalance.healingPickupValue, in: self)
        case .coinReward:
            runState.coinCount += 5
            CoinBank.add(5)
        default:
            player.progression.apply(upgrade)
        }
    }

    func restartRun() {
        runState.resetForNewRun()
        worldState.reset()
        resetJoystick()

        arenaLayer.removeAllChildren()
        obstacleLayer.removeAllChildren()
        pickupLayer.removeAllChildren()
        enemyLayer.removeAllChildren()
        projectileLayer.removeAllChildren()

        player.removeAllActions()
        player.progression = PlayerProgression()
        player.health = player.progression.maxHealth
        player.position = CGPoint.zero
        player.alpha = 1
        player.resetAnimation()

        hideOverlay()
        configureDebugRunIfNeeded()
        upgradeLabel.removeAllActions()
        upgradeLabel.alpha = 0
        configureGameOverSummary(survivedTime: "")

        buildArena()
        regenerateMap()
        updateCamera()
        updateHUD()
    }
}
