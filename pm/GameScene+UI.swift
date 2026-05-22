import SpriteKit

extension GameScene {
    func buildArena() {
        let floor = SKShapeNode(rectOf: mapState.arenaSize, cornerRadius: 28)
        floor.fillColor = GameTheme.Colors.arenaFill
        floor.strokeColor = GameTheme.Colors.arenaStroke
        floor.lineWidth = 6
        floor.zPosition = -11
        arenaLayer.addChild(floor)
        buildLevelFloorTilesIfNeeded()
    }

    func buildPlayer() {
        player.fillColor = .clear
        player.strokeColor = .clear
        player.lineWidth = 0
        player.zPosition = 10
        player.position = CGPoint.zero
        player.physicsBody = GameNodeFactory.makePlayerPhysicsBody()
        player.showIdle(for: .south)
        worldNode.addChild(player)
    }

    func buildHUD() {
        buildHUDTopMask()

        timerLabel.fontSize = 22
        timerLabel.fontColor = .white
        timerLabel.horizontalAlignmentMode = .right
        timerLabel.verticalAlignmentMode = .bottom
        timerLabel.position = CGPoint(x: 180, y: 150)
        timerLabel.zPosition = 120
        hudNode.addChild(timerLabel)

        gameOverLabel.fontSize = 30
        gameOverLabel.numberOfLines = 1
        gameOverLabel.preferredMaxLayoutWidth = 180
        gameOverLabel.horizontalAlignmentMode = .center
        gameOverLabel.verticalAlignmentMode = .center
        gameOverLabel.position = CGPoint(x: 96, y: 34)
        gameOverLabel.zPosition = 102

        upgradeLabel.fontSize = 20
        upgradeLabel.horizontalAlignmentMode = .center
        upgradeLabel.verticalAlignmentMode = .bottom
        upgradeLabel.position = CGPoint(x: 0, y: -150)
        upgradeLabel.zPosition = 40
        upgradeLabel.alpha = 0
        hudNode.addChild(upgradeLabel)

        buildPauseButton()
        buildDebugToggleButtonIfNeeded()
        buildHudSlotRows()
        buildRunCounters()
        buildJoystick()
        buildDebugEnemyPreviewIfNeeded()
        updateHUD()
    }

    func buildHUDTopMask() {
        hudTopMask.fillColor = SKColor.black.withAlphaComponent(0.38)
        hudTopMask.strokeColor = .clear
        hudTopMask.zPosition = 29
        hudNode.addChild(hudTopMask)
    }

    func buildPauseButton() {
        pauseButtonPanel.fillColor = .clear
        pauseButtonPanel.strokeColor = .clear
        pauseButtonPanel.lineWidth = 0
        pauseButtonPanel.zPosition = 35
        hudNode.addChild(pauseButtonPanel)

        let texture = SKTexture(imageNamed: "stuff/pausebtn")
        texture.filteringMode = .nearest
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = "pauseButtonSprite"
        sprite.size = CGSize(width: 58, height: 58)
        sprite.zPosition = 36
        pauseButtonPanel.addChild(sprite)
    }

    func buildHudSlotRows() {
        hudSlotNode.zPosition = 34
        hudNode.addChild(hudSlotNode)
        HUDController.buildSlotRows(parent: hudSlotNode, weaponSlots: weaponSlotNodes, statusSlots: statusSlotNodes)
    }

    func buildRunCounters() {
        runCounterNode.zPosition = 36
        hudNode.addChild(runCounterNode)
        HUDController.configureIconCounter(
            icon: killCounterIcon,
            colonLabel: killCounterColonLabel,
            valueLabel: killCounterValueLabel,
            textureName: "stuff/killcnt",
            y: 14,
            parent: runCounterNode
        )
        HUDController.configureIconCounter(
            icon: coinCounterIcon,
            colonLabel: coinCounterColonLabel,
            valueLabel: coinCounterValueLabel,
            textureName: "stuff/coin",
            y: -16,
            parent: runCounterNode
        )
    }

    func buildDebugToggleButtonIfNeeded() {
        guard level.isDebug else { return }
        debugTogglePanel.fillColor = GameTheme.Colors.secondaryButtonFill
        debugTogglePanel.strokeColor = GameTheme.Colors.secondaryButtonStroke
        debugTogglePanel.lineWidth = 2
        debugTogglePanel.zPosition = 35
        hudNode.addChild(debugTogglePanel)

        configureButtonLabel(debugToggleLabel, text: "Hide Debug", fontSize: 11)
        debugToggleLabel.zPosition = 36
        debugTogglePanel.addChild(debugToggleLabel)
    }

