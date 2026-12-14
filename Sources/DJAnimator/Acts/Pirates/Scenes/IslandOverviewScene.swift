import DJAnimatorCore
import SpriteKit

/// Wide shot: island in the sea, ships sailing around it, tiny pirates wandering all over the island:
/// along it and up and down its face, from the hilltop (back) to the water's edge (front).
final class IslandOverviewScene: ActScene {
    private let islandOrigin = CGPoint(x: 460, y: 300)
    private let islandCapacity = 11
    private let pirateScale: CGFloat = 0.42
    private var ships: [SKNode] = []
    private var antics: Antics?
    private var seaLion: Critter?

    /// Where pirates may walk, left to right.
    private let walkRange: ClosedRange<CGFloat> = 550...1370

    /// Sand surface height at world x.
    private func surfaceY(_ x: CGFloat) -> CGFloat {
        let local = min(max(x - islandOrigin.x, 0), 1000)
        return islandOrigin.y + 32 + 205 * sin(.pi * local / 1000)
    }

    /// The island's lower edge at the water (the curve under the sand in `ComicArt.island`).
    private func shoreY(_ x: CGFloat) -> CGFloat {
        let t = min(max((x - islandOrigin.x - 10) / 980, 0), 1)
        return islandOrigin.y + 40 - 100 * t * (1 - t)
    }

    /// Feet height at x for a depth from 0 (back, on the hilltop) to 1 (front, at the water's edge).
    /// The walkable area is convex, so walking straight between two spots never leaves the island.
    private func groundY(_ x: CGFloat, depth: CGFloat) -> CGFloat {
        let back = surfaceY(x) - 6, front = shoreY(x) + 12
        return back + (front - back) * min(max(depth, 0), 1)
    }

    /// How far down the island's face a pirate stands (0 back … 1 front).
    private func depth(of p: PirateNode) -> CGFloat {
        let back = surfaceY(p.position.x) - 6, front = shoreY(p.position.x) + 12
        guard back - front > 1 else { return 0.5 }
        return min(max((back - p.position.y) / (back - front), 0), 1)
    }

