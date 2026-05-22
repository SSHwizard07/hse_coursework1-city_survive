import SpriteKit

struct MapRenderer {
    let level: LevelDefinition

    private static var tileGroupCache: [String: [SKTileGroup]] = [:]

    func buildLevelFloorTilesIfNeeded(in arenaLayer: SKNode, playerPosition: CGPoint) {
        guard let textureName = floorTextureName else { return }

        let sheet = SKTexture(imageNamed: textureName)
        let sourceSize = sheet.size()
        guard sourceSize.width > 0, sourceSize.height > 0 else { return }

        let tileSize = CGSize(width: sourceSize.width / 4, height: sourceSize.height / 4)
        let root = SKNode()
        root.name = "levelFloorChunks"
        root.zPosition = 0
        root.userData = [
            "tileWidth": tileSize.width,
            "tileHeight": tileSize.height,
            "centerChunkX": Int.min,
            "centerChunkY": Int.min
        ]
        arenaLayer.addChild(root)
        updateVisibleFloorTilesIfNeeded(in: arenaLayer, playerPosition: playerPosition, force: true)
    }

    func updateVisibleFloorTilesIfNeeded(in arenaLayer: SKNode, playerPosition: CGPoint, force: Bool = false) {
        guard let root = arenaLayer.childNode(withName: "levelFloorChunks"),
              let userData = root.userData,
              let tileWidth = userData["tileWidth"] as? CGFloat,
              let tileHeight = userData["tileHeight"] as? CGFloat else { return }

        let tileSize = CGSize(width: tileWidth, height: tileHeight)
        let centerChunk = floorChunkCoordinates(containing: playerPosition, tileSize: tileSize)
        let currentX = userData["centerChunkX"] as? Int
        let currentY = userData["centerChunkY"] as? Int
        guard force || currentX != centerChunk.x || currentY != centerChunk.y else { return }

        userData["centerChunkX"] = centerChunk.x
        userData["centerChunkY"] = centerChunk.y
        rebuildVisibleFloorChunks(in: root, centerChunk: centerChunk, tileSize: tileSize)
    }

    func decorateObstacleIfNeeded(_ obstacle: ObstacleNode) {
        guard obstacle.definition.kind != .healingCache,
              let textureName = obstacleTextureName else { return }

        if obstacle.definition.kind == .bracketVertical || obstacle.definition.kind == .bracketHorizontal {
            decorateBracketObstacle(obstacle, textureName: textureName)
            return
        }

        let sheet = SKTexture(imageNamed: textureName)
        let sourceSize = sheet.size()
        guard sourceSize.width > 0, sourceSize.height > 0 else { return }

        let sourceTileSize = CGSize(width: sourceSize.width / 4, height: sourceSize.height / 4)
        let groups = tileGroups(named: textureName)
        let columns = max(3, Int(ceil(obstacle.definition.frame.width / sourceTileSize.width)))
        let rows = max(3, Int(ceil(obstacle.definition.frame.height / sourceTileSize.height)))
        let tileSize = CGSize(
            width: obstacle.definition.frame.width / CGFloat(columns),
            height: obstacle.definition.frame.height / CGFloat(rows)
        )
        let tileMap = SKTileMapNode(tileSet: SKTileSet(tileGroups: groups), columns: columns, rows: rows, tileSize: tileSize)
        tileMap.name = "obstacleTiles"
        tileMap.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        tileMap.zPosition = 1

        let layout = obstacle.definition.id % 2
        let variant = obstacle.definition.id % 3
        for column in 0..<columns {
            for row in 0..<rows {
                let tileID = obstacleTileID(
                    column: column,
                    row: row,
                    columns: columns,
                    rows: rows,
                    layout: layout,
                    variant: variant,
                    seed: obstacle.definition.id
                )
                tileMap.setTileGroup(groups[tileID], forColumn: column, row: row)
            }
        }

        obstacle.fillColor = .clear
        obstacle.strokeColor = GameTheme.Colors.obstacleStroke.withAlphaComponent(0.45)
        obstacle.addChild(tileMap)
    }

