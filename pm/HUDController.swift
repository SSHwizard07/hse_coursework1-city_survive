import SpriteKit
import UIKit

struct HUDController {
    private static var textureCache: [String: SKTexture] = [:]

    static func buildSlotRows(
        parent: SKNode,
        weaponSlots: [SKSpriteNode],
        statusSlots: [SKSpriteNode]
    ) {
        configureSlots(weaponSlots, textureName: "stuff/frwp", y: 19, startX: -76, namePrefix: "weaponSlot", parent: parent)
        configureSlots(statusSlots, textureName: "stuff/fref", y: -19, startX: -80, namePrefix: "statusSlot", parent: parent)
    }

    static func updateLoadoutSlots(
        weaponSlots: [SKSpriteNode],
        statusSlots: [SKSpriteNode],
        loadout: ActiveLoadoutState
    ) {
        for (index, slot) in weaponSlots.enumerated() {
            slot.removeAllChildren()
            guard index < loadout.weaponIDs.count else {
                slot.alpha = 0.45
                continue
            }
            slot.alpha = 1
            addWeaponIcon(for: loadout.weaponIDs[index], to: slot)
        }

        for (index, slot) in statusSlots.enumerated() {
            slot.removeAllChildren()
            guard index < loadout.passiveKinds.count else {
                slot.alpha = 0.45
                continue
            }
            slot.alpha = 1
            addPassiveIcon(for: loadout.passiveKinds[index], to: slot)
        }
    }

    static func formattedTime(_ value: TimeInterval) -> String {
        let totalSeconds = Int(value)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }

    static func configureIconCounter(
        icon: SKSpriteNode,
        colonLabel: SKLabelNode,
        valueLabel: SKLabelNode,
        textureName: String,
        y: CGFloat,
        parent: SKNode
    ) {
        icon.texture = resolvedTexture(named: textureName)
        icon.color = icon.texture == nil ? GameTheme.Colors.upgradePanelStroke : .clear
        icon.size = CGSize(width: 26, height: 26)
        icon.position = CGPoint(x: -30, y: y)
        icon.zPosition = 1
        parent.addChild(icon)

        colonLabel.text = ":"
        colonLabel.fontSize = 18
        colonLabel.verticalAlignmentMode = .center
        colonLabel.horizontalAlignmentMode = .center
        colonLabel.position = CGPoint(x: -10, y: y - 1)
        colonLabel.zPosition = 1
        parent.addChild(colonLabel)

        valueLabel.text = "0"
        valueLabel.fontSize = 18
        valueLabel.verticalAlignmentMode = .center
        valueLabel.horizontalAlignmentMode = .left
        valueLabel.position = CGPoint(x: 0, y: y - 1)
        valueLabel.zPosition = 1
        parent.addChild(valueLabel)
    }

    static func configureUpgradeIcon(_ icon: SKSpriteNode, for upgrade: UpgradeDefinition) {
        icon.removeAllChildren()
        icon.texture = nil
        icon.color = .clear
        icon.alpha = 1
        icon.size = CGSize(width: 34, height: 34)

        if let weaponID = upgrade.weaponID ?? GameBalance.weaponID(unlockedBy: upgrade.kind),
           let textureName = GameBalance.weaponIconTextureName(for: weaponID),
           let texture = resolvedTexture(named: textureName) {
            icon.texture = texture
            return
        }

        if let textureName = GameBalance.passiveIconTextureName(for: upgrade.kind),
           let texture = resolvedTexture(named: textureName) {
            icon.texture = texture
            return
        }

        let label = SKLabelNode(fontNamed: GameTheme.Fonts.caption)
        label.text = GameBalance.hudPassiveSymbol(for: upgrade.kind)
        label.fontSize = 12
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.zPosition = 1
        icon.color = GameTheme.Colors.upgradePanelFill
        icon.addChild(label)
    }

    private static func configureSlots(
        _ slots: [SKSpriteNode],
        textureName: String,
        y: CGFloat,
        startX: CGFloat,
        namePrefix: String,
        parent: SKNode
    ) {
        let texture = resolvedTexture(named: textureName)
        let spacing: CGFloat = 38
        for (index, slot) in slots.enumerated() {
            slot.texture = texture
            slot.color = texture == nil ? GameTheme.Colors.upgradePanelFill : .clear
            slot.name = "\(namePrefix)\(index)"
            slot.size = CGSize(width: 36, height: 36)
            slot.position = CGPoint(x: startX + CGFloat(index) * spacing, y: y)
            slot.zPosition = 1
            parent.addChild(slot)
        }
    }

    private static func addWeaponIcon(for weaponID: String, to slot: SKSpriteNode) {
        if let textureName = GameBalance.weaponIconTextureName(for: weaponID),
           let texture = resolvedTexture(named: textureName) {
            let icon = SKSpriteNode(texture: texture)
            icon.name = "slotIcon"
            icon.size = CGSize(width: 24, height: 24)
            icon.zPosition = 2
            slot.addChild(icon)
            return
        }

        let label = SKLabelNode(fontNamed: GameTheme.Fonts.caption)
        label.name = "slotIcon"
        label.text = String(GameBalance.weapon(for: weaponID).name.prefix(2)).uppercased()
        label.fontSize = 12
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.zPosition = 2
        slot.addChild(label)
    }

    private static func addPassiveIcon(for kind: UpgradeKind, to slot: SKSpriteNode) {
        if let textureName = GameBalance.passiveIconTextureName(for: kind),
           let texture = resolvedTexture(named: textureName) {
            let icon = SKSpriteNode(texture: texture)
            icon.name = "slotIcon"
            icon.size = CGSize(width: 24, height: 24)
            icon.zPosition = 2
            slot.addChild(icon)
            return
        }

        let label = SKLabelNode(fontNamed: GameTheme.Fonts.caption)
        label.name = "slotIcon"
        label.text = GameBalance.hudPassiveSymbol(for: kind)
        label.fontSize = 11
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center
        label.zPosition = 2
        slot.addChild(label)
    }

    private static func resolvedTexture(named name: String) -> SKTexture? {
        if let cachedTexture = textureCache[name] {
            return cachedTexture
        }

        guard let image = UIImage(named: name) else { return nil }
        let texture = SKTexture(image: image)
        texture.filteringMode = .nearest
        textureCache[name] = texture
        return texture
    }
}
