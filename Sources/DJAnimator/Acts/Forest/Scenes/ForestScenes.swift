import DJAnimatorCore
import SpriteKit

/// What every Baumhaus set shares: tree folk with crew faces on the decks and strolling through, butterflies,
/// leaves raining on the drop, everybody cheering, the crew doing the same move together now and then.
class ForestScene: FairyScene {
    override var gloom: CGFloat { 0.06 }
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 40...260 }
    override var flyerZ: CGFloat { -42 }
    override var anticKinds: [Antics.Kind] { [.chase, .carry, .toast, .pairDance] }
    override var burstWords: [String] { ["SICK NATURE!", "WALDPARTY!", "BAUMSTARK!", "RAUSCH DER BLÄTTER!", "HOLZ IN DER HÜTTE!", "UGA UGA!"] }
    override var capacity: Int { 26 }
    var strollers: Int { 6 }
    var butterflies: Bool { true }
    /// The hat the village folk wear in this set (nil = their own mix).
    var folkHat: Int? { nil }
    /// What rains down on the drop.
    var dropRain: [(SKTexture, CGSize)] { (0..<3).map { (ComicArt.fallingLeaf($0), ComicArt.leafSize) } }

    private var walkers: [Critter] = []
    /// The village people with a fixed place (decks, booth, swings); they cheer on the drop.
    var locals: [Critter] = []
    private var cheerUntil = 0.0

    func ground(_ kind: Int) {
        prop("forest-floor-\(kind)", ComicArt.forestFloor(kind), size: ComicArt.forestFloorSize, at: CGPoint(x: 960, y: -80), scale: 1, grounded: false, z: groundZ)
    }

    func backdrop(_ kind: Int, y: CGFloat = 200) {
        prop("forest-back-\(kind)", ComicArt.forestBack(kind), size: ComicArt.forestBackSize, at: CGPoint(x: 960, y: y), scale: 1, grounded: false, z: -60)
    }

    @discardableResult
    func put(_ key: String, at p: CGPoint, z: CGFloat, scale: CGFloat? = nil, _ make: () -> Critter) -> Critter {
        let c = claim(key, make)
        c.position = p
        c.zPosition = z
        if let scale { c.setScale(scale) }
        return c
    }

    /// A lantern garland strung from `a` to `b` (both ends tied to something in the set), sagging by `sag`.
    /// `key` should be unique to the set, as the wire's shape is fixed when it's made.
    @discardableResult
    func garland(_ key: String, from a: CGPoint, to b: CGPoint, sag: CGFloat = 80, z: CGFloat, lanternScale: CGFloat = 0.8) -> Critter {
        put("garland-\(key)", at: a, z: z) { Critters.garland(span: CGVector(dx: b.x - a.x, dy: b.y - a.y), sag: sag, lanternScale: lanternScale) }
    }

    /// A tree house on a deck; returns the deck's height (where people stand).
    @discardableResult
    func treehouse(_ key: String, kind: Int, at p: CGPoint, scale: CGFloat, z: CGFloat, night: Bool = false, flipped: Bool = false) -> CGFloat {
        prop(key, ComicArt.treehouse(kind, night: night), size: ComicArt.treehouseSize, at: p, scale: scale, grounded: false, z: z, flipped: flipped)
        return p.y + (ComicArt.treehouseDeck - 4) * scale
    }

    /// Tree folk dancing on a deck (they stay put; each wears a crew face).
    func deckFolk(_ key: String, at xs: [CGFloat], y: CGFloat, scale: CGFloat, z: CGFloat) {
        for (i, x) in xs.enumerated() {
            let c = put("\(key)-\(i)", at: CGPoint(x: x, y: y), z: z + CGFloat(i) * 0.01, scale: scale) { Critters.treeFolk(scale: scale, hat: folkHat) }
            c.zRotation = 0
            c.depth = .none
            c.xScale = (i % 2 == 0 ? 1 : -1) * abs(c.xScale)
            if !locals.contains(where: { $0 === c }) { locals.append(c) }
        }
    }

    // MARK: Life

    /// Someone from the village walks through, often stopping to dance for a few bars.
    private func stroll() {
        walkers.removeAll { $0.parent == nil }
        guard walkers.count < strollers else { return }
        let ltr = Bool.random(), y = CGFloat.random(in: floor.lowerBound + 40...floor.upperBound)
        let r = Critters.treeFolk(scale: 1, hat: folkHat)
        r.position = CGPoint(x: ltr ? -90 : size.width + 90, y: y)
        r.zPosition = 20
        r.flag = true
        fit(r, size: 0.92)
        fx.addChild(r)
        walkers.append(r)
        let exit = CGPoint(x: ltr ? size.width + 110 : -110, y: y), speed = CGFloat.random(in: 100...170)
        let leave: () -> Void = { [weak self, weak r] in
            guard let self, let r else { return }
            r.flag = true
            self.move(r, to: exit, speed: speed, size: 0.92) { [weak r] in r?.removeFromParent() }
        }
        move(r, to: CGPoint(x: .random(in: 250...1670), y: y), speed: speed, size: 0.92) { [weak r, weak self] in
            guard let r, let self else { return }
            r.flag = false
            r.run(SKAction.sequence([SKAction.wait(forDuration: self.barSeconds * Double.random(in: 2...5)), SKAction.run(leave)]))
        }
    }

    private func flutter() {
        let b = Critters.butterfly(leftToRight: Bool.random(), y: .random(in: 380...900), scale: .random(in: 0.6...1), duration: .random(in: 8...13))
        b.zPosition = flyerZ + 30
        fx.addChild(b)
    }

    func cheer(bars: Double) {
        cheerUntil = beat + bars * 4
        for c in locals + walkers where c.mode == 0 { c.mode = 1 }
    }

    private func together(_ move: PirateNode.Move) { for p in free { p.want(move) } }

    override func moves(for vibe: Vibe) -> [PirateNode.Move] {
        switch vibe {
        case .chill: [.sway, .headbang, .drink, .sway]
        case .build: [.hop, .armsUp, .hiphop, .twist]
        case .drop: [.hop, .armsUp, .twist, .salto, .hiphop, .handstand]
        case .breakdown: [.sway, .armsUp, .handstand]
        }
    }

    /// This set's own happenings, every bar.
    func happening(bar index: Int) {}
    /// This set's big moment on a drop.
    func onDrop() {}

    override func spawnLife(bar index: Int) {
        stroll()
        if Double.random(in: 0...1) < 0.6 { stroll() }
        if butterflies, Double.random(in: 0...1) < 0.35 { flutter() }
        if index % 8 == 4 { together([.armsUp, .hiphop, .twist, .hop].randomElement()!) }
        happening(bar: index)
    }

    override func dropLife() {
        cheer(bars: 4)
        together([.armsUp, .hop].randomElement()!)
        rain(dropRain, count: 40, scale: 0.8...1.8)
        onDrop()
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        if cheerUntil > 0, beat > cheerUntil {
            cheerUntil = 0
            for c in locals + walkers where c.mode == 1 { c.mode = 0 }
        }
    }
}