    private func decorateBracketObstacle(_ obstacle: ObstacleNode, textureName: String) {
        let sheet = SKTexture(imageNamed: textureName)
        let sourceSize = sheet.size()
        guard sourceSize.width > 0, sourceSize.height > 0 else { return }

        let groups = tileGroups(named: textureName)
        let frame = obstacle.definition.frame
        let isVertical = obstacle.definition.kind == .bracketVertical
        let sourceTileSize = CGSize(width: sourceSize.width / 4, height: sourceSize.height / 4)
        let longColumns = max(2, Int(ceil(frame.width / sourceTileSize.width)))
        let longRows = max(2, Int(ceil(frame.height / sourceTileSize.height)))
        let capLength = min(isVertical ? frame.height * 0.42 : frame.width * 0.42, 190)
        let capThickness = min(isVertical ? frame.width : frame.height, 72)

        let barFrames: [CGRect]
        if isVertical {
            let sideX = -frame.width / 2 + capThickness / 2
            barFrames = [
                CGRect(x: sideX - capThickness / 2, y: -frame.height / 2, width: capThickness, height: frame.height),
                CGRect(x: sideX - capThickness / 2, y: frame.height / 2 - capThickness, width: capLength, height: capThickness),
                CGRect(x: sideX - capThickness / 2, y: -frame.height / 2, width: capLength, height: capThickness)
            ]
        } else {
            let sideY = frame.height / 2 - capThickness / 2
            barFrames = [
                CGRect(x: -frame.width / 2, y: sideY - capThickness / 2, width: frame.width, height: capThickness),
                CGRect(x: -frame.width / 2, y: sideY - capLength, width: capThickness, height: capLength),
                CGRect(x: frame.width / 2 - capThickness, y: sideY - capLength, width: capThickness, height: capLength)
            ]
        }

        for (index, barFrame) in barFrames.enumerated() {
            let columns = max(1, index == 0 ? longColumns : Int(ceil(barFrame.width / sourceTileSize.width)))
            let rows = max(1, index == 0 ? longRows : Int(ceil(barFrame.height / sourceTileSize.height)))
            let map = SKTileMapNode(
                tileSet: SKTileSet(tileGroups: groups),
                columns: columns,
                rows: rows,
                tileSize: CGSize(width: barFrame.width / CGFloat(columns), height: barFrame.height / CGFloat(rows))
            )
            map.name = index == 0 ? "obstacleTiles" : "obstacleBracketCap"
            map.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            map.position = CGPoint(x: barFrame.midX, y: barFrame.midY)
            map.zPosition = 1

            for column in 0..<columns {
                for row in 0..<rows {
                    let tileID = obstacleTileID(
                        column: column,
                        row: row,
                        columns: columns,
                        rows: rows,
                        layout: obstacle.definition.id % 2,
                        variant: obstacle.definition.id % 3,
                        seed: obstacle.definition.id + index
                    )
                    map.setTileGroup(groups[tileID], forColumn: column, row: row)
                }
            }

            obstacle.addChild(map)
        }

        obstacle.fillColor = .clear
        obstacle.strokeColor = GameTheme.Colors.obstacleStroke.withAlphaComponent(0.42)
    }

    private func rebuildVisibleFloorChunks(in root: SKNode, centerChunk: (x: Int, y: Int), tileSize: CGSize) {
        guard let textureName = floorTextureName else { return }

        let groups = tileGroups(named: textureName)
        var desiredChunkKeys = Set<String>()

        for chunkX in (centerChunk.x - floorChunkRadius)...(centerChunk.x + floorChunkRadius) {
            for chunkY in (centerChunk.y - floorChunkRadius)...(centerChunk.y + floorChunkRadius) {
                desiredChunkKeys.insert(floorChunkKey(x: chunkX, y: chunkY))
            }
        }

        for child in root.children {
            guard let chunkKey = child.userData?["chunkKey"] as? String,
                  desiredChunkKeys.contains(chunkKey) else {
                child.removeFromParent()
                continue
            }
        }

        let visibleChunkKeys = Set(root.children.compactMap { child in
            child.userData?["floorRole"] as? String == "base" ? child.userData?["chunkKey"] as? String : nil
        })

        for chunkX in (centerChunk.x - floorChunkRadius)...(centerChunk.x + floorChunkRadius) {
            for chunkY in (centerChunk.y - floorChunkRadius)...(centerChunk.y + floorChunkRadius) {
                let chunkKey = floorChunkKey(x: chunkX, y: chunkY)
                guard !visibleChunkKeys.contains(chunkKey) else { continue }
                buildFloorChunk(chunkX: chunkX, chunkY: chunkY, groups: groups, tileSize: tileSize, in: root)
            }
        }
    }

