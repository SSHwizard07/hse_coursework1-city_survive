import SpriteKit

struct WeaponEffects {
    func showBatSlash(
        range: CGFloat,
        side: CGVector,
        direction: CGVector,
        duration: TimeInterval,
        dimensionScale: CGFloat = 1,
        in scene: GameScene
    ) {
        let texture = SKTexture(imageNamed: "stuff/batsw")
        texture.filteringMode = .nearest
        let trace = SKSpriteNode(texture: texture)
        trace.name = "batSwingTrace"
        trace.position = CGPoint(
            x: scene.player.position.x + direction.dx * range * 0.5,
            y: scene.player.position.y + direction.dy * range * 0.5
        )
        trace.size = CGSize(width: range, height: 64 * dimensionScale)
        trace.zRotation = atan2(direction.dy, direction.dx)
        trace.zPosition = 12
        trace.alpha = 0.86
        scene.worldNode.addChild(trace)
        trace.run(SKAction.sequence([
            SKAction.group([
                SKAction.fadeOut(withDuration: duration),
                SKAction.scale(to: 1.08, duration: duration)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func showRadialEffect(at position: CGPoint, radius: CGFloat, color: SKColor, duration: TimeInterval, in scene: GameScene) {
        let pulse = SKShapeNode(circleOfRadius: radius)
        pulse.position = position
        pulse.strokeColor = color
        pulse.fillColor = color.withAlphaComponent(0.12)
        pulse.lineWidth = 4
        pulse.zPosition = 11
        scene.worldNode.addChild(pulse)
        pulse.run(SKAction.sequence([
            SKAction.group([
                SKAction.scale(to: 1.12, duration: duration),
                SKAction.fadeOut(withDuration: duration)
            ]),
            SKAction.removeFromParent()
        ]))
    }

    func showTaserImpact(at position: CGPoint, radius: CGFloat, duration: TimeInterval, in scene: GameScene) {
        let textures = (1...6).map { index -> SKTexture in
            let texture = SKTexture(imageNamed: "elecring/elecring\(index)")
            texture.filteringMode = .nearest
            return texture
        }
        guard let firstTexture = textures.first else { return }

        let electricRing = SKSpriteNode(texture: firstTexture)
        electricRing.name = "taserImpact"
        electricRing.position = position
        electricRing.size = CGSize(width: radius * 2, height: radius * 2)
        electricRing.zPosition = 12
        scene.worldNode.addChild(electricRing)

        electricRing.run(.sequence([
            .group([
                .animate(with: textures, timePerFrame: duration / Double(textures.count), resize: false, restore: false),
                .sequence([
                    .wait(forDuration: duration * 0.62),
                    .fadeOut(withDuration: duration * 0.38)
                ])
            ]),
            .removeFromParent()
        ]))
    }

    func showMolotovThrow(from start: CGPoint, to end: CGPoint, side: CGVector, duration: TimeInterval, in scene: GameScene) {
        let path = CGMutablePath()
        path.move(to: start)
        let firstControl = CGPoint(
            x: start.x + (end.x - start.x) * 0.32 + side.dx * 72,
            y: start.y + (end.y - start.y) * 0.32 + side.dy * 72
        )
        let secondControl = CGPoint(
            x: start.x + (end.x - start.x) * 0.68 - side.dx * 58,
            y: start.y + (end.y - start.y) * 0.68 - side.dy * 58
        )
        path.addCurve(to: end, control1: firstControl, control2: secondControl)

        let texture = SKTexture(imageNamed: "icons/molotov")
        texture.filteringMode = .nearest
        let bottle = SKSpriteNode(texture: texture)
        bottle.name = "molotovThrow"
        bottle.position = start
        bottle.size = CGSize(width: 30, height: 30)
        bottle.zPosition = 12
        scene.worldNode.addChild(bottle)

        bottle.run(.sequence([
            .group([
                .follow(path, asOffset: false, orientToPath: true, duration: duration),
                .sequence([
                    .scale(to: 1.28, duration: duration * 0.45),
                    .scale(to: 0.92, duration: duration * 0.55)
                ])
            ]),
            .removeFromParent()
        ]))
    }

    func showNunchucksImpact(at position: CGPoint, radius: CGFloat, duration: TimeInterval, in scene: GameScene) {
        let texture = SKTexture(imageNamed: "stuff/nunchimp")
        texture.filteringMode = .nearest
        let impact = SKSpriteNode(texture: texture)
        impact.name = "nunchucksImpact"
        impact.position = position
        impact.size = CGSize(width: radius * 2, height: radius * 2)
        impact.zPosition = 12
        scene.worldNode.addChild(impact)
        impact.run(.sequence([
            .group([
                .fadeOut(withDuration: duration),
                .scale(to: 1.18, duration: duration),
                .rotate(byAngle: .pi * 0.28, duration: duration)
            ]),
            .removeFromParent()
        ]))
    }

    func showMolotovImpact(at position: CGPoint, radius: CGFloat, duration: TimeInterval, in scene: GameScene) {
        let textures = (1...9).map { index -> SKTexture in
            let texture = SKTexture(imageNamed: "firering/firering\(index)")
            texture.filteringMode = .nearest
            return texture
        }
        guard let firstTexture = textures.first else { return }

        let fireRing = SKSpriteNode(texture: firstTexture)
        fireRing.name = "molotovImpact"
        fireRing.position = position
        fireRing.size = CGSize(width: radius * 2, height: radius * 2)
        fireRing.zPosition = 12
        scene.worldNode.addChild(fireRing)

        fireRing.run(.sequence([
            .group([
                .animate(with: textures, timePerFrame: duration / Double(textures.count), resize: false, restore: false),
                .sequence([
                    .wait(forDuration: duration * 0.64),
                    .fadeOut(withDuration: duration * 0.36)
                ])
            ]),
            .removeFromParent()
        ]))
    }
}
