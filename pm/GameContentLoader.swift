import Foundation

struct GameContent: Codable {
    let weapons: [WeaponDefinition]
    let enemyArchetypes: [EnemyArchetype]
    let upgrades: [UpgradeDefinition]

    var isValid: Bool {
        !weapons.isEmpty && !enemyArchetypes.isEmpty && !upgrades.isEmpty
    }
}

enum GameContentLoader {
    static func load() -> GameContent {
        guard let data = loadContentData() else {
            return contentFailure("GameContent.json not found.")
        }

        do {
            let content = try JSONDecoder().decode(GameContent.self, from: data)
            guard content.isValid else {
                return contentFailure("GameContent.json decoded but has empty required sections.")
            }
            return content
        } catch {
            return contentFailure("GameContent.json failed to decode: \(error)")
        }
    }

    private static func loadContentData() -> Data? {
        let candidateBundles = [Bundle.main, Bundle(for: BundleLocator.self)] + Bundle.allBundles
        for bundle in candidateBundles {
            if let url = bundle.url(forResource: "GameContent", withExtension: "json", subdirectory: "Content"),
               let data = try? Data(contentsOf: url) {
                return data
            }
            if let url = bundle.url(forResource: "GameContent", withExtension: "json"),
               let data = try? Data(contentsOf: url) {
                return data
            }
        }
        return nil
    }

    private static func contentFailure(_ message: String) -> GameContent {
        fatalError(message)
    }
}

private final class BundleLocator {}
