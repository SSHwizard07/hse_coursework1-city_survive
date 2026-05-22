import SpriteKit

enum EnemyStyleCatalog {
    static func apply(to enemy: EnemyNode, archetype: EnemyArchetype) {
        switch archetype.id {
        case "crawler":
            enemy.fillColor = SKColor(red: 0.35, green: 0.42, blue: 0.29, alpha: 1)
            enemy.strokeColor = SKColor(red: 0.76, green: 0.88, blue: 0.62, alpha: 1)
        case "brute":
            enemy.fillColor = SKColor(red: 0.74, green: 0.3, blue: 0.22, alpha: 1)
            enemy.strokeColor = SKColor(red: 1, green: 0.86, blue: 0.78, alpha: 1)
        case "sprinter":
            enemy.fillColor = SKColor(red: 0.95, green: 0.62, blue: 0.25, alpha: 1)
            enemy.strokeColor = SKColor(red: 1, green: 0.93, blue: 0.72, alpha: 1)
        case "splitter":
            enemy.fillColor = SKColor(red: 0.72, green: 0.36, blue: 0.68, alpha: 1)
            enemy.strokeColor = SKColor(red: 1, green: 0.78, blue: 0.98, alpha: 1)
        case "shade":
            enemy.fillColor = SKColor(red: 0.45, green: 0.34, blue: 0.84, alpha: 1)
            enemy.strokeColor = SKColor(red: 0.86, green: 0.82, blue: 1, alpha: 1)
        case "spitter":
            enemy.fillColor = SKColor(red: 0.22, green: 0.54, blue: 0.5, alpha: 1)
            enemy.strokeColor = SKColor(red: 0.72, green: 1, blue: 0.92, alpha: 1)
        case "warden":
            enemy.fillColor = SKColor(red: 0.2, green: 0.17, blue: 0.18, alpha: 1)
            enemy.strokeColor = SKColor(red: 1, green: 0.38, blue: 0.28, alpha: 1)
        default:
            enemy.fillColor = SKColor(red: 0.86, green: 0.23, blue: 0.3, alpha: 1)
            enemy.strokeColor = SKColor(red: 1, green: 0.84, blue: 0.84, alpha: 1)
        }
    }
}