    private func buildFloorChunk(chunkX: Int, chunkY: Int, groups: [SKTileGroup], tileSize: CGSize, in root: SKNode) {
        let chunkKey = floorChunkKey(x: chunkX, y: chunkY)
        let baseMap = makeFloorChunkTileMap(name: floorBaseNodeName, groups: groups, tileSize: tileSize, zPosition: -10.5)
        let overlayMap = makeFloorChunkTileMap(name: floorOverlayNodeName, groups: groups, tileSize: tileSize, zPosition: -10.4)
        baseMap.userData = ["chunkKey": chunkKey, "floorRole": "base"]
        overlayMap.userData = ["chunkKey": chunkKey, "floorRole": "overlay"]
        var hasOverlayTiles = false

        for column in 0..<floorChunkTileCount {
            for row in 0..<floorChunkTileCount {
                let globalColumn = (chunkX * floorChunkTileCount) + column
                let globalRow = (chunkY * floorChunkTileCount) + row
                let tileID = floorTileID(column: globalColumn, row: globalRow)
                baseMap.setTileGroup(groups[tileID], forColumn: column, row: row)

                if let overlayTileID = floorOverlayTileID(baseTileID: tileID, column: globalColumn, row: globalRow) {
                    overlayMap.setTileGroup(groups[overlayTileID], forColumn: column, row: row)
                    hasOverlayTiles = true
                }
            }
        }

        let chunkWorldSize = CGSize(width: tileSize.width * CGFloat(floorChunkTileCount), height: tileSize.height * CGFloat(floorChunkTileCount))
        let position = CGPoint(
            x: CGFloat(chunkX) * chunkWorldSize.width + chunkWorldSize.width / 2,
            y: CGFloat(chunkY) * chunkWorldSize.height + chunkWorldSize.height / 2
        )
        baseMap.position = position
        root.addChild(baseMap)

        if hasOverlayTiles || floorUsesOverlay {
            overlayMap.position = position
            overlayMap.alpha = level.id == "hellish_landscapes" ? 0.85 : 0.9
            root.addChild(overlayMap)
        }
    }

    private var floorUsesOverlay: Bool {
        level.id == "icy_alleys" || level.id == "hellish_landscapes"
    }

    private var floorChunkTileCount: Int { 18 }
    private var floorChunkRadius: Int { 2 }

    private var floorTextureName: String? {
        switch level.id {
        case "dark_streets":
            return "Tiles/lvl1tiles"
        case "icy_alleys":
            return "Tiles/lvl2tiles"
        case "hellish_landscapes":
            return "Tiles/lvl3tiles"
        default:
            return nil
        }
    }

    private var obstacleTextureName: String? {
        switch level.id {
        case "dark_streets":
            return "Tiles/lvl1obst"
        case "icy_alleys":
            return "Tiles/lvl2obst"
        case "hellish_landscapes":
            return "Tiles/lvl3obst"
        default:
            return nil
        }
    }

    private var floorBaseNodeName: String {
        switch level.id {
        case "dark_streets":
            return "levelOneFloor"
        case "icy_alleys":
            return "levelTwoFloor"
        case "hellish_landscapes":
            return "levelThreeFloor"
        default:
            return "levelFloor"
        }
    }

    private var floorOverlayNodeName: String {
        switch level.id {
        case "icy_alleys":
            return "levelTwoFloorOverlay"
        case "hellish_landscapes":
            return "levelThreeFloorOverlay"
        default:
            return "levelFloorOverlay"
        }
    }

    private func makeFloorChunkTileMap(name: String, groups: [SKTileGroup], tileSize: CGSize, zPosition: CGFloat) -> SKTileMapNode {
        let tileMap = SKTileMapNode(tileSet: SKTileSet(tileGroups: groups), columns: floorChunkTileCount, rows: floorChunkTileCount, tileSize: tileSize)
        tileMap.name = name
        tileMap.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        tileMap.zPosition = zPosition
        return tileMap
    }

    private func floorChunkCoordinates(containing point: CGPoint, tileSize: CGSize) -> (x: Int, y: Int) {
        let chunkWidth = tileSize.width * CGFloat(floorChunkTileCount)
        let chunkHeight = tileSize.height * CGFloat(floorChunkTileCount)
        return (Int(floor(point.x / chunkWidth)), Int(floor(point.y / chunkHeight)))
    }