    func buildJoystick() {
        joystickBase.fillColor = GameTheme.Colors.joystickBaseFill
        joystickBase.strokeColor = GameTheme.Colors.joystickBaseStroke
        joystickBase.lineWidth = 3
        joystickBase.zPosition = 20
        joystickBase.alpha = 0
        hudNode.addChild(joystickBase)

        joystickKnob.fillColor = GameTheme.Colors.joystickKnobFill
        joystickKnob.strokeColor = GameTheme.Colors.joystickKnobStroke
        joystickKnob.lineWidth = 2
        joystickKnob.zPosition = 21
        joystickBase.addChild(joystickKnob)
    }

    func buildDebugEnemyPreviewIfNeeded() {
        guard level.isDebug else { return }

        let levelRows = LevelCatalog.levels.filter { !$0.isDebug }
        let enemyColumns: [(id: String, title: String, phase: Int)] = [
            ("drifter", "Drifter", 1),
            ("crawler", "Crawler", 1),
            ("brute", "Brute", 1),
            ("sprinter", "Sprinter", 1),
            ("splitter", "Splitter", 1),
            ("shade", "Shade", 1),
            ("spitter", "Spitter", 1),
            ("warden", "Warden 1", 1),
            ("warden", "Warden 2", 2)
        ]
        let labelColumnWidth: CGFloat = 148
        let cellWidth: CGFloat = 142
        let cellHeight: CGFloat = 168
        let headerHeight: CGFloat = 46
        let tableWidth = labelColumnWidth + CGFloat(enemyColumns.count) * cellWidth
        let tableHeight = headerHeight + CGFloat(levelRows.count) * cellHeight
        let tableOrigin = CGPoint(x: -tableWidth / 2, y: tableHeight / 2)

        debugEnemyPreviewNode.name = "debugEnemyPreview"
        debugEnemyPreviewNode.zPosition = 32
        if let previewFrame = debugEnemyPreviewFrame() {
            debugEnemyPreviewNode.position = CGPoint(x: previewFrame.midX, y: previewFrame.midY)
        }
        worldNode.addChild(debugEnemyPreviewNode)

        drawDebugPreviewTable(
            in: debugEnemyPreviewNode,
            origin: tableOrigin,
            width: tableWidth,
            height: tableHeight,
            labelColumnWidth: labelColumnWidth,
            cellWidth: cellWidth,
            cellHeight: cellHeight,
            headerHeight: headerHeight,
            rowCount: levelRows.count,
            columnCount: enemyColumns.count
        )

        for (enemyIndex, enemyColumn) in enemyColumns.enumerated() {
            let header = SKLabelNode(fontNamed: GameTheme.Fonts.caption)
            header.text = enemyColumn.title
            header.fontSize = 15
            header.horizontalAlignmentMode = .center
            header.verticalAlignmentMode = .center
            header.position = CGPoint(
                x: tableOrigin.x + labelColumnWidth + CGFloat(enemyIndex) * cellWidth + cellWidth / 2,
                y: tableOrigin.y - headerHeight / 2
            )
            header.zPosition = 2
            debugEnemyPreviewNode.addChild(header)
        }

        for (levelIndex, levelDefinition) in levelRows.enumerated() {
            let rowCenterY = tableOrigin.y - headerHeight - CGFloat(levelIndex) * cellHeight - cellHeight / 2
            let caption = SKLabelNode(fontNamed: GameTheme.Fonts.title)
            caption.text = levelDefinition.name
            caption.fontSize = 17
            caption.numberOfLines = 2
            caption.preferredMaxLayoutWidth = labelColumnWidth - 18
            caption.horizontalAlignmentMode = .center
            caption.verticalAlignmentMode = .center
            caption.position = CGPoint(x: tableOrigin.x + labelColumnWidth / 2, y: rowCenterY)
            caption.zPosition = 2
            debugEnemyPreviewNode.addChild(caption)

            for (enemyIndex, enemyColumn) in enemyColumns.enumerated() {
                let enemy = makeDebugPreviewEnemy(
                    enemyID: enemyColumn.id,
                    levelID: levelDefinition.id,
                    phase: enemyColumn.phase
                )
                enemy.name = "debugEnemyPreview:\(levelDefinition.id):\(enemyColumn.id):\(enemyColumn.phase)"
                enemy.position = CGPoint(
                    x: tableOrigin.x + labelColumnWidth + CGFloat(enemyIndex) * cellWidth + cellWidth / 2,
                    y: rowCenterY - 10
                )
                enemy.zPosition = 3
                debugEnemyPreviewNode.addChild(enemy)
            }
        }
    }

