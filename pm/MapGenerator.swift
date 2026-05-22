import CoreGraphics
import Foundation

struct SeededRandomNumberGenerator: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) {
        state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var value = state
        value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
        value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
        return value ^ (value >> 31)
    }
}

enum ObstacleKind: CaseIterable {
    case stone
    case ruin
    case tree
    case bracketVertical
    case bracketHorizontal
    case healingCache

    static let terrainKinds: [ObstacleKind] = [.stone, .ruin, .tree, .bracketVertical, .bracketHorizontal]
}

struct ObstacleDefinition: Equatable {
    let id: Int
    let kind: ObstacleKind
    let frame: CGRect

    var center: CGPoint {
        CGPoint(x: frame.midX, y: frame.midY)
    }

    var isDestructible: Bool {
        kind == .healingCache
    }

    func blocks(_ point: CGPoint, radius: CGFloat = 0) -> Bool {
        blockingFrames.contains { $0.insetBy(dx: -radius, dy: -radius).contains(point) }
    }

    func intersects(_ candidateFrame: CGRect, padding: CGFloat = 0) -> Bool {
        blockingFrames.contains { $0.insetBy(dx: -padding, dy: -padding).intersects(candidateFrame) }
    }

    private var blockingFrames: [CGRect] {
        guard kind == .bracketVertical || kind == .bracketHorizontal else {
            return [frame]
        }

        let isVertical = kind == .bracketVertical
        let capLength = min(isVertical ? frame.height * 0.42 : frame.width * 0.42, 190)
        let capThickness = min(isVertical ? frame.width : frame.height, 72)

        if isVertical {
            let sideX = frame.minX + capThickness / 2
            return [
                CGRect(x: sideX - capThickness / 2, y: frame.minY, width: capThickness, height: frame.height),
                CGRect(x: sideX - capThickness / 2, y: frame.maxY - capThickness, width: capLength, height: capThickness),
                CGRect(x: sideX - capThickness / 2, y: frame.minY, width: capLength, height: capThickness)
            ]
        }

        let sideY = frame.maxY - capThickness / 2
        return [
            CGRect(x: frame.minX, y: sideY - capThickness / 2, width: frame.width, height: capThickness),
            CGRect(x: frame.minX, y: sideY - capLength, width: capThickness, height: capLength),
            CGRect(x: frame.maxX - capThickness, y: sideY - capLength, width: capThickness, height: capLength)
        ]
    }
}

struct MapState {
    let arenaSize: CGSize
    let playerSafeRadius: CGFloat
    let obstacles: [ObstacleDefinition]

    var arenaRect: CGRect {
        CGRect(
            x: -arenaSize.width / 2,
            y: -arenaSize.height / 2,
            width: arenaSize.width,
            height: arenaSize.height
        )
    }

    func isPointBlocked(_ point: CGPoint, radius: CGFloat = 0) -> Bool {
        !arenaRect.insetBy(dx: radius, dy: radius).contains(point) || obstacles.contains { obstacle in
            !obstacle.isDestructible && obstacle.blocks(point, radius: radius)
        }
    }

    func intersectsObstacle(_ frame: CGRect, padding: CGFloat = 0) -> Bool {
        obstacles.contains { obstacle in
            !obstacle.isDestructible && obstacle.intersects(frame, padding: padding)
        }
    }

    func isInsidePlayerSafeZone(_ point: CGPoint, radius: CGFloat = 0) -> Bool {
        hypot(point.x, point.y) < playerSafeRadius + radius
    }

    func randomEnemySpawnPoint(near playerPosition: CGPoint, minimumDistance: CGFloat, radius: CGFloat) -> CGPoint {
        let fallback = CGPoint(x: 0, y: arenaSize.height / 2 - radius - 40)
        for _ in 0..<40 {
            let angle = CGFloat.random(in: 0...(CGFloat.pi * 2))
            let distance = CGFloat.random(in: minimumDistance...(minimumDistance + 520))
            let candidate = CGPoint(
                x: playerPosition.x + cos(angle) * distance,
                y: playerPosition.y + sin(angle) * distance
            )
            let clamped = clampToArena(candidate, radius: radius + 20)
            guard hypot(clamped.x - playerPosition.x, clamped.y - playerPosition.y) >= minimumDistance * 0.65,
                  !isPointBlocked(clamped, radius: radius + 12),
                  !isInsidePlayerSafeZone(clamped, radius: radius) else { continue }
            return clamped
        }
        return isPointBlocked(fallback, radius: radius) ? .zero : fallback
    }