// MARK: - The tree-house village

/// Daytime in the village: two giant trees with houses, a little one in the middle, a rope bridge, a rope ladder
/// and a zip line down to the meadow. Everyone up there dances, someone whizzes down the zip line every few bars.
final class TreeVillageScene: ForestScene {
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 360, y: 640), zoom: 1.9), Shot(center: CGPoint(x: 1590, y: 720), zoom: 1.9),
         Shot(center: CGPoint(x: 820, y: 640), zoom: 1.7), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private let zipFrom = CGPoint(x: 1700, y: 870), zipTo = CGPoint(x: 1120, y: 420)

    override func buildSet() {
        sky("baumdorf", top: .rgb(0.45, 0.75, 0.98), bottom: .rgb(0.85, 0.95, 1), dot: .rgb(0.7, 0.88, 1))
        clouds(4, minY: 820, maxY: 1000)
        backdrop(0)
        ground(0)
        prop("tree-mid", ComicArt.bigTree(1), size: ComicArt.bigTreeSize, at: CGPoint(x: 900, y: 300), scale: 0.62, grounded: false, z: -50)
        let midDeck = treehouse("house-mid", kind: 2, at: CGPoint(x: 900, y: 600), scale: 0.55, z: -49)
        prop("tree-l", ComicArt.bigTree(0), size: ComicArt.bigTreeSize, at: CGPoint(x: 330, y: 290), scale: 0.88, grounded: false, z: -40)
        prop("tree-r", ComicArt.bigTree(0), size: ComicArt.bigTreeSize, at: CGPoint(x: 1600, y: 290), scale: 0.9, grounded: false, z: -40, flipped: true)
        let leftDeck = treehouse("house-l", kind: 0, at: CGPoint(x: 330, y: 560), scale: 0.8, z: -38)
        let rightDeck = treehouse("house-r", kind: 3, at: CGPoint(x: 1600, y: 640), scale: 0.8, z: -38, flipped: true)
        // Rope bridge from the left deck to the middle one
        let bridge = prop("bridge", ComicArt.ropeBridge(), size: ComicArt.ropeBridgeSize, at: CGPoint(x: 690, y: leftDeck - 110 * 0.6), scale: 0.6, grounded: false, z: -39)
        bridge.xScale = 0.62
        prop("ladder", ComicArt.ropeLadder(), size: ComicArt.ropeLadderSize, at: CGPoint(x: 140, y: leftDeck - ComicArt.ropeLadderSize.height * 0.75), scale: 0.75, grounded: false, z: -39)
        // The zip line
        let cable = claim("zip-cable") { () -> SKShapeNode in
            let p = CGMutablePath()
            p.move(to: zipFrom); p.addLine(to: zipTo)
            let s = SKShapeNode(path: p)
            s.strokeColor = NSColor(white: 0.15, alpha: 1)
            s.lineWidth = 4
            return s
        }
        cable.zPosition = -37
        let post = claim("zip-pole") { () -> SKSpriteNode in
            let s = SKSpriteNode(color: NSColor(srgbRed: 0.38, green: 0.22, blue: 0.12, alpha: 1), size: CGSize(width: 18, height: 170))
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            return s
        }
        post.position = zipTo + CGPoint(x: 0, y: -160)
        post.zPosition = -37
        deckFolk("folk-l", at: [220, 340, 460], y: leftDeck, scale: 0.46, z: -37)
        deckFolk("folk-r", at: [1490, 1610, 1720], y: rightDeck, scale: 0.46, z: -37)
        deckFolk("folk-m", at: [850, 960], y: midDeck, scale: 0.34, z: -48)
        deckFolk("folk-bridge", at: [690], y: leftDeck - 24, scale: 0.38, z: -38.5)
        let owl = put("owl", at: CGPoint(x: 1840, y: 930), z: -36, scale: 0.7) { Critters.owl(scale: 0.7) }
        owl.xScale = -abs(owl.xScale)
        for (i, (x, y)) in [(70.0, 60.0), (1860.0, 80.0), (600.0, 20.0)].enumerated() {
            prop("shroom-\(i)", ComicArt.mushroom(i), size: ComicArt.mushroomSize, at: CGPoint(x: x, y: y), scale: 0.8)
        }
    }

    /// Someone whizzes down the zip line, lands on the meadow and dances off.
    private func zip() {
        let r = Critters.treeFolk(scale: 0.5)
        r.mode = 5
        r.depth = .none
        r.zPosition = -36
        let hang = CGPoint(x: 0, y: -262 * 0.5)
        r.position = zipFrom + hang
        r.xScale = -abs(r.xScale)
        fx.addChild(r)
        let ride = SKAction.move(to: zipTo + hang, duration: 2.2)
        ride.timingMode = .easeIn
        r.run(SKAction.sequence([ride, SKAction.run { [weak self, weak r] in
            guard let self, let r else { return }
            self.pop("JUHUUU!", at: self.zipTo + CGPoint(x: 0, y: 40), in: self.fx, scale: 0.5, color: .systemYellow)
            r.mode = 0
            r.flag = true
            r.zPosition = 20
            r.depth = .land
            let land = CGPoint(x: self.zipTo.x - 60, y: self.floor.upperBound - 20)
            self.move(r, to: land, speed: 400, size: 0.92) { [weak self, weak r] in
                guard let self, let r else { return }
                self.move(r, to: CGPoint(x: -120, y: .random(in: self.floor)), speed: 150, size: 0.92) { [weak r] in r?.removeFromParent() }
            }
        }]))
    }

    override func happening(bar index: Int) {
        if index % 4 == 1 { zip() }
    }

    override func onDrop() {
        zip()
        pop("BAUMHAUS-PARTY!", at: CGPoint(x: 960, y: 820), in: fx, scale: 1.2, color: .systemGreen)
    }
}