    private func drawDebugPreviewTable(
        in parent: SKNode,
        origin: CGPoint,
        width: CGFloat,
        height: CGFloat,
        labelColumnWidth: CGFloat,
        cellWidth: CGFloat,
        cellHeight: CGFloat,
        headerHeight: CGFloat,
        rowCount: Int,
        columnCount: Int
    ) {
        let gridPath = CGMutablePath()
        gridPath.addRect(CGRect(x: origin.x, y: origin.y - height, width: width, height: height))
        gridPath.move(to: CGPoint(x: origin.x, y: origin.y - headerHeight))
        gridPath.addLine(to: CGPoint(x: origin.x + width, y: origin.y - headerHeight))
        gridPath.move(to: CGPoint(x: origin.x + labelColumnWidth, y: origin.y))
        gridPath.addLine(to: CGPoint(x: origin.x + labelColumnWidth, y: origin.y - height))

        for row in 1..<rowCount {
            let y = origin.y - headerHeight - CGFloat(row) * cellHeight
            gridPath.move(to: CGPoint(x: origin.x, y: y))
            gridPath.addLine(to: CGPoint(x: origin.x + width, y: y))
        }

        for column in 1..<columnCount {
            let x = origin.x + labelColumnWidth + CGFloat(column) * cellWidth
            gridPath.move(to: CGPoint(x: x, y: origin.y))
            gridPath.addLine(to: CGPoint(x: x, y: origin.y - height))
        }

        let grid = SKShapeNode(path: gridPath)
        grid.name = "debugEnemyPreviewGrid"
        grid.strokeColor = SKColor.white.withAlphaComponent(0.42)
        grid.lineWidth = 2
        grid.fillColor = .clear
        grid.zPosition = 0
        parent.addChild(grid)
    }

    private func makeDebugPreviewEnemy(enemyID: String, levelID: String, phase: Int) -> EnemyNode {
        let archetype = GameBalance.archetype(for: enemyID)
        let enemy = GameNodeFactory.makeEnemy(archetype: archetype, elapsedTime: 0, position: .zero)
        EnemyStyleCatalog.apply(to: enemy, archetype: archetype)
        if enemyID == "warden" {
            enemy.configureWardenSpriteIfAvailable(levelID: levelID, phase: phase)
        } else {
            enemy.configureDirectionalSpriteIfAvailable(levelID: levelID)
        }
        enemy.face(.south)
        enemy.physicsBody = nil
        enemy.setHitboxDebugVisible(false)
        enemy.isUserInteractionEnabled = false
        return enemy
    }

    func buildOverlay() {
        overlayNode.zPosition = 100

        overlayDimmer.fillColor = SKColor.black.withAlphaComponent(0.55)
        overlayDimmer.strokeColor = .clear
        overlayNode.addChild(overlayDimmer)
        overlayNode.addChild(gameOverContainer)
        overlayNode.addChild(upgradeContainer)
        overlayNode.addChild(pauseContainer)

        buildPauseOverlay()
        buildGameOverOverlay()
        buildUpgradeOverlay()

        overlayNode.alpha = 0
        overlayNode.isHidden = true
        gameOverContainer.isHidden = true
        upgradeContainer.isHidden = true
        pauseContainer.isHidden = true
        updateUILayout()
    }

    func updateUILayout() {
        let halfWidth = size.width / 2
        let halfHeight = size.height / 2
        let horizontalInset: CGFloat = 24
        let bottomInfoInset: CGFloat = 108
        let bottomStatusInset: CGFloat = 78

        playerLabel.position = CGPoint(x: -halfWidth + horizontalInset, y: -halfHeight + bottomInfoInset)
        timerLabel.position = CGPoint(x: halfWidth - horizontalInset, y: -halfHeight + bottomStatusInset)
        pauseButtonPanel.position = CGPoint(x: halfWidth - horizontalInset - 29, y: halfHeight - 64)
        hudSlotNode.position = CGPoint(x: -halfWidth + horizontalInset + 96, y: halfHeight - 86)
        runCounterNode.position = CGPoint(x: halfWidth - horizontalInset - 96, y: halfHeight - 76)
        debugTogglePanel.position = CGPoint(x: halfWidth - horizontalInset - 44, y: halfHeight - 124)
        upgradeLabel.position = CGPoint(x: 0, y: -halfHeight + 54)
        hudTopMask.path = CGPath(rect: CGRect(x: -halfWidth, y: halfHeight - 126, width: size.width, height: 126), transform: nil)
        overlayDimmer.path = CGPath(rect: CGRect(x: -halfWidth, y: -halfHeight, width: size.width, height: size.height), transform: nil)
        updateDebugLayout()
    }

