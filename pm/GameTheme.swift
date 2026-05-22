import SpriteKit

enum GameTheme {
    enum Colors {
        static let sceneBackground = SKColor(red: 0.06, green: 0.05, blue: 0.08, alpha: 1)
        static let arenaFill = SKColor(red: 0.1, green: 0.11, blue: 0.14, alpha: 1)
        static let arenaStroke = SKColor(red: 0.22, green: 0.25, blue: 0.3, alpha: 1)
        static let gridStroke = SKColor(red: 0.18, green: 0.2, blue: 0.24, alpha: 1)
        static let primaryButtonFill = SKColor(red: 0.92, green: 0.24, blue: 0.24, alpha: 1)
        static let primaryButtonStroke = SKColor.white.withAlphaComponent(0.85)
        static let secondaryButtonFill = SKColor(red: 0.2, green: 0.22, blue: 0.32, alpha: 1)
        static let secondaryButtonStroke = SKColor.white.withAlphaComponent(0.65)
        static let upgradePanelFill = SKColor(red: 0.18, green: 0.2, blue: 0.29, alpha: 1)
        static let upgradePanelStroke = SKColor.white.withAlphaComponent(0.7)
        static let joystickBaseFill = SKColor.white.withAlphaComponent(0.08)
        static let joystickBaseStroke = SKColor.white.withAlphaComponent(0.24)
        static let joystickKnobFill = SKColor(red: 0.45, green: 0.82, blue: 1, alpha: 0.9)
        static let joystickKnobStroke = SKColor.white.withAlphaComponent(0.85)
        static let experiencePickup = SKColor(red: 0.58, green: 1, blue: 0.72, alpha: 1)
        static let healingPickup = SKColor(red: 0.34, green: 1, blue: 0.5, alpha: 1)
        static let emberProjectile = SKColor(red: 1, green: 0.93, blue: 0.48, alpha: 1)
        static let arcProjectile = SKColor(red: 0.62, green: 0.84, blue: 1, alpha: 1)
        static let knifeProjectile = SKColor(red: 0.9, green: 0.93, blue: 0.96, alpha: 1)
        static let axeProjectile = SKColor(red: 0.95, green: 0.62, blue: 0.32, alpha: 1)
        static let taser = SKColor(red: 0.5, green: 0.95, blue: 0.86, alpha: 1)
        static let molotov = SKColor(red: 1, green: 0.32, blue: 0.12, alpha: 1)
        static let nunchucks = SKColor(red: 0.72, green: 0.94, blue: 1, alpha: 1)
        static let batSlash = SKColor(red: 0.96, green: 0.93, blue: 0.78, alpha: 1)
        static let obstacleStroke = SKColor(red: 0.33, green: 0.37, blue: 0.35, alpha: 1)

        static func obstacleFill(for kind: ObstacleKind) -> SKColor {
            switch kind {
            case .stone:
                return SKColor(red: 0.26, green: 0.29, blue: 0.3, alpha: 1)
            case .ruin:
                return SKColor(red: 0.31, green: 0.27, blue: 0.23, alpha: 1)
            case .tree:
                return SKColor(red: 0.18, green: 0.34, blue: 0.24, alpha: 1)
            case .bracketVertical, .bracketHorizontal:
                return SKColor(red: 0.29, green: 0.3, blue: 0.29, alpha: 1)
            case .healingCache:
                return SKColor(red: 0.24, green: 0.52, blue: 0.32, alpha: 1)
            }
        }
    }

    enum Fonts {
        static let title = "Phosphate-Bold"
        static let body = "Phosphate-Medium"
        static let caption = "Phosphate-Regular"
    }
}