// MARK: - Campfire clearing

/// Night in the clearing below the houses: a crackling campfire, lit windows, paper lanterns between the
/// trees, fireflies, the moon and an owl. Folk on the decks dance in the window light.
final class CampfireScene: ForestScene {
    /// Nobody stands in the fire.
    override var keepClear: [CGRect] { [CGRect(x: 830, y: 60, width: 260, height: 230)] }
    override var gloom: CGFloat { 0.28 }
    override var butterflies: Bool { false }
    override var strollers: Int { 7 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 330), zoom: 1.7), Shot(center: CGPoint(x: 300, y: 680), zoom: 1.9),
         Shot(center: CGPoint(x: 1640, y: 700), zoom: 1.9), Shot(center: CGPoint(x: 960, y: 700), zoom: 1.4)]
    }
    private var fire: Critter?, strings: [Critter] = []

    override func buildSet() {
        sky("lichtung", top: .rgb(0.03, 0.05, 0.18), bottom: .rgb(0.15, 0.2, 0.45), dot: .rgb(0.6, 0.7, 1))
        moon(at: CGPoint(x: 1640, y: 940), scale: 0.6)
        backdrop(1)
        ground(1)
        prop("tree-l", ComicArt.bigTree(2), size: ComicArt.bigTreeSize, at: CGPoint(x: 280, y: 290), scale: 0.9, grounded: false, z: -40)
        prop("tree-r", ComicArt.bigTree(2), size: ComicArt.bigTreeSize, at: CGPoint(x: 1650, y: 290), scale: 0.9, grounded: false, z: -40, flipped: true)
        let leftDeck = treehouse("house-l", kind: 1, at: CGPoint(x: 280, y: 600), scale: 0.78, z: -38, night: true)
        let rightDeck = treehouse("house-r", kind: 2, at: CGPoint(x: 1650, y: 560), scale: 0.78, z: -38, night: true, flipped: true)
        light(0, at: CGPoint(x: 330, y: 720), color: .systemYellow, radius: 260, strength: 0.4)
        light(1, at: CGPoint(x: 1600, y: 680), color: .systemYellow, radius: 260, strength: 0.4)
        deckFolk("folk-l", at: [170, 290, 400], y: leftDeck, scale: 0.45, z: -37)
        deckFolk("folk-r", at: [1540, 1660, 1770], y: rightDeck, scale: 0.45, z: -37)
        // Lanterns strung between the two crowns, tied off in the leaves
        strings = [
            garland("lichtung-hi", from: CGPoint(x: 430, y: 1040), to: CGPoint(x: 1500, y: 1030), sag: 130, z: -35, lanternScale: 0.95),
            garland("lichtung-lo", from: CGPoint(x: 470, y: 950), to: CGPoint(x: 1460, y: 930), sag: 150, z: -34.9, lanternScale: 0.75),
        ]
        let f = put("campfire", at: CGPoint(x: 960, y: 170), z: 20, scale: 1.1) { Critters.campfire(scale: 1.1, lit: true) }
        f.depth = .land
        fire = f
        light(2, at: CGPoint(x: 960, y: 260), color: .orange, radius: 520, strength: 0.6)
        // Two sitting by the fire on logs
        prop("log-l", ComicArt.logs(), size: ComicArt.logsSize, at: CGPoint(x: 720, y: 236), scale: 1.2, grounded: true)
        prop("log-r", ComicArt.logs(), size: ComicArt.logsSize, at: CGPoint(x: 1200, y: 236), scale: 1.2, grounded: true)
        put("owl", at: CGPoint(x: 120, y: 880), z: -36, scale: 0.75) { Critters.owl(scale: 0.75) }
        let flies = claim("fireflies") { Critters.wisps(count: 16, area: CGRect(x: 80, y: 200, width: 1760, height: 700), color: .systemYellow) }
        flies.position = .zero
        flies.zPosition = 470
    }

    override func happening(bar index: Int) {
        if index % 4 == 2 { pop("KNISTER!", at: CGPoint(x: 960, y: 480), in: fx, scale: 0.5, color: .orange) }
    }

    override func onDrop() {
        fire?.flag = true
        fire?.t = 4
        for s in strings { s.t = 8 }
        pop("LAGERFEUER!", at: CGPoint(x: 960, y: 640), in: fx, scale: 1.2, color: .orange)
    }
}