    func buildPauseOverlay() {
        pauseTitleNode.texture = SKTexture(imageNamed: "paus")
        pauseTitleNode.texture?.filteringMode = .nearest
        pauseTitleNode.size = aspectFitSize(for: pauseTitleNode.texture?.size() ?? .zero, maxSize: CGSize(width: 430, height: 138))
        pauseTitleNode.position = CGPoint(x: 0, y: 110)
        pauseTitleNode.zPosition = 102
        pauseContainer.addChild(pauseTitleNode)

        styleImageButtonPanel(resumePanel)
        resumePanel.position = CGPoint(x: 0, y: 14)
        resumePanel.zPosition = 101
        pauseContainer.addChild(resumePanel)
        addButtonImage(named: "Buttons/resume", to: resumePanel, maxSize: CGSize(width: 700, height: 178))

        styleImageButtonPanel(endRunPanel)
        endRunPanel.position = CGPoint(x: 0, y: -74)
        endRunPanel.zPosition = 101
        pauseContainer.addChild(endRunPanel)
        addButtonImage(named: "Buttons/endrn", to: endRunPanel, maxSize: CGSize(width: 700, height: 178))
    }

    func updateCamera() {
        cameraNode.position = player.position
        updateVisibleFloorTilesIfNeeded()
    }

    func updateHUD() {
        let progression = player.progression
        let previousLoadout = runState.activeLoadout
        runState.activeLoadout.sync(with: progression)
        killCounterValueLabel.text = "\(runState.killCount)"
        coinCounterValueLabel.text = "\(runState.coinCount)"
        player.updateHealthBar(maxHealth: progression.maxHealth)
        player.updateExperienceBar(requiredExperience: GameBalance.experienceRequired(for: progression.level))
        timerLabel.text = formattedTime(runState.elapsedTime)
        if previousLoadout.weaponIDs != runState.activeLoadout.weaponIDs ||
            previousLoadout.passiveKinds != runState.activeLoadout.passiveKinds ||
            weaponSlotNodes.first?.childNode(withName: "slotIcon") == nil {
            HUDController.updateLoadoutSlots(
                weaponSlots: weaponSlotNodes,
                statusSlots: statusSlotNodes,
                loadout: runState.activeLoadout
            )
        }
        updateDebugControls()
    }

    func formattedTime(_ value: TimeInterval) -> String {
        HUDController.formattedTime(value)
    }

    func showUpgradeBanner(_ upgrade: UpgradeDefinition) {
        upgradeLabel.removeAllActions()
        upgradeLabel.text = "\(upgrade.name): \(upgrade.description)"
        upgradeLabel.alpha = 1
        upgradeLabel.run(
            SKAction.sequence([
                SKAction.wait(forDuration: 1.4),
                SKAction.fadeOut(withDuration: 0.3)
            ])
        )
    }

    func showGameOverOverlay() {
        resetJoystick()
        overlayNode.removeAllActions()
        gameOverContainer.isHidden = false
        upgradeContainer.isHidden = true
        pauseContainer.isHidden = true
        overlayNode.isHidden = false
        overlayNode.alpha = 0
        view?.accessibilityValue = "gameOver"
        overlayNode.run(SKAction.fadeIn(withDuration: 0.18))
    }

    func showPauseOverlay() {
        resetJoystick()
        runState.isPaused = true
        overlayNode.removeAllActions()
        pauseContainer.isHidden = false
        gameOverContainer.isHidden = true
        upgradeContainer.isHidden = true
        overlayNode.isHidden = false
        overlayNode.alpha = 0
        view?.accessibilityValue = "paused"
        overlayNode.run(SKAction.fadeIn(withDuration: 0.12))
    }

    func resumeRun() {
        runState.isPaused = false
        hideOverlay()
    }

    func endRunFromPause() {
        runState.isPaused = false
        runState.isGameOver = true
        configureGameOverSummary(survivedTime: formattedTime(runState.elapsedTime))
        showGameOverOverlay()
    }

    func returnToMenu() {
        guard let view else { return }
        let scene = MenuScene(size: view.bounds.size)
        scene.scaleMode = .resizeFill
        view.presentScene(scene, transition: .fade(withDuration: 0.2))
    }

    func showUpgradeSelection(_ choices: [UpgradeDefinition]) {
        runState.currentUpgradeChoices = choices
        upgradeContainer.isHidden = false
        gameOverContainer.isHidden = true
        pauseContainer.isHidden = true
        overlayNode.isHidden = false
        overlayNode.alpha = 1
        view?.accessibilityValue = "upgradeSelection"

        for (index, label) in upgradeOptionLabels.enumerated() {
            let icon = upgradeOptionIconNodes[index]
            if index < choices.count {
                let choice = choices[index]
                label.text = "\(choice.name)\n\(choice.description)"
                icon.isHidden = false
                HUDController.configureUpgradeIcon(icon, for: choice)
            } else {
                label.text = nil
                icon.isHidden = true
                icon.removeAllChildren()
                icon.texture = nil
            }
        }
    }

    func hideOverlay() {
        overlayNode.removeAllActions()
        overlayNode.alpha = 0
        overlayNode.isHidden = true
        gameOverContainer.isHidden = true
        upgradeContainer.isHidden = true
        pauseContainer.isHidden = true
        view?.accessibilityValue = level.isDebug ? (runState.isDebugPanelHidden ? "debugRunning" : "debugPaused") : "running"
    }

