import DJAnimatorCore
import SpriteKit

// MARK: - Castle hall

/// Inside the haunted castle: a long hall with a roaring fireplace, moonlit windows, swinging chandeliers,
/// banners and dancing skeletons. Witches and dragons fly right through the hall.
final class CastleHallScene: HalloweenScene {
    override var floor: ClosedRange<CGFloat> { 70...250 }
    override var flyBand: ClosedRange<CGFloat> { 560...900 }
    override var flyerZ: CGFloat { -12 }
    override var gloom: CGFloat { 0.7 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 400, y: 400), zoom: 1.7), Shot(center: CGPoint(x: 1500, y: 400), zoom: 1.7),
         Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5), Shot(center: CGPoint(x: 960, y: 750), zoom: 1.6)]
    }

    private var chandeliers: [Critter] = []

    override func buildSet() {
        sky("hall", top: .rgb(0.04, 0.03, 0.15), bottom: .rgb(0.2, 0.1, 0.35), dot: .rgb(0.02, 0.01, 0.08))
        moon(at: CGPoint(x: 960, y: 820), scale: 0.6)
        let wall = prop("hall-wall", ComicArt.hallWall(), size: ComicArt.hallWallSize, at: CGPoint(x: 960, y: 270), scale: 1, grounded: false, z: -20)
        // The DJ's name on a banner hanging from the middle window's sill
        let sill = ComicArt.hallWindows[1]
        djSign(on: wall, at: CGPoint(x: sill.midX - ComicArt.hallWallSize.width / 2, y: sill.minY - 22), width: 400, height: 124, style: .cloth, mount: .ropes(8))
        prop("hall-floor", ComicArt.hallFloor(), size: ComicArt.hallFloorSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -19)
        prop("fireplace", ComicArt.fireplace(), size: ComicArt.fireplaceSize, at: CGPoint(x: 330, y: 240), scale: 0.75, grounded: false, z: -18)
        let fire = claim("hearth-fire") { Critters.bigFlame(scale: 0.8) }
        fire.position = CGPoint(x: 330, y: 255)
        fire.zPosition = -17.5
        light(0, at: CGPoint(x: 330, y: 330), color: .orange, radius: 420, strength: 0.6)
        for (i, x) in [760.0, 1160.0].enumerated() {
            prop("banner-\(i)", ComicArt.hallBanner(i), size: ComicArt.bannerSize, at: CGPoint(x: x, y: 640), scale: 0.9, grounded: false, z: -17)
        }
        for (i, x) in [180.0, 1740.0].enumerated() { torch(i, at: CGPoint(x: x, y: 600), scale: 0.9, z: -16) }
        chandeliers = [560.0, 1360.0].enumerated().map { i, x in
            let ch = claim("chandelier-\(i)") { () -> Critter in
                let s = SKSpriteNode(texture: ComicArt.chandelier(), size: ComicArt.chandelierSize)
                s.anchorPoint = CGPoint(x: 0.5, y: 1)
                for tip in ComicArt.chandelierCandles {
                    let f = SKSpriteNode(texture: ComicArt.flame(), size: ComicArt.flameSize)
                    f.anchorPoint = CGPoint(x: 0.5, y: 0.05)
                    f.position = tip
                    f.setScale(0.45)
                    s.addChild(f)
                }
                let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 500, height: 300))
                glow.color = .orange; glow.colorBlendFactor = 1; glow.blendMode = .add; glow.alpha = 0.45
                glow.position = CGPoint(x: 0, y: -200)
                glow.zPosition = 500
                s.addChild(glow)
                return Critters.swinging(s, amplitude: 0.06, beatsPerSwing: 4)
            }
            ch.position = CGPoint(x: x, y: 1090)
            ch.setScale(0.8)
            ch.zPosition = 250
            return ch
        }
        skeletons([(CGPoint(x: 600, y: 170), 0.55), (CGPoint(x: 1560, y: 120), 0.6)])
        pumpkins([(CGPoint(x: 120, y: 60), 0.6), (CGPoint(x: 1820, y: 40), 0.65), (CGPoint(x: 1000, y: 230), 0.45)])
        ghosts(2, y: 450...700, z: 60)
        fogBanks([(y: 30, z: 47, alpha: 0.35, scale: 1.2), (y: 200, z: 5, alpha: 0.3, scale: 1)], tint: NSColor(srgbRed: 0.6, green: 0.5, blue: 0.8, alpha: 1))
        crowsOn([CGPoint(x: 1360, y: 290 + 270)], z: -19.5)
        // Banquet tables to dance on, sized for their depth on the floor.
        tables = [(CGPoint(x: 800, y: 175), 0.82), (CGPoint(x: 1250, y: 95), 0.92)].enumerated().map { i, t in
            prop("table-\(i)", ComicArt.banquetTable(), size: ComicArt.tableSize, at: t.0, scale: t.1)
        }
    }

    // MARK: Dancing on the tables

    /// Who's (going) up on which table, and for how many more bars.
    private final class TableDance {
        let table: SKSpriteNode
        weak var pirate: PirateNode?
        var bars: Int
        var up = false
        init(table: SKSpriteNode, pirate: PirateNode, bars: Int) { self.table = table; self.pirate = pirate; self.bars = bars }
    }
    private var tables: [SKSpriteNode] = []
    private var tableDances: [TableDance] = []

    /// A spot on the table top (scene coordinates) at `u` (-1 = left end, 1 = right end).
    private func tableSpot(_ table: SKSpriteNode, _ u: CGFloat) -> CGPoint {
        CGPoint(x: table.position.x + u * ComicArt.tableTopHalfWidth * 0.8 * table.yScale,
                y: table.position.y + (ComicArt.tableTopY - 6) * table.yScale)
    }

    /// Every bar: those whose time is up jump down; now and then someone walks to a table and climbs up.
    private func updateTableDances() {
        tableDances.removeAll { d in
            guard let p = d.pirate, p.parent === content, p.antic === d else { return true }
            guard d.up, !p.isJumping else { return false }
            d.bars -= 1
            guard d.bars <= 0 else { return false }
            // Down in front of the table, then free again.
            let s = abs(p.yScale)
            let x = min(walkRange.upperBound, max(walkRange.lowerBound, p.position.x + .random(in: -90...90)))
            p.jump(to: CGPoint(x: x, y: max(floor.lowerBound, d.table.position.y - .random(in: 15...45))), height: 110 * s,
                   duration: 0.55, spin: Bool.random()) { [weak p] in
                p?.aloft = false
                if p?.antic === d { p?.antic = nil }
            }
            return true
        }
        for table in tables {
            let count = tableDances.filter { $0.table === table }.count
            guard count < 3, Double.random(in: 0...1) < (count == 0 ? 0.45 : 0.25) else { continue }
            let near = free.filter { $0.walkTarget == nil && !$0.aloft }
                .min { abs($0.position.x - table.position.x) < abs($1.position.x - table.position.x) }
            guard let p = near else { continue }
            // A free end of the table (away from whoever's already up there).
            let taken = tableDances.filter { $0.table === table }.compactMap { $0.pirate?.position.x }
            let u = [-0.85, -0.3, 0.3, 0.85].map { CGFloat($0) }.max { a, b in
                let da = taken.map { abs(tableSpot(table, a).x - $0) }.min() ?? 999
                let db = taken.map { abs(tableSpot(table, b).x - $0) }.min() ?? 999
                return da < db
            }!
            let spot = tableSpot(table, u)
            let d = TableDance(table: table, pirate: p, bars: .random(in: 4...10))
            tableDances.append(d)
            p.antic = d
            p.walkSpeed = 240
            p.walkTarget = CGPoint(x: spot.x, y: max(floor.lowerBound, table.position.y - 20))
            p.onArrive = { [weak p] in
                guard let p, p.antic === d else { return }
                let s = abs(p.yScale)
                p.jump(to: spot, height: 90 * s, duration: 0.5) { [weak p] in
                    guard let p, p.antic === d else { return }
                    p.aloft = true
                    d.up = true
                    p.want([.hop, .armsUp, .twist, .hiphop, .headbang].randomElement()!)
                }
            }
        }
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        // Up there they're drawn right in front of their table (the depth sort skips them).
        for d in tableDances where d.up {
            d.pirate?.zPosition = d.table.zPosition + 0.0004
        }
    }

    override func handle(_ event: VisEvent) {
        super.handle(event)
        switch event {
        case .drop: showBurst("MWAHAHA!")
        case .bar: updateTableDances()
        case .beat:
            // On the table they stomp along: a little hop on every other beat.
            for d in tableDances where d.up {
                guard let p = d.pirate, !p.isJumping, Bool.random() else { continue }
                p.jump(to: p.position, height: 50 * abs(p.yScale), duration: 0.3)
            }
        default: break
        }
    }
}

