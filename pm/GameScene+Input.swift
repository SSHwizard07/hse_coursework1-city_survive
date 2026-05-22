import SpriteKit

extension GameScene {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }

        if runState.isGameOver {
            let location = touch.location(in: gameOverContainer)
            let selectedButton = selectedImageButton(top: restartPanel, bottom: menuPanel, contains: location)
            if selectedButton === restartPanel {
                restartRun()
            } else if selectedButton === menuPanel {
                returnToMenu()
            }
            return
        }

        let hudLocation = touch.location(in: hudNode)
        if level.isDebug, debugTogglePanel.contains(hudLocation) {
            performDebugAction("toggleDebugPanel")
            return
        }

        if level.isDebug, !runState.isDebugPanelHidden, handleDebugTouch(touch.location(in: debugPanel)) {
            return
        }

        if runState.isPaused {
            let location = touch.location(in: pauseContainer)
            let selectedButton = selectedImageButton(top: resumePanel, bottom: endRunPanel, contains: location)
            if selectedButton === resumePanel {
                resumeRun()
            } else if selectedButton === endRunPanel {
                endRunFromPause()
            }
            return
        }

        if runState.isUpgradeSelectionPresented {
            let location = touch.location(in: upgradeContainer)
            for (index, panel) in upgradeOptionPanels.enumerated() where panel.contains(location) {
                applySelectedUpgrade(at: index)
                break
            }
            return
        }

        if imageButton(pauseButtonPanel, contains: hudLocation, spriteName: "pauseButtonSprite") {
            showPauseOverlay()
            return
        }

        let location = hudLocation
        inputState.joystickTouch = touch
        joystickBase.position = location
        joystickBase.alpha = 1
        updateJoystick(with: location)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if level.isDebug, isDraggingDebugSpeedSlider, let touch = touches.first {
            updateDebugSpeedSlider(with: touch.location(in: debugPanel))
            return
        }
        guard let joystickTouch = inputState.joystickTouch, touches.contains(joystickTouch) else { return }
        updateJoystick(with: joystickTouch.location(in: hudNode))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        if isDraggingDebugSpeedSlider {
            isDraggingDebugSpeedSlider = false
            return
        }
        guard let joystickTouch = inputState.joystickTouch, touches.contains(joystickTouch) else { return }
        inputState.joystickTouch = nil
        resetJoystick()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        touchesEnded(touches, with: event)
    }

    func updateJoystick(with location: CGPoint) {
        let basePosition = joystickBase.position
        let offset = CGVector(dx: location.x - basePosition.x, dy: location.y - basePosition.y)
        let distance = hypot(offset.dx, offset.dy)

        if distance == 0 {
            inputState.movementVector = .zero
            joystickKnob.position = .zero
            return
        }

        let normalized = CGVector(dx: offset.dx / distance, dy: offset.dy / distance)
        let knobDistance = min(distance, joystickActivationRadius)
        joystickKnob.position = CGPoint(
            x: normalized.dx * knobDistance,
            y: normalized.dy * knobDistance
        )

        let intensity = min(distance / joystickActivationRadius, 1)
        inputState.movementVector = CGVector(
            dx: normalized.dx * intensity,
            dy: normalized.dy * intensity
        )
    }

    func resetJoystick() {
        inputState.reset()
        joystickKnob.position = .zero
        joystickBase.alpha = 0
    }

    private func imageButton(
        _ panel: SKShapeNode,
        contains locationInParent: CGPoint,
        spriteName: String = "buttonImage"
    ) -> Bool {
        guard let sprite = panel.childNode(withName: spriteName) as? SKSpriteNode else {
            return panel.frame.insetBy(dx: -12, dy: -12).contains(locationInParent)
        }

        let locationInPanel = CGPoint(
            x: locationInParent.x - panel.position.x,
            y: locationInParent.y - panel.position.y
        )
        return sprite.frame.insetBy(dx: -12, dy: -12).contains(locationInPanel)
    }

    private func selectedImageButton(
        top: SKShapeNode,
        bottom: SKShapeNode,
        contains locationInParent: CGPoint
    ) -> SKShapeNode? {
        let topFrame = imageButtonFrame(top)
        let bottomFrame = imageButtonFrame(bottom)
        guard topFrame.union(bottomFrame).contains(locationInParent) else { return nil }

        let splitY = (top.position.y + bottom.position.y) / 2
        return locationInParent.y >= splitY ? top : bottom
    }

    private func imageButtonFrame(_ panel: SKShapeNode) -> CGRect {
        guard let sprite = panel.childNode(withName: "buttonImage") as? SKSpriteNode else {
            return panel.frame.insetBy(dx: -12, dy: -12)
        }

        return sprite.frame
            .offsetBy(dx: panel.position.x, dy: panel.position.y)
            .insetBy(dx: -12, dy: -12)
    }

    func handleDebugTouch(_ location: CGPoint) -> Bool {
        if !debugSpeedSliderTrack.isHidden,
            debugSpeedSliderTrack.frame.insetBy(dx: -18, dy: -18).contains(location) ||
            debugSpeedSliderKnob.frame.insetBy(dx: -12, dy: -12).contains(location) {
            isDraggingDebugSpeedSlider = true
            updateDebugSpeedSlider(with: location)
            return true
        }
        guard let button = debugButtons.first(where: { !$0.value.isHidden && $0.value.contains(location) }) else { return false }
        performDebugAction(button.key)
        return true
    }

    func performDebugAction(_ id: String) {
        if id.hasPrefix("weapon:") {
            toggleDebugWeapon(String(id.dropFirst("weapon:".count)))
        } else if id.hasPrefix("enemy:") {
            runState.debugSelectedEnemyID = String(id.dropFirst("enemy:".count))
        } else if id.hasPrefix("passive:") {
            cycleDebugPassive(String(id.dropFirst("passive:".count)))
        } else {
            performDebugCommand(id)
        }
        updateDebugControls()
    }

    private func toggleDebugWeapon(_ weaponID: String) {
        if !player.progression.unlockedWeaponIDs.contains(weaponID) {
            player.progression.unlockedWeaponIDs.append(weaponID)
            applyDebugWeaponLevel(1, to: weaponID)
            runState.weaponAccumulators[weaponID] = 0
            updateHUD()
            return
        }

        let currentLevel = debugWeaponTotalLevel(weaponID)
        if currentLevel >= GameRules.maxUpgradeLevel {
            player.progression.unlockedWeaponIDs.removeAll { $0 == weaponID }
            runState.weaponAccumulators.removeValue(forKey: weaponID)
            player.progression.weaponDamageLevels.removeValue(forKey: weaponID)
            player.progression.weaponSpeedLevels.removeValue(forKey: weaponID)
            player.progression.weaponProjectileLevels.removeValue(forKey: weaponID)
            player.progression.weaponAreaLevels.removeValue(forKey: weaponID)
        } else {
            applyDebugWeaponLevel(currentLevel + 1, to: weaponID)
            runState.weaponAccumulators[weaponID] = 0
        }
        updateHUD()
    }

    private func debugWeaponTotalLevel(_ weaponID: String) -> Int {
        player.progression.weaponUpgradeLevel(for: weaponID)
    }

    private func applyDebugWeaponLevel(_ level: Int, to weaponID: String) {
        let clampedLevel = max(0, min(GameRules.maxUpgradeLevel, level))
        player.progression.weaponDamageLevels[weaponID] = (clampedLevel + 2) / 3
        player.progression.weaponSpeedLevels[weaponID] = (clampedLevel + 1) / 3
        player.progression.weaponAreaLevels[weaponID] = clampedLevel / 3
        player.progression.weaponProjectileLevels[weaponID] = 0
    }

    private func performDebugCommand(_ id: String) {
        switch id {
        case "openSpawnMenu":
            runState.debugSpawnMenuVisible = true
        case "backToDebugMain":
            runState.debugSpawnMenuVisible = false
        case "autoSpawn":
            runState.debugAutoSpawnEnabled.toggle()
            runState.enemySpawnAccumulator = 0
        case "enemyAggroOn":
            runState.debugEnemyAggroEnabled = true
        case "enemyAggroOff":
            runState.debugEnemyAggroEnabled = false
        case "toggleDebugPanel":
            setDebugPanelHidden(!runState.isDebugPanelHidden)
        case "closeDebug":
            setDebugPanelHidden(true)
        case "spawnSelected":
            SpawnSystem().spawnDebugEnemies(count: 1, in: self)
        case "spawnPack":
            SpawnSystem().spawnDebugEnemies(count: 5, in: self)
        case "clearEnemies":
            clearDebugEnemies()
        case "heal":
            player.health = player.progression.maxHealth
        default:
            break
        }
    }

    private func updateDebugSpeedSlider(with location: CGPoint) {
        let minSpeed: CGFloat = 0.2
        let maxSpeed: CGFloat = 3.0
        let width: CGFloat = 244
        let left = debugSpeedSliderTrack.position.x - width / 2
        let ratio = max(0, min(1, (location.x - left) / width))
        runState.debugPlayerSpeedMultiplier = minSpeed + ratio * (maxSpeed - minSpeed)
        updateDebugControls()
    }

    private func cycleDebugPassive(_ rawKind: String) {
        guard let kind = UpgradeKind(rawValue: rawKind) else { return }
        func nextLevel(_ current: Int, maxLevel: Int = GameRules.maxUpgradeLevel) -> Int {
            current >= maxLevel ? 0 : current + 1
        }
        switch kind {
        case .purpleHeart:
            player.progression.maxHealthLevel = nextLevel(player.progression.maxHealthLevel)
        case .wings:
            player.progression.movementSpeedLevel = nextLevel(player.progression.movementSpeedLevel)
        case .energyDrink:
            player.progression.attackSpeedLevel = nextLevel(player.progression.attackSpeedLevel)
        case .projectileCount:
            player.progression.projectileCountLevel = nextLevel(player.progression.projectileCountLevel)
        case .area:
            player.progression.areaLevel = nextLevel(player.progression.areaLevel)
        case .experienceGain:
            player.progression.experienceGainLevel = nextLevel(player.progression.experienceGainLevel)
        case .armor:
            player.progression.armorLevel = nextLevel(player.progression.armorLevel)
        case .magnet:
            player.progression.magnetLevel = nextLevel(player.progression.magnetLevel)
        default:
            break
        }
        player.health = min(player.health, player.progression.maxHealth)
        updateHUD()
    }

    private func clearDebugEnemies() {
        for enemy in worldState.enemies {
            enemy.removeFromParent()
        }
        worldState.enemies.removeAll()
    }
}