    func buildDebugControlsIfNeeded() {
        guard level.isDebug else { return }

        debugPanel.zPosition = 80
        hudNode.addChild(debugPanel)

        let background = SKShapeNode(rectOf: CGSize(width: 360, height: 600), cornerRadius: 12)
        background.name = "debugPanelBackground"
        background.fillColor = SKColor.black.withAlphaComponent(0.62)
        background.strokeColor = SKColor.white.withAlphaComponent(0.28)
        background.lineWidth = 2
        debugPanel.addChild(background)

        debugStatusLabel.fontSize = 12
        debugStatusLabel.numberOfLines = 3
        debugStatusLabel.preferredMaxLayoutWidth = 318
        debugStatusLabel.horizontalAlignmentMode = .left
        debugStatusLabel.verticalAlignmentMode = .top
        debugStatusLabel.position = CGPoint(x: -164, y: 276)
        debugPanel.addChild(debugStatusLabel)

        addDebugButton(id: "closeDebug", title: "Close", position: CGPoint(x: 130, y: 276), size: CGSize(width: 76, height: 24))
        buildDebugSpeedSlider()
        addDebugButton(id: "openSpawnMenu", title: "Spawn", position: CGPoint(x: -92, y: 196), size: CGSize(width: 150, height: 26))
        addDebugButton(id: "heal", title: "Heal", position: CGPoint(x: 92, y: 196), size: CGSize(width: 150, height: 26))
        addDebugButton(id: "enemyAggroOn", title: "Aggro ON", position: CGPoint(x: -92, y: 164), size: CGSize(width: 150, height: 26))
        addDebugButton(id: "enemyAggroOff", title: "Aggro OFF", position: CGPoint(x: 92, y: 164), size: CGSize(width: 150, height: 26))

        let passiveButtons: [(UpgradeKind, String)] = [
            (.purpleHeart, "Heart"),
            (.wings, "Wings"),
            (.energyDrink, "Energy"),
            (.projectileCount, "Projectiles"),
            (.area, "Area"),
            (.experienceGain, "XP Gain"),
            (.armor, "Armor"),
            (.magnet, "Magnet")
        ]
        for (index, passive) in passiveButtons.enumerated() {
            let column = index % 2
            let row = index / 2
            addDebugButton(id: "passive:\(passive.0.rawValue)", title: passive.1, position: CGPoint(x: column == 0 ? -92 : 92, y: 126 - CGFloat(row * 28)), size: CGSize(width: 150, height: 23))
        }

        for (index, weapon) in GameBalance.weaponDefinitions.enumerated() {
            let column = index % 2
            let row = index / 2
            addDebugButton(id: "weapon:\(weapon.id)", title: weapon.name, position: CGPoint(x: column == 0 ? -92 : 92, y: 4 - CGFloat(row * 28)), size: CGSize(width: 150, height: 23))
        }

        addDebugButton(id: "backToDebugMain", title: "Back", position: CGPoint(x: 130, y: 276), size: CGSize(width: 76, height: 24))
        addDebugButton(id: "autoSpawn", title: "Auto Spawn", position: CGPoint(x: -92, y: 226), size: CGSize(width: 150, height: 26))
        addDebugButton(id: "spawnSelected", title: "Spawn x1", position: CGPoint(x: 92, y: 226), size: CGSize(width: 150, height: 26))
        addDebugButton(id: "spawnPack", title: "Spawn x5", position: CGPoint(x: -92, y: 194), size: CGSize(width: 150, height: 26))
        addDebugButton(id: "clearEnemies", title: "Clear", position: CGPoint(x: 92, y: 194), size: CGSize(width: 150, height: 26))

        let enemyIDs = GameBalance.enemyArchetypes.map(\.id)
        for (index, enemyID) in enemyIDs.enumerated() {
            let column = index % 2
            let row = index / 2
            addDebugButton(id: "enemy:\(enemyID)", title: enemyID.capitalized, position: CGPoint(x: column == 0 ? -92 : 92, y: 150 - CGFloat(row * 30)), size: CGSize(width: 150, height: 24))
        }

        updateDebugControls()
    }

    func configureDebugRunIfNeeded() {
        guard level.isDebug else { return }
        player.progression.unlockedWeaponIDs = GameBalance.starterWeaponIDs
        runState.weaponAccumulators = Dictionary(uniqueKeysWithValues: GameBalance.starterWeaponIDs.map { ($0, 0) })
        runState.debugSelectedEnemyID = GameBalance.enemyArchetypes.first?.id ?? "drifter"
        player.health = player.progression.maxHealth
        setDebugPanelHidden(false)
        view?.accessibilityValue = "debug"
        updateDebugControls()
    }