// MARK: - Magic forest

/// A crooked forest with faces in the trees, glowing toadstools, will-o'-the-wisps, an owl and a
/// bubbling cauldron in a clearing. Folks climb the trees and dig for treasure.
final class MagicForestScene: HalloweenScene {
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 40...300 }
    override var gloom: CGFloat { 0.6 }
    override var anticKinds: [Antics.Kind] { [.chase, .carry, .duel, .toast, .scare, .shootout, .pairDance, .dig, .climb] }
    override var trees: [Antics.Tree] {
        [Antics.Tree(x: 240, baseY: 300, topY: 520, z: -24), Antics.Tree(x: 1690, baseY: 300, topY: 520, z: -24)]
    }
    override var flyerZ: CGFloat { -45 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 380), zoom: 1.6), Shot(center: CGPoint(x: 350, y: 380), zoom: 1.8),
         Shot(center: CGPoint(x: 1570, y: 380), zoom: 1.8), Shot(center: CGPoint(x: 960, y: 700), zoom: 1.5)]
    }

    override func buildSet() {
        sky("forest", top: .rgb(0.03, 0.08, 0.15), bottom: .rgb(0.1, 0.35, 0.4), dot: .rgb(0.02, 0.05, 0.1))
        moon(at: CGPoint(x: 1450, y: 880), scale: 1.1)
        var rng = SplitMix64(seed: 77)
        for i in 0..<26 {
            let star = claim("star-\(i)") { Critters.twinklingStar(scale: 0.4 + CGFloat(rng.next() % 50) / 100) }
            star.position = CGPoint(x: CGFloat(rng.next() % 1920), y: 700 + CGFloat(rng.next() % 380))
            star.zPosition = -96
        }
        // Back row of trees, dark against the sky
        for (i, x) in [90.0, 520.0, 820.0, 1130.0, 1420.0, 1830.0].enumerated() {
            let t = prop("btree-\(i)", ComicArt.spookyTree(i % 2), size: ComicArt.spookyTreeSize, at: CGPoint(x: x, y: 330), scale: 0.62,
                         grounded: false, z: -40, flipped: i % 2 == 1)
            t.color = NSColor(srgbRed: 0.1, green: 0.1, blue: 0.25, alpha: 1)
            t.colorBlendFactor = 0.55
        }
        prop("forest-ground", ComicArt.forestGround(), size: ComicArt.forestGroundSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -30)
        // Climbing trees on both sides of the clearing, big ones in front at the edges
        for (i, (x, s, y, z)) in [(240.0, 0.7, 300.0, -24.0), (1690.0, 0.7, 300.0, -24.0), (-40.0, 1.3, -20.0, 48.0), (1980.0, 1.3, -20.0, 48.0)].enumerated() {
            prop("ftree-\(i)", ComicArt.spookyTree(i % 2), size: ComicArt.spookyTreeSize, at: CGPoint(x: x, y: y), scale: s, grounded: false, z: z, flipped: i % 2 == 1)
        }
        let owl = claim("owl") { Critters.owl(scale: 0.5) }
        owl.position = CGPoint(x: 1690 - 70, y: 300 + 560 * 0.7 - 30)
        owl.zPosition = -23
        let cauldron = claim("cauldron") { Critters.cauldron(scale: 0.6) }
        cauldron.position = CGPoint(x: 960, y: 270)
        cauldron.zPosition = 20
        light(0, at: CGPoint(x: 960, y: 380), color: ComicArt.Spooky.slime, radius: 340, strength: 0.4)
        for (i, (x, y, k)) in [(420.0, 60.0, 0), (560.0, 250.0, 1), (1380.0, 220.0, 2), (1560.0, 40.0, 0), (130.0, 200.0, 1), (1800.0, 180.0, 2)].enumerated() {
            prop("mushroom-\(i)", ComicArt.mushroom(k), size: ComicArt.mushroomSize, at: CGPoint(x: x, y: y), scale: 0.6 + 0.2 * CGFloat(i % 2))
            let color: NSColor = [.purple, .cyan, .red][k]
            light(1 + i, at: CGPoint(x: x, y: y + 50), color: color, radius: 120, strength: 0.45)
        }
        let wisps = claim("wisps") { Critters.wisps(count: 14, area: CGRect(x: 100, y: 120, width: 1720, height: 600), color: NSColor(srgbRed: 0.6, green: 1, blue: 0.7, alpha: 1)) }
        wisps.position = .zero
        wisps.zPosition = 476
        skeletons([(CGPoint(x: 700, y: 290), 0.4)])
        pumpkins([(CGPoint(x: 300, y: 30), 0.6), (CGPoint(x: 1250, y: 280), 0.4), (CGPoint(x: 1700, y: 100), 0.55)])
        ghosts(1, y: 500...750, z: -35)
        fogBanks([(y: 300, z: -29, alpha: 0.6, scale: 1.4), (y: 160, z: 8, alpha: 0.35, scale: 1.1), (y: 20, z: 47, alpha: 0.45, scale: 1.3)],
                 tint: NSColor(srgbRed: 0.5, green: 0.9, blue: 0.8, alpha: 1))
        crowsOn([CGPoint(x: 240 + 90, y: 300 + 520 * 0.7)], z: -23)
    }
}