    override var capacity: Int { 21 }

    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 520), zoom: 1.8),
         Shot(center: CGPoint(x: 330, y: 300), zoom: 1.8),
         Shot(center: .zero, zoom: 1.9, follow: "ship-main", offset: CGPoint(x: 0, y: 130)),
         Shot(center: CGPoint(x: 1180, y: 520), zoom: 2.2),
         Shot(center: CGPoint(x: 1640, y: 260), zoom: 2.0)]
    }

    override var burstWords: [String] { ["YARR!", "LAND HO!", "AHOY!", "YO HO HO!"] }

    override func build() {
        sky("overview", top: .rgb(0.3, 0.65, 1), bottom: .rgb(0.75, 0.92, 1), dot: .rgb(0.2, 0.5, 0.9))
        sun(at: CGPoint(x: 1620, y: 880), scale: 1, dip: 420)
        clouds(5, minY: 760, maxY: 1000)
        sea(height: 560)

        let island = claim("island") { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.island(), size: ComicArt.islandSize)
            s.anchorPoint = .zero
            return s
        }
        island.position = islandOrigin
        island.zPosition = -10
        palm(0, at: CGPoint(x: islandOrigin.x + 260, y: surfaceY(islandOrigin.x + 260) - 20), scale: 0.75, z: -5)
        palm(1, at: CGPoint(x: islandOrigin.x + 780, y: surfaceY(islandOrigin.x + 780) - 20), scale: 0.6, flipped: true, z: -5)

        // A small ship on the horizon behind the island, and the main ship in the foreground.
        let back = ship("ship-small")
        back.position = CGPoint(x: 300, y: 450)
        back.yScale = 0.3
        back.xScale = 0.3
        back.zPosition = -30
        let front = ship("ship-main")
        front.position = CGPoint(x: 1500, y: 40)
        front.yScale = 0.42
        front.xScale = -0.42
        front.zPosition = 60
        for (s, dir) in [(back, 1.0), (front, -1.0)] where s.userData == nil {
            s.userData = ["dir": CGFloat(dir)]
        }
        ships = [back, front]

        // Detail: treasure on the island, a campfire, a mermaid and a sea lion on rocks, sharks circling.
        let chest = claim("chest") { Critters.treasure(scale: 0.45) }
        chest.position = CGPoint(x: 1190, y: surfaceY(1190) - 8)
        chest.setScale(0.45)
        chest.zPosition = 5
        let fire = claim("campfire-island") { Critters.campfire(scale: 0.32, lit: false) }
        fire.position = CGPoint(x: 1010, y: surfaceY(1010) - 6)
        fire.setScale(0.32)
        fire.zPosition = 6
        let mermaid = claim("mermaid-rock") { Critters.mermaidOnRock(scale: 0.55, hair: 0) }
        mermaid.position = CGPoint(x: 250, y: 170)
        mermaid.setScale(0.55)
        mermaid.zPosition = 20
        let lion = claim("sealion") { Critters.seaLion(scale: 0.5) { [weak self] p, parent in self?.oink(at: p, in: parent) } }
        lion.position = CGPoint(x: 1700, y: 210)
        lion.setScale(0.5)
        lion.zPosition = 45
        seaLion = lion
        let fin0 = claim("fin-0") { Critters.sharkFin(from: 80, to: 1840, y: 130, scale: 0.8) }
        fin0.position.y = 130
        fin0.zPosition = 55
        let fin1 = claim("fin-1") { Critters.sharkFin(from: 100, to: 1800, y: 470, scale: 0.45) }
        fin1.position.y = 470
        fin1.zPosition = -40
        _ = fx

        // Antics keep each pirate at its depth on the island's face.
        let antics = Antics(scene: self, xRange: walkRange, kinds: Antics.classic) { [weak self] p, x in
            guard let self else { return 0 }
            return self.groundY(x, depth: self.depth(of: p))
        }
        antics.trees = [
            Antics.Tree(x: islandOrigin.x + 262, baseY: surfaceY(islandOrigin.x + 262), topY: surfaceY(islandOrigin.x + 262) + 210, z: -5),
            Antics.Tree(x: islandOrigin.x + 776, baseY: surfaceY(islandOrigin.x + 776), topY: surfaceY(islandOrigin.x + 776) + 170, z: -5),
        ]
        antics.fishingSpots = [
            Antics.FishingSpot(point: CGPoint(x: 540, y: surfaceY(540)), facing: -1, depth: 90),
            Antics.FishingSpot(point: CGPoint(x: 1380, y: surfaceY(1380)), facing: 1, depth: 90),
        ]
        antics.fires = [fire]
        self.antics = antics
    }

    /// Newcomers would have to run across the water, so they leap onto the island instead.
    override var entersByWalking: Bool { false }

    /// Different spread every time the island comes up.
    private let layoutSeed = UInt64.random(in: 0...UInt64.max / 2)

    override func place(_ pirate: PirateNode, index: Int, total: Int) {
        if index < islandCapacity {
            // Spread over the whole island: each pirate gets its own strip across it (shuffled, so crew
            // neighbors don't stand side by side) and alternates between the back and front half of the face.
            var strips = Array(0..<islandCapacity)
            var rng = SplitMix64(seed: layoutSeed)
            strips.shuffle(using: &rng)
            let w = (walkRange.upperBound - walkRange.lowerBound) / CGFloat(islandCapacity)
            let x = walkRange.lowerBound + w * (CGFloat(strips[index]) + .random(in: 0.2...0.8))
            let depth = (strips[index] % 2 == 0 ? 0 : 0.5) + CGFloat.random(in: 0.05...0.45)
            pirate.setScale(pirateScale)
            pirate.position = CGPoint(x: x, y: groundY(x, depth: depth))
            pirate.zPosition = 10 + CGFloat(index)
            content.addChild(pirate)
        } else {
            // Extra crew rides the ships (pirate scale is relative to the ship's scale).
            let ship = ships[index % ships.count]
            pirate.setScale(pirateScale / abs(ship.yScale))
            pirate.position = CGPoint(x: CGFloat.random(in: -110...110), y: ComicArt.shipDeckY - 6)
            pirate.zPosition = 5
            rocker(of: ship).addChild(pirate)
        }
    }

    private var islanders: [PirateNode] {
        pirates.filter { $0.parent === content && !$0.isJumping }
    }

    override func tick(dt: CGFloat) {
        animateSun(dt: dt)
        antics?.tick(dt: dt)
        let b = CGFloat(beat)
        let dip = 0.5 + 0.5 * cos(2 * .pi * (b - floor(b)))
        for ship in ships {
            let r = rocker(of: ship)
            let e = 0.6 + CGFloat(music.energy)
            r.zRotation = 0.05 * e * sin(b * .pi * 0.5)
            r.position.y = -16 * e * dip + 10 * sin(b * .pi)
            guard !isMoving(ship) else { continue }
            var dir = ship.userData?["dir"] as? CGFloat ?? 1
            ship.position.x += dir * dt * (50 + 70 * CGFloat(music.energy))
            if ship.position.x > size.width + 220 { dir = -1 } else if ship.position.x < -220 { dir = 1 }
            ship.userData?["dir"] = dir
            ship.xScale = dir * abs(ship.yScale)
        }
        for ship in ships { rocker(of: ship).childNode(withName: Self.djSignName)?.xScale = ship.xScale < 0 ? -1 : 1 }
        // Keep everyone on the sand (between the hilltop and the water's edge).
        for p in islanders where p.mount == nil && !p.aloft {
            let x = min(max(p.position.x, walkRange.lowerBound - 40), walkRange.upperBound + 40)
            p.position.x = x
            p.position.y = min(max(p.position.y, groundY(x, depth: 1)), surfaceY(x))
        }
    }

    override func handle(_ event: VisEvent) {
        let free = islanders.filter { !$0.isBusy && !$0.isMidAction }
        switch event {
        case .bar(let index):
            // Wander anywhere on the island: left, right, up to the hilltop or down to the water.
            for p in free where p.walkTarget == nil && Bool.random() {
                let x = antics?.freeX(for: p) ?? p.position.x
                p.walkSpeed = 60 + 60 * CGFloat(music.energy)
                p.walkTarget = CGPoint(x: x, y: groundY(x, depth: .random(in: 0...1)))
            }
            if let p = free.randomElement() {
                p.jump(to: p.position, height: 90, duration: 60 / music.bpm)
            }
            antics?.bar(pool: free, all: islanders)
            spawnLife(bar: index)
        case .beat(_, let inBar):
            antics?.beat()
            if inBar == 2 && music.energy > 0.6 { free.randomElement()?.randomizeMove() }
        case .kick where music.energy > 0.55 && Double.random(in: 0...1) < 0.12:
            let x = CGFloat.random(in: 150...1770)
            let fish = Critters.jumpingFish(from: CGPoint(x: x, y: .random(in: 60...300)), distance: .random(in: -220...220), height: 150, scale: 0.6)
            fish.zPosition = 40
            fx.addChild(fish)
        case .drop:
            for p in free {
                p.jump(to: p.position, height: 160, duration: 2 * 60 / music.bpm, spin: true)
            }
            for i in 0..<3 { jumpShark(delay: Double(i) * 0.4) }
            if let seaLion { Critters.seaLionFlip(seaLion) }
        default:
            break
        }
    }

    private func oink(at point: CGPoint, in parent: SKNode) {
        pop(["OINK!", "OINK OINK!", "ORF!"].randomElement()!, at: point, in: parent, scale: 0.55, color: .systemPink)
    }

    /// A shark leaps out of the open sea (left or right of the island).
    private func jumpShark(delay: TimeInterval = 0) {
        let x: CGFloat = Bool.random() ? .random(in: 120...560) : .random(in: 1360...1800)
        let shark = Critters.jumpingShark(from: CGPoint(x: x, y: .random(in: 90...330)), distance: .random(in: 220...340) * (x < 960 ? 1 : -1),
                                          height: 220, scale: 0.6)
        shark.zPosition = 42
        shark.isHidden = delay > 0
        fx.addChild(shark)
        if delay > 0 { shark.run(SKAction.sequence([SKAction.wait(forDuration: delay), SKAction.unhide()])) }
    }

    private func spawnLife(bar index: Int) {
        if Double.random(in: 0...1) < 0.3 { jumpShark() }
        if Double.random(in: 0...1) < 0.45 {
            let gull = Critters.flyer(.seagull, y: .random(in: 650...980), leftToRight: Bool.random(), scale: .random(in: 0.5...0.9), duration: .random(in: 7...11))
            gull.zPosition = -85
            fx.addChild(gull)
        }
        if index % 8 == 3 {
            let x: CGFloat = Bool.random() ? .random(in: 200...600) : .random(in: 1300...1700)
            let whale = Critters.whale(at: CGPoint(x: x, y: 200), scale: 0.55, facingRight: Bool.random())
            whale.zPosition = 30
            fx.addChild(whale)
        }
        if index % 16 == 9, Bool.random() {
            let dragon = Critters.dragon(y: 900, leftToRight: Bool.random(), scale: 0.45, duration: 11, breathe: false) { [weak self] p, parent, dir, z in
                self?.firePuff(at: p, in: parent, direction: dir, z: z)
            }
            dragon.zPosition = -85
            fx.addChild(dragon)
        }
        if index % 16 == 13 {
            let serpent = Critters.seaSerpent(y: .random(in: 120...220), leftToRight: Bool.random(), scale: 0.6, duration: 14)
            serpent.zPosition = 35
            fx.addChild(serpent)
        }
        if index % 16 == 5 {
            let phoenix = Critters.phoenix(y: .random(in: 760...900), leftToRight: Bool.random(), scale: 0.6, duration: 8)
            phoenix.zPosition = -84
            fx.addChild(phoenix)
        }
    }
}