    func setDebugPanelHidden(_ isHidden: Bool) {
        guard level.isDebug else { return }
        runState.isDebugPanelHidden = isHidden
        runState.isPaused = !isHidden
        overlayNode.isHidden = true
        overlayNode.alpha = 0
        debugPanel.isHidden = isHidden
        view?.accessibilityValue = isHidden ? "debugRunning" : "debugPaused"
        updateDebugControls()
    }

    func updateDebugControls() {
        guard level.isDebug else { return }
        debugPanel.isHidden = runState.isDebugPanelHidden
        debugToggleLabel.text = runState.isDebugPanelHidden ? "Show Debug" : "Hide Debug"
        debugStatusLabel.text = runState.debugSpawnMenuVisible
            ? "SPAWN\nEnemy: \(runState.debugSelectedEnemyID)\nAuto: \(runState.debugAutoSpawnEnabled ? "ON" : "OFF")  Count: \(worldState.enemies.count)"
            : "DEBUG LAB\nSpeed x\(formattedDebug(runState.debugPlayerSpeedMultiplier))  Aggro: \(runState.debugEnemyAggroEnabled ? "ON" : "OFF")\nWeapons and passives cycle 0-5"
        debugSpeedSliderLabel.text = "Player Speed x\(formattedDebug(runState.debugPlayerSpeedMultiplier))"
        updateDebugSpeedSliderKnob()

        for weapon in GameBalance.weaponDefinitions {
            let id = "weapon:\(weapon.id)"
            let level = debugWeaponLevel(weapon.id)
            debugButtons[id]?.fillColor = level >= 0 ? GameTheme.Colors.primaryButtonFill : GameTheme.Colors.upgradePanelFill
            debugButtonLabels[id]?.text = level >= 0 ? "\(weapon.name) \(level)" : "OFF \(weapon.name)"
        }

        for enemy in GameBalance.enemyArchetypes {
            let id = "enemy:\(enemy.id)"
            let isSelected = enemy.id == runState.debugSelectedEnemyID
            debugButtons[id]?.fillColor = isSelected ? GameTheme.Colors.secondaryButtonFill : GameTheme.Colors.upgradePanelFill
        }

        updateDebugPassiveButtons()
        debugButtons["autoSpawn"]?.fillColor = runState.debugAutoSpawnEnabled ? GameTheme.Colors.primaryButtonFill : GameTheme.Colors.upgradePanelFill
        debugButtons["enemyAggroOn"]?.fillColor = runState.debugEnemyAggroEnabled ? GameTheme.Colors.primaryButtonFill : GameTheme.Colors.upgradePanelFill
        debugButtons["enemyAggroOff"]?.fillColor = runState.debugEnemyAggroEnabled ? GameTheme.Colors.upgradePanelFill : GameTheme.Colors.secondaryButtonFill
        updateDebugMenuPageVisibility()
    }

    func updateDebugLayout() {
        guard level.isDebug else { return }
        let halfWidth = size.width / 2
        debugPanel.position = CGPoint(x: halfWidth - 196, y: -36)
    }

    private func buildDebugSpeedSlider() {
        debugSpeedSliderLabel.fontSize = 11
        debugSpeedSliderLabel.horizontalAlignmentMode = .left
        debugSpeedSliderLabel.verticalAlignmentMode = .center
        debugSpeedSliderLabel.position = CGPoint(x: -164, y: 242)
        debugPanel.addChild(debugSpeedSliderLabel)

        debugSpeedSliderTrack.name = "debugSpeedSliderTrack"
        debugSpeedSliderTrack.position = CGPoint(x: 36, y: 242)
        debugSpeedSliderTrack.fillColor = SKColor.white.withAlphaComponent(0.2)
        debugSpeedSliderTrack.strokeColor = SKColor.white.withAlphaComponent(0.5)
        debugSpeedSliderTrack.lineWidth = 1
        debugPanel.addChild(debugSpeedSliderTrack)

        debugSpeedSliderKnob.name = "debugSpeedSliderKnob"
        debugSpeedSliderKnob.fillColor = GameTheme.Colors.primaryButtonFill
        debugSpeedSliderKnob.strokeColor = GameTheme.Colors.primaryButtonStroke
        debugSpeedSliderKnob.lineWidth = 1.5
        debugSpeedSliderKnob.zPosition = 1
        debugPanel.addChild(debugSpeedSliderKnob)
    }

    private func updateDebugSpeedSliderKnob() {
        let minSpeed: CGFloat = 0.2
        let maxSpeed: CGFloat = 3.0
        let width: CGFloat = 244
        let ratio = (runState.debugPlayerSpeedMultiplier - minSpeed) / (maxSpeed - minSpeed)
        debugSpeedSliderKnob.position = CGPoint(
            x: debugSpeedSliderTrack.position.x - width / 2 + max(0, min(1, ratio)) * width,
            y: debugSpeedSliderTrack.position.y
        )
    }