    func clampToArena(_ point: CGPoint, radius: CGFloat) -> CGPoint {
        let halfWidth = arenaSize.width / 2 - radius
        let halfHeight = arenaSize.height / 2 - radius
        return CGPoint(
            x: max(-halfWidth, min(halfWidth, point.x)),
            y: max(-halfHeight, min(halfHeight, point.y))
        )
    }
}

enum MapGenerator {
    static func generate(
        arenaSize: CGSize = LevelCatalog.defaultLevel.arenaSize,
        obstacleCount: Int = LevelCatalog.defaultLevel.obstacleCount,
        playerSafeRadius: CGFloat = LevelCatalog.defaultLevel.playerSafeRadius,
        seed: UInt64 = UInt64.random(in: 1...UInt64.max)
    ) -> MapState {
        var generator = SeededRandomNumberGenerator(seed: seed)
        var obstacles: [ObstacleDefinition] = []
        let arenaRect = CGRect(
            x: -arenaSize.width / 2,
            y: -arenaSize.height / 2,
            width: arenaSize.width,
            height: arenaSize.height
        )
        let placementBounds = arenaRect.insetBy(dx: 220, dy: 220)
        let maxAttempts = obstacleCount * 48

        for attempt in 0..<maxAttempts where obstacles.count < obstacleCount {
            let nextIndex = obstacles.count
            let kind = obstacleKind(for: nextIndex, attempt: attempt)
            let size = obstacleSize(for: kind, using: &generator)
            let width = size.width
            let height = size.height
            let origin = CGPoint(
                x: CGFloat.random(in: placementBounds.minX...(placementBounds.maxX - width), using: &generator),
                y: CGFloat.random(in: placementBounds.minY...(placementBounds.maxY - height), using: &generator)
            )
            let frame = CGRect(origin: origin, size: CGSize(width: width, height: height))
            let center = CGPoint(x: frame.midX, y: frame.midY)
            let clearance = hypot(center.x, center.y) - max(width, height) / 2
            guard clearance > playerSafeRadius else { continue }
            let spacing = spacingAroundObstacle(kind)
            guard !obstacles.contains(where: { $0.frame.insetBy(dx: -spacing, dy: -spacing).intersects(frame) }) else { continue }

            obstacles.append(ObstacleDefinition(id: obstacles.count, kind: kind, frame: frame))
        }

        return MapState(arenaSize: arenaSize, playerSafeRadius: playerSafeRadius, obstacles: obstacles)
    }

    private static func obstacleKind(for index: Int, attempt: Int) -> ObstacleKind {
        if index > 0 && index % 5 == 0 {
            return .healingCache
        }

        switch attempt % 10 {
        case 0, 5:
            return .bracketVertical
        case 3, 8:
            return .bracketHorizontal
        default:
            return [.stone, .ruin, .tree][attempt % 3]
        }
    }

    private static func obstacleSize(
        for kind: ObstacleKind,
        using generator: inout SeededRandomNumberGenerator
    ) -> CGSize {
        switch kind {
        case .healingCache:
            return CGSize(
                width: CGFloat.random(in: 52...74, using: &generator),
                height: CGFloat.random(in: 52...74, using: &generator)
            )
        case .bracketVertical:
            return CGSize(
                width: CGFloat.random(in: 52...84, using: &generator),
                height: CGFloat.random(in: 340...640, using: &generator)
            )
        case .bracketHorizontal:
            return CGSize(
                width: CGFloat.random(in: 340...700, using: &generator),
                height: CGFloat.random(in: 52...88, using: &generator)
            )
        case .stone, .ruin, .tree:
            if Int.random(in: 0..<5, using: &generator) == 0 {
                return CGSize(
                    width: CGFloat.random(in: 100...190, using: &generator),
                    height: CGFloat.random(in: 85...170, using: &generator)
                )
            }

            return CGSize(
                width: CGFloat.random(in: 300...620, using: &generator),
                height: CGFloat.random(in: 220...460, using: &generator)
            )
        }
    }

    private static func spacingAroundObstacle(_ kind: ObstacleKind) -> CGFloat {
        switch kind {
        case .healingCache:
            return 36
        case .bracketVertical, .bracketHorizontal:
            return 48
        case .stone, .ruin, .tree:
            return 56
        }
    }
}