// MARK: - Graveyard

/// Full moon over the graveyard: crooked tombstones, a crypt, an iron fence, crows on a dead tree.
/// Skeletons climb out of their graves and dance; the crew digs (with shovels) and ghosts drift by.
final class GraveyardScene: HalloweenScene {
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 30...300 }
    override var gloom: CGFloat { 0.7 }
    override var anticKinds: [Antics.Kind] { [.chase, .carry, .duel, .toast, .scare, .shootout, .pairDance, .dig] }
    override var flyerZ: CGFloat { -60 }
    override var spiderDrops: Bool { false }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 420, y: 420), zoom: 1.7), Shot(center: CGPoint(x: 1500, y: 700), zoom: 1.6),
         Shot(center: CGPoint(x: 960, y: 300), zoom: 1.6), Shot(center: CGPoint(x: 1550, y: 300), zoom: 1.8)]
    }

    private var risen = 0

    override func buildSet() {
        sky("graveyard", top: .rgb(0.02, 0.03, 0.12), bottom: .rgb(0.15, 0.2, 0.35), dot: .rgb(0.01, 0.02, 0.08))
        moon(at: CGPoint(x: 1500, y: 800), scale: 1.7)
        clouds(4, minY: 820, maxY: 1000, tint: NSColor(srgbRed: 0.35, green: 0.35, blue: 0.5, alpha: 1))
        prop("fence", ComicArt.fence(), size: ComicArt.fenceSize, at: CGPoint(x: 960, y: 335), scale: 1, grounded: false, z: -38).xScale = 4.9
        prop("crypt", ComicArt.crypt(), size: ComicArt.cryptSize, at: CGPoint(x: 360, y: 320), scale: 0.85, grounded: false, z: -36)
        prop("dead-tree", ComicArt.spookyTree(1), size: ComicArt.spookyTreeSize, at: CGPoint(x: 1640, y: 320), scale: 0.8, grounded: false, z: -37)
        prop("grave-ground", ComicArt.graveGround(), size: ComicArt.graveGroundSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -30)
        // Back row of graves behind the crew; a few in the crowd
        for (i, (x, y, s)) in [(640.0, 320.0, 0.5), (820.0, 330.0, 0.45), (1060.0, 325.0, 0.5), (1260.0, 318.0, 0.48),
                               (180.0, 140.0, 0.7), (1800.0, 160.0, 0.7), (900.0, 200.0, 0.6), (1450.0, 60.0, 0.75)].enumerated() {
            prop("tomb-\(i)", ComicArt.tombstone(i), size: ComicArt.tombstoneSize, at: CGPoint(x: x, y: y), scale: s, grounded: i >= 4, z: i >= 4 ? 20 : -29)
        }
        light(0, at: CGPoint(x: 360, y: 400), color: NSColor(srgbRed: 0.6, green: 0.7, blue: 1, alpha: 1), radius: 260, strength: 0.25)
        // Grave candles flickering on the graves
        for (i, (x, y)) in [(180.0, 140.0), (900.0, 200.0), (1800.0, 160.0)].enumerated() {
            light(1 + i, at: CGPoint(x: x + 50, y: y + 30), color: .red, radius: 110, strength: 0.55)
        }
        skeletons([(CGPoint(x: 520, y: 120), 0.5), (CGPoint(x: 1300, y: 230), 0.45), (CGPoint(x: 1650, y: 40), 0.55)])
        pumpkins([(CGPoint(x: 100, y: 40), 0.65), (CGPoint(x: 1100, y: 30), 0.5), (CGPoint(x: 760, y: 290), 0.4)])
        ghosts(3, y: 380...700, z: -32)
        fogBanks([(y: 320, z: -31, alpha: 0.7, scale: 1.5), (y: 140, z: 8, alpha: 0.4, scale: 1.2), (y: 10, z: 47, alpha: 0.5, scale: 1.4)])
        crowsOn([CGPoint(x: 1640 - 90, y: 320 + 560 * 0.8), CGPoint(x: 1640 + 110, y: 320 + 520 * 0.8), CGPoint(x: 360, y: 320 + 420 * 0.85)], z: -36.5)
    }

    /// A skeleton climbs out of the ground, dances a while and sinks back in.
    private func riseSkeleton() {
        guard risen < 4 else { return }
        risen += 1
        let x = CGFloat.random(in: walkRange)
        let y = CGFloat.random(in: floor)
        let s = Critters.skeletonDancer(scale: scale(atY: y) * 0.8, style: .random(in: 0..<3), rise: true)
        s.position = CGPoint(x: x, y: y)
        s.zPosition = 20
        fx.addChild(s)
        puff(at: s.position, in: fx, scale: 0.6)
        pop("RATTLE!", at: s.position + CGPoint(x: 0, y: 160), in: fx, scale: 0.55, color: ComicArt.Costumes.bone)
        s.run(SKAction.sequence([SKAction.wait(forDuration: .random(in: 14...24)), SKAction.fadeOut(withDuration: 0.8), SKAction.removeFromParent()])) { [weak self] in
            self?.risen -= 1
        }
    }

    override func spawnLife(bar index: Int) {
        super.spawnLife(bar: index)
        if index % 2 == 0 || Double.random(in: 0...1) < 0.3 { riseSkeleton() }
    }

    override func handle(_ event: VisEvent) {
        super.handle(event)
        if case .drop = event { riseSkeleton(); riseSkeleton() }
    }
}