    private func updateDebugPassiveButtons() {
        let values: [(UpgradeKind, Int)] = [
            (.purpleHeart, player.progression.maxHealthLevel),
            (.wings, player.progression.movementSpeedLevel),
            (.energyDrink, player.progression.attackSpeedLevel),
            (.projectileCount, player.progression.projectileCountLevel),
            (.area, player.progression.areaLevel),
            (.experienceGain, player.progression.experienceGainLevel),
            (.armor, player.progression.armorLevel),
            (.magnet, player.progression.magnetLevel)
        ]
        for (kind, level) in values {
            let id = "passive:\(kind.rawValue)"
            debugButtons[id]?.fillColor = level > 0 ? GameTheme.Colors.primaryButtonFill : GameTheme.Colors.upgradePanelFill
            debugButtonLabels[id]?.text = "\(passiveDebugTitle(for: kind)) \(level)"
        }
    }

    private func updateDebugMenuPageVisibility() {
        let mainButtonIDs = Set(
            ["closeDebug", "openSpawnMenu", "heal", "enemyAggroOn", "enemyAggroOff"] +
                GameBalance.weaponDefinitions.map { "weapon:\($0.id)" } +
                [
                    "passive:\(UpgradeKind.purpleHeart.rawValue)",
                    "passive:\(UpgradeKind.wings.rawValue)",
                    "passive:\(UpgradeKind.energyDrink.rawValue)",
                    "passive:\(UpgradeKind.projectileCount.rawValue)",
                    "passive:\(UpgradeKind.area.rawValue)",
                    "passive:\(UpgradeKind.experienceGain.rawValue)",
                    "passive:\(UpgradeKind.armor.rawValue)",
                    "passive:\(UpgradeKind.magnet.rawValue)"
                ]
        )
        let spawnButtonIDs = Set(
            ["backToDebugMain", "autoSpawn", "spawnSelected", "spawnPack", "clearEnemies"] +
                GameBalance.enemyArchetypes.map { "enemy:\($0.id)" }
        )
        let showSpawn = runState.debugSpawnMenuVisible

        for id in mainButtonIDs {
            debugButtons[id]?.isHidden = showSpawn
            debugButtonLabels[id]?.isHidden = showSpawn
        }
        for id in spawnButtonIDs {
            debugButtons[id]?.isHidden = !showSpawn
            debugButtonLabels[id]?.isHidden = !showSpawn
        }
        debugSpeedSliderLabel.isHidden = showSpawn
        debugSpeedSliderTrack.isHidden = showSpawn
        debugSpeedSliderKnob.isHidden = showSpawn
    }

    private func debugWeaponLevel(_ weaponID: String) -> Int {
        guard player.progression.unlockedWeaponIDs.contains(weaponID) else { return -1 }
        return player.progression.weaponUpgradeLevel(for: weaponID)
    }

    private func passiveDebugTitle(for kind: UpgradeKind) -> String {
        switch kind {
        case .purpleHeart:
            return "Heart"
        case .wings:
            return "Wings"
        case .energyDrink:
            return "Energy"
        case .projectileCount:
            return "Projectiles"
        case .area:
            return "Area"
        case .experienceGain:
            return "XP Gain"
        case .armor:
            return "Armor"
        case .magnet:
            return "Magnet"
        default:
            return kind.rawValue
        }
    }

    private func buildGameOverOverlay() {
        configureRunOverTitle()
        gameOverContainer.addChild(runOverTitleNode)

        survivedTitleNode.texture = SKTexture(imageNamed: "survi")
        survivedTitleNode.texture?.filteringMode = .nearest
        survivedTitleNode.size = aspectFitSize(for: survivedTitleNode.texture?.size() ?? .zero, maxSize: CGSize(width: 640, height: 212))
        survivedTitleNode.position = CGPoint(x: -33, y: 34)
        survivedTitleNode.zPosition = 102
        gameOverContainer.addChild(survivedTitleNode)

        styleImageButtonPanel(restartPanel)
        restartPanel.position = CGPoint(x: 0, y: -50)
        restartPanel.zPosition = 101
        gameOverContainer.addChild(restartPanel)
        addButtonImage(named: startAgainButtonTextureName(), to: restartPanel, maxSize: CGSize(width: 700, height: 178))

        styleImageButtonPanel(menuPanel)
        menuPanel.position = CGPoint(x: 0, y: -138)
        menuPanel.zPosition = 101
        gameOverContainer.addChild(menuPanel)
        addButtonImage(named: "Buttons/mainmen", to: menuPanel, maxSize: CGSize(width: 700, height: 178))

        gameOverContainer.addChild(gameOverLabel)
    }