    private func floorChunkKey(x: Int, y: Int) -> String {
        "\(x):\(y)"
    }

    private func floorTileID(column: Int, row: Int) -> Int {
        switch level.id {
        case "dark_streets":
            return levelOneFloorTileID(column: column, row: row)
        case "icy_alleys":
            return levelTwoFloorTileID(column: column, row: row)
        case "hellish_landscapes":
            return levelThreeFloorTileID(column: column, row: row)
        default:
            return 0
        }
    }

    private func floorOverlayTileID(baseTileID: Int, column: Int, row: Int) -> Int? {
        switch level.id {
        case "icy_alleys":
            let overlayHash = tileHash(column + 101, row + 211)
            guard baseTileID == 9, overlayHash % 7 == 0 else { return nil }
            return overlayHash.isMultiple(of: 2) ? 5 : 6
        case "hellish_landscapes":
            let overlayHash = tileHash(column + 307, row + 409)
            return overlayHash % 97 == 0 ? 3 : nil
        default:
            return nil
        }
    }

    private func levelOneFloorTileID(column: Int, row: Int) -> Int {
        let mainIDs = [0, 3]
        let rarePrimaryIDs = [1, 2]
        let secondaryIDs = [12, 15]
        let accentIDs = [4, 5, 6, 7, 8, 9, 10, 11]
        let zoneSeed = coarseHash(flooredDiv(column, by: 18), flooredDiv(row, by: 18))
        let localHash = tileHash(column, row)
        let blend = secondaryZoneBlend(column: column, row: row, zoneSeed: zoneSeed)

        if localHash % 127 == 0 {
            return accentIDs[(localHash / 127) % accentIDs.count]
        } else if blend > 0 && localHash % 100 < blend {
            return secondaryIDs[(localHash / 11) % secondaryIDs.count]
        } else if localHash % 61 == 0 {
            return rarePrimaryIDs[(localHash / 61) % rarePrimaryIDs.count]
        } else {
            return mainIDs[(localHash / 7) % mainIDs.count]
        }
    }

    private func levelTwoFloorTileID(column: Int, row: Int) -> Int {
        let localHash = tileHash(column + 17, row + 31)
        let blend = levelTwoTileNineBlend(column: column, row: row)
        let useTileNineZone = blend > 0 && localHash % 100 < blend
        if useTileNineZone {
            return localHash % 53 == 0 ? 12 : 9
        }
        return localHash % 41 == 0 ? 8 : 3
    }

    private func levelThreeFloorTileID(column: Int, row: Int) -> Int {
        let localHash = tileHash(column + 43, row + 71)
        let blend = levelThreeSecondaryBlend(column: column, row: row)
        let useSecondaryZone = blend > 0 && localHash % 100 < blend
        if useSecondaryZone {
            return localHash % 5 == 0 ? 15 : 14
        } else if localHash % 31 == 0 {
            return 9
        } else if localHash % 3 == 0 {
            return 5
        }
        return 4
    }

    private func obstacleTileID(column: Int, row: Int, columns: Int, rows: Int, layout: Int, variant: Int, seed: Int) -> Int {
        let isLeftOrRight = column == 0 || column == columns - 1
        let isTopOrBottom = row == 0 || row == rows - 1

        if level.id == "icy_alleys" {
            return levelTwoObstacleTileID(column: column, row: row, isLeftOrRight: isLeftOrRight, isTopOrBottom: isTopOrBottom, layout: layout, seed: seed)
        }
        if level.id == "hellish_landscapes" {
            return levelThreeObstacleTileID(isLeftOrRight: isLeftOrRight, isTopOrBottom: isTopOrBottom, layout: layout)
        }

        if layout == 0 {
            if isTopOrBottom { return 1 }
            if isLeftOrRight { return 0 }
            let hash = tileHash(column + seed * 3, row + seed * 5)
            return hash % 23 == 0 ? 10 : (hash % 2 == 0 ? 2 : 3)
        }

        if isTopOrBottom { return 5 }
        if isLeftOrRight { return 4 }
        let insidePairs = [[6, 7], [12, 13], [14, 15]]
        let pair = insidePairs[variant]
        return pair[(column + row + seed) % pair.count]
    }