// MARK: - Dungeon

/// The torture dungeon (cartoon style): brick walls, shackles, a stretching rack, an iron maiden,
/// cages swinging from the ceiling, torches everywhere, slime, straw and lots of spiders.
final class DungeonScene: HalloweenScene {
    override var floor: ClosedRange<CGFloat> { 40...240 }
    override var gloom: CGFloat { 0.85 }
    override var flyBand: ClosedRange<CGFloat> { 520...820 }
    override var flyerZ: CGFloat { -12 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 400, y: 380), zoom: 1.7), Shot(center: CGPoint(x: 1550, y: 380), zoom: 1.7),
         Shot(center: CGPoint(x: 960, y: 650), zoom: 1.6), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }

    override func buildSet() {
        sky("dungeon", top: .rgb(0.02, 0.02, 0.1), bottom: .rgb(0.1, 0.1, 0.25), dot: .rgb(0.01, 0.01, 0.05))
        moon(at: CGPoint(x: 960, y: 930), scale: 0.45)
        prop("dungeon-wall", ComicArt.dungeonWall(), size: ComicArt.dungeonWallSize, at: CGPoint(x: 960, y: 250), scale: 1, grounded: false, z: -20)
        prop("dungeon-floor", ComicArt.dungeonFloor(), size: ComicArt.dungeonFloorSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -19)
        prop("iron-maiden", ComicArt.ironMaiden(), size: ComicArt.ironMaidenSize, at: CGPoint(x: 1590, y: 250), scale: 0.95, grounded: false, z: -18)
        prop("rack", ComicArt.rack(), size: ComicArt.rackSize, at: CGPoint(x: 330, y: 230), scale: 0.8, grounded: false, z: -18)
        for (i, (x, y)) in [(160.0, 30.0), (1780.0, 60.0), (1100.0, 230.0)].enumerated() {
            prop("barrel-\(i)", ComicArt.barrel(), size: ComicArt.barrelSize, at: CGPoint(x: x, y: y), scale: 1.1)
        }
        for (i, (x, y)) in [(700.0, 30.0), (1350.0, 220.0)].enumerated() {
            prop("bones-\(i)", ComicArt.bonePile(), size: ComicArt.bonePileSize, at: CGPoint(x: x, y: y), scale: 0.7)
        }
        for (i, x) in [620.0, 1300.0].enumerated() {
            let cage = claim("cage-\(i)") { () -> Critter in
                let s = SKSpriteNode(texture: ComicArt.cage(), size: ComicArt.cageSize)
                s.anchorPoint = CGPoint(x: 0.5, y: 1)
                // The skeleton sits behind the bars, on the cage floor.
                let sk = Critters.cagedSkeleton()
                sk.position = CGPoint(x: 0, y: -ComicArt.cageSize.height + 22)
                sk.setScale(0.78)
                sk.zPosition = -10
                s.addChild(sk)
                return Critters.swinging(s, amplitude: 0.1, beatsPerSwing: 2)
            }
            cage.position = CGPoint(x: x, y: 1090)
            cage.setScale(0.9)
            cage.zPosition = 240
        }
        for (i, x) in [140.0, 520.0, 1400.0, 1780.0].enumerated() { torch(i, at: CGPoint(x: x, y: 520), scale: 0.85, z: -16) }
        light(4, at: CGPoint(x: 960, y: 640), color: NSColor(srgbRed: 0.6, green: 0.7, blue: 1, alpha: 1), radius: 260, strength: 0.3)
        skeletons([(CGPoint(x: 330, y: 250), 0.42)]) // dancing in the alcove behind the rack
        pumpkins([(CGPoint(x: 950, y: 40), 0.55), (CGPoint(x: 1650, y: 230), 0.4)])
        ghosts(1, y: 420...640, z: -15)
        cobwebs(extra: [(CGPoint(x: 400, y: 1080), 0.7, false), (CGPoint(x: 1500, y: 1080), 0.7, true)])
        fogBanks([(y: 20, z: 47, alpha: 0.3, scale: 1.2)], tint: Spooky.slime)
    }

    private typealias Spooky = ComicArt.Spooky

    override func spawnLife(bar index: Int) {
        super.spawnLife(bar: index)
        if Double.random(in: 0...1) < 0.5 { spawnBigSpider() }
    }
}