// MARK: - Waterfall lagoon

/// A waterfall thundering into a lagoon, a tree house on the bank with a swing, and the bravest of the village
/// jumping from the deck into the water every few bars. A rainbow on the drop.
final class LagoonScene: ForestScene {
    override var floor: ClosedRange<CGFloat> { 40...230 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 1450, y: 560), zoom: 1.6), Shot(center: CGPoint(x: 400, y: 640), zoom: 1.9),
         Shot(center: CGPoint(x: 1000, y: 330), zoom: 1.6)]
    }
    private var swing: Critter?, deck: CGFloat = 0

    override func buildSet() {
        sky("wasserfall", top: .rgb(0.3, 0.72, 0.95), bottom: .rgb(0.8, 0.96, 0.95), dot: .rgb(0.6, 0.9, 1))
        clouds(3, minY: 860, maxY: 1000)
        backdrop(0, y: 230)
        put("waterfall", at: CGPoint(x: 1480, y: 250), z: -45, scale: 0.92) { Critters.waterfall(scale: 0.92) }
        prop("pond", ComicArt.pond(), size: ComicArt.pondSize, at: CGPoint(x: 1150, y: 210), scale: 1, grounded: false, z: -36)
        ground(0)
        prop("tree-l", ComicArt.bigTree(0), size: ComicArt.bigTreeSize, at: CGPoint(x: 330, y: 280), scale: 0.88, grounded: false, z: -40)
        deck = treehouse("house-l", kind: 1, at: CGPoint(x: 330, y: 580), scale: 0.78, z: -38)
        deckFolk("folk-l", at: [210, 330, 450], y: deck, scale: 0.45, z: -37)
        swing = put("swing", at: CGPoint(x: 540, y: 960), z: -34, scale: 0.75) { Critters.treeSwing(scale: 0.75) }
        if let rider = swing?.children.first?.children.compactMap({ $0 as? Critter }).first, !locals.contains(where: { $0 === rider }) { locals.append(rider) }
        deckFolk("folk-cliff", at: [1360, 1590], y: 250 + 800 * 0.92 - 30, scale: 0.36, z: -44)
        for (i, (x, y)) in [(60.0, 60.0), (1860.0, 40.0)].enumerated() {
            prop("shroom-\(i)", ComicArt.mushroom(i + 1), size: ComicArt.mushroomSize, at: CGPoint(x: x, y: y), scale: 0.8)
        }
    }

    /// Someone jumps off the deck and lands in the lagoon with a splash.
    private func dive() {
        let r = Critters.treeFolk(scale: 0.45)
        r.mode = 1
        r.depth = .none
        r.zPosition = -35
        r.position = CGPoint(x: 470, y: deck)
        fx.addChild(r)
        let land = CGPoint(x: .random(in: 900...1350), y: 250)
        let t: TimeInterval = 1.4, from = r.position
        let arc = SKAction.customAction(withDuration: t) { n, e in
            let u = e / CGFloat(t)
            n.position = CGPoint(x: from.x + (land.x - from.x) * u, y: from.y + (land.y - from.y) * u + 380 * sin(u * .pi))
            n.zRotation = -u * 2 * .pi
        }
        r.run(SKAction.sequence([arc, SKAction.run { [weak self] in
            guard let self else { return }
            self.pop("PLATSCH!", at: land + CGPoint(x: 0, y: 120), in: self.fx, scale: 0.7, color: .cyan)
            for dx: CGFloat in [-50, 0, 50] { self.puff(at: land + CGPoint(x: dx, y: 10), in: self.fx, scale: 0.8) }
        }, SKAction.removeFromParent()]))
    }

    override func happening(bar index: Int) {
        if index % 4 == 3 { dive() }
    }

    override func onDrop() {
        swing?.t = 8
        dive()
        let bow = claim("rainbow") { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.rainbow(), size: ComicArt.rainbowSize)
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            return s
        }
        bow.position = CGPoint(x: 1150, y: 250)
        bow.zPosition = -55
        bow.removeAllActions()
        bow.alpha = 0
        bow.run(SKAction.sequence([SKAction.fadeAlpha(to: 0.85, duration: 0.6), SKAction.wait(forDuration: 8), SKAction.fadeOut(withDuration: 2)]))
        pop("REGENBOGEN!", at: CGPoint(x: 1150, y: 860), in: fx, scale: 1.1, color: .systemPink)
    }
}