    private func levelTwoObstacleTileID(column: Int, row: Int, isLeftOrRight: Bool, isTopOrBottom: Bool, layout: Int, seed: Int) -> Int {
        if layout == 0 {
            if isTopOrBottom { return 0 }
            if isLeftOrRight { return 12 }
            let hash = tileHash(column + seed * 5, row + seed * 7)
            return hash % 13 == 0 ? 5 : 7
        }

        if isTopOrBottom { return 3 }
        if isLeftOrRight { return 8 }
        let hash = tileHash(column + seed * 11, row + seed * 13)
        return hash % 13 == 0 ? 6 : 9
    }

    private func levelThreeObstacleTileID(isLeftOrRight: Bool, isTopOrBottom: Bool, layout: Int) -> Int {
        if layout == 0 {
            if isTopOrBottom { return 0 }
            if isLeftOrRight { return 5 }
            return 8
        }

        if isTopOrBottom { return 2 }
        if isLeftOrRight { return 6 }
        return 9
    }

    private func tileGroups(from sheet: SKTexture) -> [SKTileGroup] {
        sheet.filteringMode = .nearest
        return (0..<16).map { tileID -> SKTileGroup in
            let column = tileID % 4
            let topRow = tileID / 4
            let rect = CGRect(
                x: CGFloat(column) / 4,
                y: CGFloat(3 - topRow) / 4,
                width: 0.25,
                height: 0.25
            )
            let texture = SKTexture(rect: rect, in: sheet)
            texture.filteringMode = .nearest
            return SKTileGroup(tileDefinition: SKTileDefinition(texture: texture))
        }
    }

    private func tileGroups(named textureName: String) -> [SKTileGroup] {
        if let cachedGroups = Self.tileGroupCache[textureName] {
            return cachedGroups
        }

        let groups = tileGroups(from: SKTexture(imageNamed: textureName))
        Self.tileGroupCache[textureName] = groups
        return groups
    }

    private func tileHash(_ column: Int, _ row: Int) -> Int {
        abs((column * 73_856_093) ^ (row * 19_349_663) ^ ((column + row) * 83_492_791) ^ 101)
    }

    private func coarseHash(_ column: Int, _ row: Int) -> Int {
        abs((column * 7_919) ^ (row * 1_541) ^ 4_371)
    }

    private func flooredDiv(_ value: Int, by divisor: Int) -> Int {
        Int(floor(Double(value) / Double(divisor)))
    }

    private func positiveModulo(_ value: Int, _ divisor: Int) -> Int {
        let remainder = value % divisor
        return remainder >= 0 ? remainder : remainder + divisor
    }

    private func secondaryZoneBlend(column: Int, row: Int, zoneSeed: Int) -> Int {
        guard zoneSeed % 11 == 0 else { return 0 }

        let zoneSize = 18
        let localX = positiveModulo(column, zoneSize)
        let localY = positiveModulo(row, zoneSize)
        let edgeDistance = min(localX, localY, zoneSize - 1 - localX, zoneSize - 1 - localY)
        return max(0, min(78, 18 + edgeDistance * 12))
    }

    private func levelTwoTileNineBlend(column: Int, row: Int) -> Int {
        let zoneSize = 22
        let zoneColumn = flooredDiv(column, by: zoneSize)
        let zoneRow = flooredDiv(row, by: zoneSize)
        let zoneSeed = coarseHash(zoneColumn, zoneRow)
        guard zoneSeed % 7 == 0 else { return 0 }

        let localX = positiveModulo(column, zoneSize)
        let localY = positiveModulo(row, zoneSize)
        let edgeDistance = min(localX, localY, zoneSize - 1 - localX, zoneSize - 1 - localY)
        return max(0, min(88, 10 + edgeDistance * 10))
    }

    private func levelThreeSecondaryBlend(column: Int, row: Int) -> Int {
        let zoneSize = 24
        let zoneColumn = flooredDiv(column, by: zoneSize)
        let zoneRow = flooredDiv(row, by: zoneSize)
        let zoneSeed = coarseHash(zoneColumn + 5, zoneRow + 11)
        guard zoneSeed % 6 == 0 else { return 0 }

        let localX = positiveModulo(column, zoneSize)
        let localY = positiveModulo(row, zoneSize)
        let edgeDistance = min(localX, localY, zoneSize - 1 - localX, zoneSize - 1 - localY)
        return max(0, min(86, 8 + edgeDistance * 9))
    }
}