    func configureGameOverSummary(survivedTime: String) {
        gameOverLabel.text = survivedTime
    }

    private func configureRunOverTitle() {
        let frames = ["rnov1", "rnov2"].map { textureName in
            let texture = SKTexture(imageNamed: textureName)
            texture.filteringMode = .nearest
            return texture
        }
        guard let firstFrame = frames.first else { return }

        runOverTitleNode.removeAllActions()
        runOverTitleNode.texture = firstFrame
        runOverTitleNode.size = aspectFitSize(for: firstFrame.size(), maxSize: CGSize(width: 560, height: 150))
        runOverTitleNode.position = CGPoint(x: 0, y: 120)
        runOverTitleNode.zPosition = 102
        runOverTitleNode.run(.repeatForever(.animate(with: frames, timePerFrame: 0.18, resize: false, restore: false)))
    }

    private func buildUpgradeOverlay() {
        upgradePromptLabel.text = "Choose your next upgrade"
        upgradePromptLabel.fontSize = 28
        upgradePromptLabel.position = CGPoint(x: 0, y: 118)
        upgradeContainer.addChild(upgradePromptLabel)

        for (index, panel) in upgradeOptionPanels.enumerated() {
            styleButtonPanel(panel, fill: GameTheme.Colors.upgradePanelFill, stroke: GameTheme.Colors.upgradePanelStroke, lineWidth: 2)
            panel.position = CGPoint(x: 0, y: 36 - CGFloat(index) * 104)
            panel.zPosition = 101
            upgradeContainer.addChild(panel)

            let icon = upgradeOptionIconNodes[index]
            icon.name = "upgradeOptionIcon"
            icon.position = CGPoint(x: -106, y: 0)
            icon.size = CGSize(width: 34, height: 34)
            icon.zPosition = 102
            panel.addChild(icon)

            let label = upgradeOptionLabels[index]
            label.position = CGPoint(x: -66, y: 0)
            label.verticalAlignmentMode = .center
            label.horizontalAlignmentMode = .left
            label.numberOfLines = 2
            label.preferredMaxLayoutWidth = 190
            label.fontSize = 18
            panel.addChild(label)
        }
    }

    private func addDebugButton(id: String, title: String, position: CGPoint, size: CGSize) {
        let panel = SKShapeNode(rectOf: size, cornerRadius: 6)
        panel.name = id
        panel.position = position
        panel.fillColor = GameTheme.Colors.upgradePanelFill
        panel.strokeColor = GameTheme.Colors.upgradePanelStroke
        panel.lineWidth = 1.5
        debugPanel.addChild(panel)

        let label = SKLabelNode(fontNamed: GameTheme.Fonts.caption)
        label.text = title
        label.fontSize = 11
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        panel.addChild(label)

        debugButtons[id] = panel
        debugButtonLabels[id] = label
    }

    private func styleButtonPanel(_ panel: SKShapeNode, fill: SKColor, stroke: SKColor, lineWidth: CGFloat) {
        panel.fillColor = fill
        panel.strokeColor = stroke
        panel.lineWidth = lineWidth
    }

    private func styleImageButtonPanel(_ panel: SKShapeNode) {
        panel.removeAllChildren()
        panel.fillColor = .clear
        panel.strokeColor = .clear
        panel.lineWidth = 0
    }

    private func addButtonImage(named textureName: String, to panel: SKShapeNode, maxSize: CGSize) {
        let texture = SKTexture(imageNamed: textureName)
        texture.filteringMode = .nearest
        let sprite = SKSpriteNode(texture: texture)
        sprite.name = "buttonImage"
        sprite.size = aspectFitSize(for: texture.size(), maxSize: maxSize)
        sprite.zPosition = 1
        panel.addChild(sprite)
    }

    private func startAgainButtonTextureName() -> String {
        switch level.id {
        case "icy_alleys":
            return "Buttons/icysa"
        case "hellish_landscapes":
            return "Buttons/helsa"
        case "dark_streets", "debug_lab":
            return "Buttons/darksa"
        default:
            return "Buttons/darksa"
        }
    }

    private func aspectFitSize(for sourceSize: CGSize, maxSize: CGSize) -> CGSize {
        guard sourceSize.width > 0, sourceSize.height > 0 else { return maxSize }
        let scale = min(maxSize.width / sourceSize.width, maxSize.height / sourceSize.height)
        return CGSize(width: sourceSize.width * scale, height: sourceSize.height * scale)
    }

    private func configureButtonLabel(_ label: SKLabelNode, text: String, fontSize: CGFloat) {
        label.text = text
        label.fontSize = fontSize
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
    }

    private func formattedDebug(_ value: CGFloat) -> String {
        String(format: "%.1f", Double(value))
    }
}