// MARK: - Canopy party

/// The party deck high up in the treetops at sunset: a DJ in a hollow stump, swings hanging from the branches
/// above with folk swinging to the beat, lanterns, clouds drifting below.
final class CanopyScene: ForestScene {
    override var gloom: CGFloat { 0.12 }
    override var strollers: Int { 4 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 500), zoom: 1.7), Shot(center: CGPoint(x: 420, y: 680), zoom: 1.8),
         Shot(center: CGPoint(x: 1500, y: 680), zoom: 1.8), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private var swings: [Critter] = [], strings: [Critter] = [], dj: Critter?

    override func buildSet() {
        sky("baumkrone", top: .rgb(0.35, 0.25, 0.6), bottom: .rgb(1, 0.65, 0.45), dot: .rgb(1, 0.8, 0.6))
        clouds(5, minY: 300, maxY: 700, tint: NSColor(srgbRed: 1, green: 0.8, blue: 0.85, alpha: 1))
        backdrop(2, y: 60)
        ground(2)
        prop("branches", ComicArt.hangingBranches(), size: ComicArt.hangingBranchSize, at: CGPoint(x: 960, y: 830), scale: 1, grounded: false, z: -20)
        swings = [(CGFloat(260), 0.0), (620, 0.7), (1300, 1.3), (1660, 0.4)].enumerated().map { i, s in
            put("swing-\(i)", at: CGPoint(x: s.0, y: 900), z: -33, scale: 0.72) { Critters.treeSwing(scale: 0.72, phase: s.1) }
        }
        for s in swings {
            if let rider = s.children.first?.children.compactMap({ $0 as? Critter }).first, !locals.contains(where: { $0 === rider }) { locals.append(rider) }
        }
        // Lanterns hung from the big branch between the swings
        let branch = { (x: CGFloat) -> CGPoint in
            let u = (x + 20) / 1960
            return CGPoint(x: x, y: 830 + (1 - u) * (1 - u) * 200 + 2 * u * (1 - u) * 120 + u * u * 210 - 8)
        }
        strings = [(CGFloat(330), CGFloat(590)), (700, 1220), (1330, 1590)].enumerated().map { i, xs in
            garland("canopy-\(i)", from: branch(xs.0), to: branch(xs.1), sag: i == 1 ? 150 : 90, z: -21, lanternScale: 0.85)
        }
        let d = put("dj", at: CGPoint(x: 960, y: 330), z: -31, scale: 0.78) { Critters.treeFolk(scale: 0.78) }
        d.mode = 3
        d.depth = .none
        dj = d
        if !locals.contains(where: { $0 === d }) { locals.append(d) }
        let booth = prop("booth", ComicArt.stumpBooth(), size: ComicArt.stumpBoothSize, at: CGPoint(x: 960, y: 290), scale: 0.9, grounded: false, z: -30.5)
        // The DJ's name on a plank sign on two posts rammed into the stump, behind the DJ
        djSign(on: booth, at: CGPoint(x: 0, y: 150), width: 470, height: 116, style: .wood, mount: .posts(190), z: -0.7)
        light(0, at: CGPoint(x: 960, y: 520), color: .systemPink, radius: 420, strength: 0.35)
        deckFolk("folk-back", at: [480, 700, 1220, 1440], y: 300, scale: 0.5, z: -32)
    }

    override func happening(bar index: Int) {
        if index % 4 == 0 { pop(["DJ SICK NATURE!", "HÄNDE HOCH!", "LAUTER!"].randomElement()!, at: CGPoint(x: 960, y: 780), in: fx, scale: 0.55, color: .systemYellow) }
    }

    override func onDrop() {
        for s in swings + strings { s.t = 8 }
        dj?.mode = 1
        pop("BAUMKRONEN-RAVE!", at: CGPoint(x: 960, y: 700), in: fx, scale: 1.2, color: .systemPink)
        fx.run(SKAction.sequence([SKAction.wait(forDuration: barSeconds * 4), SKAction.run { [weak self] in self?.dj?.mode = 3 }]))
    }
}