// MARK: - Hell

/// Down in hell: a lava lake under a red sky, black rock spires and the devil's gate, flames licking up
/// on the beat, lava bubbles, bones, and dragons with crew faces breathing fire everywhere.
final class HellScene: HalloweenScene {
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 30...240 }
    override var gloom: CGFloat { 0.45 }
    override var spiderDrops: Bool { false }
    override var flyerZ: CGFloat { -42 }
    override var burstWords: [String] { ["HELL YEAH!", "BURN!", "MWAHAHA!", "FIRE!", "BOO!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 600), zoom: 1.5), Shot(center: CGPoint(x: 450, y: 350), zoom: 1.7),
         Shot(center: CGPoint(x: 1450, y: 350), zoom: 1.7), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.4)]
    }

    override func buildSet() {
        sky("hell", top: .rgb(0.15, 0.0, 0.02), bottom: .rgb(0.9, 0.3, 0.05), dot: .rgb(0.08, 0, 0))
        let rocks = prop("hell-rocks", ComicArt.hellRocks(), size: ComicArt.hellRocksSize, at: CGPoint(x: 960, y: 300), scale: 1, grounded: false, z: -45)
        // The DJ's name on a scorched iron sign chained under the devil's gate
        djSign(on: rocks, at: CGPoint(x: 0, y: 446), width: 330, height: 108, style: .iron, mount: .ropes(116))
        sea("lava", y: 200, height: 160, z: -40, deep: .rgb(0.7, 0.05, 0.0), light: .rgb(1, 0.65, 0.1))
        prop("hell-ground", ComicArt.hellGround(), size: ComicArt.hellGroundSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -30)
        for (i, (x, s)) in [(120.0, 1.2), (560.0, 0.9), (1360.0, 0.9), (1800.0, 1.2)].enumerated() {
            let f = claim("hellfire-\(i)") { Critters.bigFlame(scale: s) }
            f.position = CGPoint(x: x, y: 280)
            f.setScale(s)
            f.zPosition = -29
            light(i, at: CGPoint(x: x, y: 340), color: .orange, radius: 300, strength: 0.5)
        }
        light(4, at: CGPoint(x: 960, y: 520), color: .red, radius: 420, strength: 0.4)
        for (i, (x, y)) in [(300.0, 40.0), (1650.0, 200.0), (980.0, 230.0)].enumerated() {
            prop("bones-\(i)", ComicArt.bonePile(), size: ComicArt.bonePileSize, at: CGPoint(x: x, y: y), scale: 0.7)
        }
        skeletons([(CGPoint(x: 760, y: 220), 0.45), (CGPoint(x: 1180, y: 220), 0.45)])
        pumpkins([(CGPoint(x: 1450, y: 30), 0.55)])
        fogBanks([(y: 260, z: -35, alpha: 0.4, scale: 1.3)], tint: NSColor(srgbRed: 1, green: 0.35, blue: 0.1, alpha: 1))
    }

    /// Lava burps up a bubble somewhere on the lake.
    private func lavaBubble() {
        let b = SKSpriteNode(texture: ComicArt.slimeBubble(), size: ComicArt.slimeBubbleSize)
        b.color = .orange
        b.colorBlendFactor = 0.9
        b.position = CGPoint(x: .random(in: 60...1860), y: .random(in: 250...330))
        b.zPosition = -39
        b.setScale(0.3)
        fx.addChild(b)
        b.run(SKAction.sequence([
            SKAction.scale(to: .random(in: 1...1.8), duration: 0.5),
            SKAction.group([SKAction.scale(to: 2.4, duration: 0.08), SKAction.fadeOut(withDuration: 0.08)]),
            SKAction.removeFromParent(),
        ]))
    }

    private var devilOut = false
    /// Debug: DJANIMATOR_DEVIL=1 sends the devil out every four bars.
    private static let debugDevil = ProcessInfo.processInfo.environment["DJANIMATOR_DEVIL"] != nil

    /// The devil stomps in, laughs with his trident up (flames burst from the ground, the crew runs) and leaves.
    private func devil() {
        guard !devilOut else { return }
        devilOut = true
        let fromLeft = Bool.random()
        let d = Critters.devil(fromLeft: fromLeft, groundY: 26, scale: 0.8) { [weak self] mouth in
            guard let self else { return }
            self.pop("MWAHAHA!", at: mouth, in: self.fx, scale: 1.3, color: .systemRed)
            for i in 0..<6 {
                let x = mouth.x + CGFloat(i - 3) * 110 + .random(in: -30...30)
                self.firePuff(at: CGPoint(x: x, y: .random(in: 40...200)), in: self.fx, direction: 0, z: 46)
            }
            for p in self.pirates where p.parent === self.content && !p.isBusy && !p.isJumping && abs(p.position.x - mouth.x) < 700 {
                p.walkSpeed = 460
                p.walkTarget = CGPoint(x: fromLeft ? .random(in: 1200...1780) : .random(in: 140...720), y: p.position.y)
                p.jump(to: p.position, height: 60 * p.yScale / 0.5, duration: 0.3)
            }
        }
        d.zPosition = 20
        fx.addChild(d)
        content.run(SKAction.sequence([SKAction.wait(forDuration: 10), SKAction.run { [weak self] in self?.devilOut = false }]))
    }

    override func spawnLife(bar index: Int) {
        super.spawnLife(bar: index)
        if index % 4 == 1 { spawnDragon() }
        if index % 16 == 6 || (Self.debugDevil && index % 4 == 2) { devil() }
    }

    override func handle(_ event: VisEvent) {
        super.handle(event)
        switch event {
        case .beat:
            lavaBubble()
            if music.energy > 0.5 { lavaBubble() }
        case .drop:
            for _ in 0..<2 { spawnDragon(z: 60) }
            showBurst("HELL YEAH!")
        default:
            break
        }
    }
}
