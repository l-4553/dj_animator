import DJAnimatorCore
import SpriteKit

/// Marks a pirate who's on a story errand (nibbling at the gingerbread house, playing the hunter…), so the
/// antics leave them alone.
private final class Errand {}

// MARK: - Shared base

/// What every fairy-tale set shares: the crew on a floor band like the Halloween sets (no cobwebs, little
/// gloom), big speech bubbles for the tales' famous lines, and characters from other tales dropping in at
/// random: the frog king, Rumpelstilzchen, Frau Holle, the Sterntaler girl's falling stars, witches, dragons.
class FairyScene: HalloweenScene {
    override var cobwebbed: Bool { false }
    override var gloom: CGFloat { 0.15 }
    override var spiderDrops: Bool { false }
    override var anticKinds: [Antics.Kind] { [.chase, .carry, .duel, .toast, .pairDance, .scare] }
    override var burstWords: [String] { ["ES WAR EINMAL…", "SIMSALABIM!", "HOKUSPOKUS!", "ABRAKADABRA!", "HEXHEX!"] }
    var cameoChance: Double { 0.3 }

    var barSeconds: TimeInterval { 4 * 60 / max(60, music.bpm) }

    /// Head height of a pirate (for their comic words).
    func mouth(of p: PirateNode) -> CGPoint {
        let pt = p.parent.map { content.convert(p.position, from: $0) } ?? p.position
        return pt + CGPoint(x: 20 * abs(p.yScale), y: 330 * abs(p.yScale))
    }

    /// Sends a free crew member somewhere; `then` runs on arrival (they're kept out of the antics until then).
    @discardableResult
    func errand(near x: CGFloat, to target: CGPoint, speed: CGFloat = 260, then: @escaping (PirateNode) -> Void) -> PirateNode? {
        guard let p = free.filter({ $0.walkTarget == nil && !$0.aloft }).min(by: { abs($0.position.x - x) < abs($1.position.x - x) }) else { return nil }
        let token = Errand()
        p.antic = token
        p.walkSpeed = speed
        p.walkTarget = target
        p.onArrive = { [weak p] in
            guard let p, p.antic === token else { return }
            p.antic = nil
            then(p)
        }
        // Never stuck on the errand.
        content.run(SKAction.sequence([SKAction.wait(forDuration: 12), SKAction.run { [weak p] in if p?.antic === token { p?.antic = nil } }]))
        return p
    }

    // MARK: Movers

    /// Story characters walking somewhere (scaled for their depth on the floor, facing where they go).
    private final class Mover {
        weak var node: SKNode?
        var to: CGPoint
        var speed: CGFloat
        var size: CGFloat
        var then: (() -> Void)?
        init(node: SKNode, to: CGPoint, speed: CGFloat, size: CGFloat, then: (() -> Void)?) {
            self.node = node; self.to = to; self.speed = speed; self.size = size; self.then = then
        }
    }
    private var movers: [Mover] = []

    /// Walks `node` to `to`; `size` = its scale relative to the crew's at that depth (0 = leave its scale alone).
    func move(_ node: SKNode, to: CGPoint, speed: CGFloat, size: CGFloat = 0, then: (() -> Void)? = nil) {
        movers.removeAll { $0.node === node }
        movers.append(Mover(node: node, to: to, speed: speed, size: size, then: then))
    }

    func isWalking(_ node: SKNode) -> Bool { movers.contains { $0.node === node } }

    /// Sets a land character's scale for its depth (keeping which way it faces).
    func fit(_ node: SKNode, size: CGFloat) {
        let s = frontScale * (1 - 0.3 * depth(ofY: node.position.y)) * size
        node.xScale = node.xScale < 0 ? -s : s
        node.yScale = s
    }

    private func runMovers(dt: CGFloat) {
        var done: [Mover] = []
        for m in movers {
            guard let n = m.node, n.parent != nil else { done.append(m); continue }
            if isMoving(n) { continue }
            let d = m.to - n.position
            let dist = hypot(d.x, d.y)
            let step = m.speed * dt
            if abs(d.x) > 2 { n.xScale = abs(n.xScale) * (d.x > 0 ? 1 : -1) }
            if dist <= step {
                n.position = m.to
                done.append(m)
            } else {
                n.position = n.position + CGPoint(x: d.x / dist * step, y: d.y / dist * step)
            }
            if m.size > 0 { fit(n, size: m.size) }
        }
        movers.removeAll { m in done.contains { $0 === m } }
        for m in done { m.then?() }
    }

    // MARK: Rain

    /// Things raining down over the whole set (candy, apples, stars, coins…).
    func rain(_ textures: [(SKTexture, CGSize)], count: Int, scale: ClosedRange<CGFloat>, z: CGFloat = 300, spin: Bool = true) {
        for i in 0..<count {
            let (tex, sz) = textures[i % textures.count]
            let s = SKSpriteNode(texture: tex, size: sz)
            let x = CGFloat.random(in: 60...1860)
            s.position = CGPoint(x: x, y: size.height + 80)
            s.setScale(.random(in: scale))
            s.zPosition = z
            s.zRotation = .random(in: -1...1)
            fx.addChild(s)
            let fall = SKAction.moveTo(y: .random(in: -40...200), duration: .random(in: 1.4...2.6))
            fall.timingMode = .easeIn
            s.run(SKAction.sequence([
                SKAction.wait(forDuration: .random(in: 0...1.5)),
                SKAction.group([fall, SKAction.rotate(byAngle: spin ? .random(in: -6...6) : 0, duration: 2)]),
                SKAction.fadeOut(withDuration: 0.4), SKAction.removeFromParent(),
            ]))
        }
    }

    /// Snowflakes drifting down (Frau Holle, Schneewittchen's winter).
    func snow(_ count: Int, from area: CGRect? = nil, z: CGFloat = 290) {
        let a = area ?? CGRect(x: 0, y: size.height + 20, width: size.width, height: 10)
        for _ in 0..<count {
            let s = SKSpriteNode(texture: ComicArt.snowflake(), size: ComicArt.snowflakeSize)
            s.position = CGPoint(x: .random(in: a.minX...a.maxX), y: .random(in: a.minY...a.maxY))
            s.setScale(.random(in: 0.4...1))
            s.alpha = .random(in: 0.7...1)
            s.zPosition = z
            fx.addChild(s)
            let t = TimeInterval.random(in: 4...8)
            let drift = SKAction.customAction(withDuration: t) { n, e in
                n.position.x += sin(e * 2 + n.position.y * 0.01) * 0.8
            }
            s.run(SKAction.sequence([SKAction.group([SKAction.moveTo(y: -30, duration: t), drift,
                                                     SKAction.rotate(byAngle: .random(in: -3...3), duration: t)]),
                                     SKAction.removeFromParent()]))
        }
    }

    // MARK: Cameos from other tales

    func cameo() {
        switch Int.random(in: 0..<7) {
        case 0, 1: frogKing()
        case 2: rumpelstilzchen()
        case 3: frauHolle()
        case 4: sterntaler()
        case 5: spawnDragon()
        default:
            spawnWitch()
            if Bool.random() { pop("HEXHEX!", at: CGPoint(x: .random(in: 400...1500), y: .random(in: flyBand)), in: fx, scale: 0.7, color: .systemGreen) }
        }
    }

    /// Der Froschkönig: hops across the floor after his golden ball, begging for a kiss.
    func frogKing() {
        let ltr = Bool.random()
        let y = CGFloat.random(in: floor)
        let frog = Critters.frogKing(y: y, leftToRight: ltr, scale: scale(atY: y) * 0.95)
        frog.zPosition = 20
        fx.addChild(frog)
        let ball = SKSpriteNode(texture: ComicArt.goldenBall(), size: ComicArt.goldenBallSize)
        ball.anchorPoint = CGPoint(x: 0.5, y: 0)
        ball.position = CGPoint(x: ltr ? -40 : size.width + 40, y: y - 4)
        ball.setScale(scale(atY: y) * 1.1)
        ball.zPosition = 20.5
        fx.addChild(ball)
        let roll = TimeInterval(size.width + 200) / 260
        ball.run(SKAction.sequence([SKAction.group([SKAction.moveTo(x: ltr ? size.width + 120 : -120, duration: roll),
                                                    SKAction.rotate(byAngle: (ltr ? -1 : 1) * 30, duration: roll)]),
                                    SKAction.removeFromParent()]))
    }

    /// Rumpelstilzchen hops around a little fire singing his song, stamps in rage and sinks into the ground.
    func rumpelstilzchen() {
        let x = CGFloat.random(in: 400...1500)
        let y = CGFloat.random(in: floor.lowerBound...(floor.lowerBound + 120))
        let fire = Critters.campfire(scale: 0.45, lit: true)
        fire.position = CGPoint(x: x, y: y + 30)
        fire.setScale(0.45 * scale(atY: y) / 0.6)
        fire.zPosition = 20
        fire.depth = .land
        fire.flag = true
        fire.t = 30
        fx.addChild(fire)
        let ltr = Bool.random()
        let r = Critters.dwarf(color: 0, scale: scale(atY: y) * 1.1)
        r.mode = 1
        r.position = CGPoint(x: ltr ? -80 : size.width + 80, y: y)
        if !ltr { r.xScale = -r.xScale }
        r.zPosition = 20
        fx.addChild(r)
        let bar = barSeconds
        // Hop in, dance round the fire, then stamp and vanish.
        let circle = SKAction.customAction(withDuration: bar * 2.5) { n, e in
            let a = e / CGFloat(bar) * .pi
            n.position = CGPoint(x: x + 140 * cos(a), y: y + 20 * sin(a))
            n.xScale = abs(n.xScale) * (sin(a) > 0 ? -1 : 1)
        }
        let hopIn = SKAction.move(to: CGPoint(x: x + 140, y: y), duration: 2.2)
        r.run(SKAction.sequence([
            hopIn,
            circle,
            SKAction.run { [weak self, weak r] in
                guard let self, let r else { return }
                self.pop("RUMMS!", at: r.position + CGPoint(x: 0, y: 60), in: self.fx, scale: 0.9, color: .systemOrange)
                self.puff(at: r.position, in: self.fx, scale: 0.7)
            },
            SKAction.group([SKAction.moveBy(x: 0, y: -160, duration: 0.6), SKAction.fadeOut(withDuration: 0.6)]),
            SKAction.removeFromParent(),
        ]))
        fire.run(SKAction.sequence([SKAction.wait(forDuration: bar * 5 + 4), SKAction.fadeOut(withDuration: 1), SKAction.removeFromParent()]))
    }

    /// Frau Holle shakes out her feather bed up in the sky: it snows.
    func frauHolle() {
        let bed = SKSpriteNode(texture: ComicArt.featherBed(), size: ComicArt.pillowSize)
        let x = CGFloat.random(in: 400...1500)
        bed.position = CGPoint(x: x, y: size.height + 120)
        bed.zPosition = 280
        fx.addChild(bed)
        let shakes = 10
        let shake = SKAction.sequence([SKAction.rotate(toAngle: 0.35, duration: 0.15), SKAction.rotate(toAngle: -0.35, duration: 0.15)])
        bed.run(SKAction.sequence([
            SKAction.moveTo(y: size.height - 120, duration: 0.6),
            SKAction.group([SKAction.repeat(shake, count: shakes), SKAction.repeat(SKAction.sequence([
                SKAction.run { [weak self] in self?.snow(10, from: CGRect(x: x - 140, y: self.map { $0.size.height - 160 } ?? 900, width: 280, height: 60)) },
                SKAction.wait(forDuration: 0.3)]), count: shakes)]),
            SKAction.rotate(toAngle: 0, duration: 0.2),
            SKAction.moveTo(y: size.height + 160, duration: 0.6), SKAction.removeFromParent(),
        ]))
        for _ in 0..<4 { snow(30) }
    }

    /// Die Sterntaler: stars fall from the sky and turn into gold coins.
    func sterntaler() {
        showBurst("STERNTALER!")
        rain([(ComicArt.coin(), ComicArt.coinSize), (ComicArt.twinkleStar(), CGSize(width: 60, height: 60))], count: 40, scale: 0.6...1.2)
    }

    // MARK: Life

    /// Each set's own story beats, every bar.
    func tale(bar index: Int) {}

    override func spawnLife(bar index: Int) {
        if Double.random(in: 0...1) < cameoChance { cameo() }
        tale(bar: index)
    }

    override func dropLife() {
        sterntaler()
        frogKing(); frogKing()
        spawnWitch(fast: true)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        runMovers(dt: dt)
    }
}

// MARK: - Hänsel und Gretel

/// Dusk in the deep forest: the witch's gingerbread house covered in candy, her oven glowing, Hänsel locked in
/// a cage swinging from a tree (pokes out a bone instead of his finger), a breadcrumb trail the doves peck up,
/// dancing gingerbread men and lollipops. The crew nibbles at the house; the witch asks who's nibbling.
final class HanselGretelScene: FairyScene {
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 40...270 }
    override var gloom: CGFloat { 0.35 }
    override var anticKinds: [Antics.Kind] { super.anticKinds + [.climb] }
    override var trees: [Antics.Tree] { [Antics.Tree(x: 1790, baseY: 290, topY: 520, z: -26)] }
    override var flyerZ: CGFloat { -42 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 1180, y: 560), zoom: 1.6), Shot(center: CGPoint(x: 400, y: 420), zoom: 1.9),
         Shot(center: CGPoint(x: 1640, y: 700), zoom: 2), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }

    private let housePos = CGPoint(x: 1180, y: 290)
    private let ovenPos = CGPoint(x: 380, y: 290)
    private let cagePos = CGPoint(x: 1660, y: 920)
    private var crumbs: [SKSpriteNode] = []
    private var doves: [Critter] = []

    override func buildSet() {
        sky("haensel", top: .rgb(0.12, 0.08, 0.3), bottom: .rgb(0.95, 0.5, 0.4), dot: .rgb(0.06, 0.03, 0.15))
        moon(at: CGPoint(x: 700, y: 900), scale: 0.8)
        for (i, x) in [80.0, 470.0, 800.0, 1500.0, 1880.0].enumerated() {
            let t = prop("btree-\(i)", ComicArt.spookyTree(i % 2), size: ComicArt.spookyTreeSize, at: CGPoint(x: x, y: 320), scale: 0.6,
                         grounded: false, z: -40, flipped: i % 2 == 1)
            t.color = NSColor(srgbRed: 0.05, green: 0.2, blue: 0.12, alpha: 1)
            t.colorBlendFactor = 0.6
        }
        prop("forest-ground", ComicArt.forestGround(), size: ComicArt.forestGroundSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -30)
        prop("ginger-house", ComicArt.gingerbreadHouse(), size: ComicArt.gingerHouseSize, at: housePos, scale: 0.78, grounded: false, z: -27)
        light(0, at: housePos + CGPoint(x: 0, y: 200), color: NSColor(srgbRed: 1, green: 0.8, blue: 0.5, alpha: 1), radius: 380, strength: 0.35)
        // The oven, fire roaring in its mouth.
        prop("oven", ComicArt.bakeOven(), size: ComicArt.ovenSize, at: ovenPos, scale: 0.62, grounded: false, z: -27)
        let fire = claim("oven-fire") { Critters.bigFlame(scale: 0.32) }
        fire.position = ovenPos + CGPoint(x: 0, y: 74 * 0.62 - 6)
        fire.setScale(0.32)
        fire.zPosition = -26.5
        light(1, at: ovenPos + CGPoint(x: 0, y: 90), color: .orange, radius: 300, strength: 0.55)
        // The big oak with Hänsel's cage.
        prop("oak", ComicArt.spookyTree(0), size: ComicArt.spookyTreeSize, at: CGPoint(x: 1790, y: 290), scale: 0.8, grounded: false, z: -26, flipped: true)
        let cage = claim("hansel-cage") { () -> Critter in
            Critters.hanselInCage(scale: 0.62) { [weak self] _ in self?.bone() }
        }
        cage.position = cagePos
        cage.zPosition = -25
        // Candy all around
        for (i, (x, y, s)) in [(720.0, 260.0, 0.75), (1560.0, 250.0, 0.7), (90.0, 120.0, 0.95), (1860.0, 40.0, 1.0), (600.0, 30.0, 0.9)].enumerated() {
            prop("lolli-\(i)", ComicArt.lollipop(i), size: ComicArt.lollipopSize, at: CGPoint(x: x, y: y), scale: s, grounded: true)
        }
        for (i, (x, y)) in [(880.0, 300.0), (1480.0, 300.0), (960.0, 296.0)].enumerated() {
            prop("candy-\(i)", ComicArt.candy(i + 1), size: ComicArt.candySize, at: CGPoint(x: x, y: y), scale: 0.8, grounded: false, z: -26)
        }
        for (i, (x, y)) in [(560.0, 170.0), (1020.0, 70.0), (1400.0, 190.0)].enumerated() {
            let g = claim("ginger-\(i)") { Critters.gingerDancer(scale: 0.8) }
            g.position = CGPoint(x: x, y: y)
            g.setScale(0.8 * (1 - 0.3 * depth(ofY: y)))
            g.zPosition = 20
        }
        // The breadcrumb trail winding to the house, and the doves pecking it up.
        crumbs = (0..<16).map { i in
            let u = CGFloat(i) / 15
            let p = CGPoint(x: 120 + u * 880, y: 60 + 200 * u + 50 * sin(u * 9))
            let c = prop("crumb-\(i)", ComicArt.crumb(), size: ComicArt.crumbSize, at: p, scale: 1.1, grounded: false, z: groundZ + 0.5)
            c.isHidden = false
            return c
        }
        doves = (0..<3).map { i in
            let d = claim("dove-\(i)") { Critters.dove(scale: 0.55) }
            if d.userData == nil {
                d.userData = ["init": true]
                d.position = crumbs[i * 5].position
            }
            d.zPosition = 20
            return d
        }
        fogBanks([(y: 300, z: -29, alpha: 0.35, scale: 1.3)], tint: NSColor(srgbRed: 0.8, green: 0.6, blue: 1, alpha: 1))
        let wisps = claim("fairy-wisps") { Critters.wisps(count: 10, area: CGRect(x: 100, y: 150, width: 1720, height: 600), color: .systemPink) }
        wisps.position = .zero
        wisps.zPosition = 476
    }

    /// "Hänsel, streck dein Fingerlein heraus!" — he holds out a little bone, and the half-blind witch wonders.
    private func bone() {
        pop("KNÖCHELCHEN!", at: cagePos + CGPoint(x: 90, y: -180), in: fx, scale: 0.55, color: ComicArt.Costumes.bone)
    }

    /// The doves hop from crumb to crumb and eat the trail; once it's gone, Hänsel's trail is back.
    private func pecking() {
        let left = crumbs.filter { !$0.isHidden }
        if left.isEmpty {
            for c in crumbs { c.isHidden = false }
            pop("NEUE KRÜMEL!", at: CGPoint(x: 500, y: 300), in: fx, scale: 0.5)
            return
        }
        for d in doves where !isWalking(d) {
            guard let target = left.filter({ c in !doves.contains { $0 !== d && hypot($0.position.x - c.position.x, $0.position.y - c.position.y) < 20 } })
                .min(by: { hypot($0.position.x - d.position.x, $0.position.y - d.position.y) < hypot($1.position.x - d.position.x, $1.position.y - d.position.y) })
            else { continue }
            d.flag = false
            move(d, to: target.position, speed: 160) { [weak self, weak d, weak target] in
                guard let self, let d else { return }
                d.flag = true
                d.run(SKAction.sequence([SKAction.wait(forDuration: 1.2), SKAction.run { [weak target] in target?.isHidden = true }]))
                if Double.random(in: 0...1) < 0.25 { self.pop("PICK!", at: d.position + CGPoint(x: 0, y: 60), in: self.fx, scale: 0.35) }
            }
        }
    }

    private func nibble() {
        let spot = CGPoint(x: housePos.x + .random(in: -200...200), y: floor.upperBound - .random(in: 0...20))
        errand(near: spot.x, to: spot, speed: 240) { [weak self] p in
            guard let self else { return }
            self.pop(["KNUSPER!", "MAMPF!", "LECKER!", "KNABBER!"].randomElement()!, at: self.mouth(of: p), in: self.fx, scale: 0.55, color: ComicArt.Fairy.ginger)
            p.jump(to: p.position, height: 60 * abs(p.yScale), duration: 0.35)
        }
    }

    override func tale(bar index: Int) {
        pecking()
        if index % 2 == 0 { nibble() }
        if index % 8 == 6 {
            // The witch pops out of the chimney.
            spawnWitch(y: housePos.y + 480, z: -26)
        }
        if index % 4 == 1 { spawnWitch() }
    }

    override func dropLife() {
        // Gretel shoves the witch into the oven — out she shoots!
        for i in 0..<5 { firePuff(at: ovenPos + CGPoint(x: CGFloat(i - 2) * 40, y: 100), in: fx, direction: 0, z: 46) }
        pop("RUMMS!", at: ovenPos + CGPoint(x: 0, y: 260), in: fx, scale: 1.2, color: .orange)
        let w = Critters.witchOnBroom(y: ovenPos.y + 120, leftToRight: true, scale: 0.9, duration: 3, color: 0)
        w.zPosition = 60
        fx.addChild(w)
        rain([(ComicArt.candy(0), ComicArt.candySize), (ComicArt.candy(2), ComicArt.candySize), (ComicArt.candy(4), ComicArt.candySize),
              (ComicArt.lollipop(1), ComicArt.lollipopSize), (ComicArt.gingerbreadMan(), ComicArt.gingerManSize)], count: 36, scale: 0.5...0.9)
        showBurst("KNUSPER!")
    }
}

// MARK: - Rotkäppchen

/// A sunny meadow with flowers and Grandmother's cottage. The whole tale runs as a loop: Rotkäppchen meets the
/// wolf, picks flowers while he runs ahead, the wolf peeks out of Grandmother's window in her nightcap, the four
/// famous questions, HAPPS! — the fat wolf snores, the hunter cuts him open, stones go in, the wolf runs off.
final class RedRidingHoodScene: FairyScene {
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 40...260 }
    override var gloom: CGFloat { 0.05 }
    override var flyBand: ClosedRange<CGFloat> { 640...960 }
    override var flyerZ: CGFloat { -42 }
    override var burstWords: [String] { ["HAPPS!", "ES WAR EINMAL…", "SIMSALABIM!", "HUI!"] }
    override var shots: [Shot] {
        [Shot(center: .zero, zoom: 2, follow: "redhood", offset: CGPoint(x: 0, y: 180)),
         Shot(center: .zero, zoom: 1.8, follow: "wolf", offset: CGPoint(x: 0, y: 160)),
         Shot(center: CGPoint(x: 1500, y: 470), zoom: 1.9), Shot(center: CGPoint(x: 900, y: 350), zoom: 1.4)]
    }

    private let cottagePos = CGPoint(x: 1560, y: 290)
    private let cottageScale: CGFloat = 0.72
    private var door: CGPoint { CGPoint(x: cottagePos.x, y: floor.upperBound + 4) }
    /// Bottom center of the window Grandmother (the wolf) looks out of.
    private var window: CGPoint {
        let w = ComicArt.cottageWindows[0]
        return cottagePos + CGPoint(x: (w.midX - ComicArt.cottageSize.width / 2) * cottageScale, y: w.minY * cottageScale)
    }

    private enum Phase { case enter, meet, flowers, questions, chase, sleeping, rescue, away }
    private var phase = Phase.enter
    private var phaseBars = 0
    private var question = 0
    private var peeking = false
    private var girl: Critter!
    private var wolf: Critter!
    private var windowWolf: SKSpriteNode!
    private var flowerSpots: [CGPoint] = []

    override func buildSet() {
        sky("rotkaeppchen", top: .rgb(0.3, 0.6, 1), bottom: .rgb(0.8, 0.95, 1), dot: .rgb(0.2, 0.45, 0.85))
        sun(at: CGPoint(x: 300, y: 900), scale: 0.8)
        clouds(4, minY: 780, maxY: 1000)
        for (i, (x, s)) in [(60.0, 1.0), (330.0, 0.85), (620.0, 1.1), (900.0, 0.8), (1150.0, 1.0), (1880.0, 1.05)].enumerated() {
            prop("dtree-\(i)", ComicArt.tree(i % 2), size: ComicArt.treeSize, at: CGPoint(x: x, y: 300), scale: s, grounded: false, z: -40, flipped: i % 2 == 1)
        }
        prop("meadow", ComicArt.meadowGround(0), size: ComicArt.meadowSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -30)
        prop("cottage", ComicArt.cottage(0), size: ComicArt.cottageSize, at: cottagePos, scale: cottageScale, grounded: false, z: -27)
        // The wolf in Grandmother's nightcap, peeking out of her window.
        let win = claim("granny-window") { () -> SKNode in
            let n = SKNode()
            let crop = SKCropNode()
            let w = ComicArt.cottageWindows[0]
            let mask = SKSpriteNode(color: .white, size: CGSize(width: w.width - 8, height: w.height - 6))
            mask.anchorPoint = CGPoint(x: 0.5, y: 0)
            crop.maskNode = mask
            let wolf = SKSpriteNode(texture: ComicArt.wolf(frame: 0, granny: true, fat: false), size: ComicArt.wolfSize)
            wolf.name = "wolf"
            wolf.anchorPoint = CGPoint(x: 345 / ComicArt.wolfSize.width, y: 140 / ComicArt.wolfSize.height)
            wolf.xScale = -0.6
            wolf.yScale = 0.6
            wolf.position = CGPoint(x: 0, y: -110)
            crop.addChild(wolf)
            n.addChild(crop)
            return n
        }
        win.position = window
        win.setScale(cottageScale)
        win.zPosition = -26.9
        windowWolf = win.childNode(withName: ".//wolf") as? SKSpriteNode
        flowerSpots = []
        var rng = SplitMix64(seed: 31)
        for i in 0..<14 {
            let p = CGPoint(x: 80 + CGFloat(rng.next() % 1300), y: 30 + CGFloat(rng.next() % 230))
            flowerSpots.append(p)
            prop("flower-\(i)", ComicArt.flower(i), size: ComicArt.flowerSize, at: p, scale: 0.6 + 0.3 * (1 - depth(ofY: p.y)), grounded: true)
        }
        girl = claim("redhood") { Critters.redHood(scale: 0.6) }
        wolf = claim("wolf") { Critters.wolf(scale: 0.5) }
        for c in [girl!, wolf!] { c.zPosition = 20 }
        restart()
    }

    private func restart() {
        phase = .enter
        phaseBars = 0
        question = 0
        peeking = false
        girl.flag = false
        girl.mode = 1
        girl.alpha = 1
        girl.position = CGPoint(x: -100, y: 140)
        fit(girl, size: 0.95)
        wolf.mode = 0
        wolf.flag = true
        wolf.alpha = 1
        wolf.zRotation = 0
        wolf.position = CGPoint(x: size.width + 260, y: 200)
        wolf.xScale = -abs(wolf.xScale)
        fit(wolf, size: 0.8)
        move(girl, to: CGPoint(x: 640, y: 150), speed: 170, size: 0.95) { [weak self] in self?.meet() }
        move(wolf, to: CGPoint(x: 900, y: 180), speed: 300, size: 0.8) { [weak self] in
            guard let self else { return }
            self.wolf.flag = false
            self.wolf.xScale = -abs(self.wolf.xScale)
        }
    }

    private func head(_ c: Critter, _ h: CGFloat) -> CGPoint { c.position + CGPoint(x: 0, y: h * c.yScale) }

    private func meet() {
        guard phase == .enter else { return }
        phase = .meet
        phaseBars = 0
        girl.mode = 0
    }

    private func pickFlowers() {
        phase = .flowers
        phaseBars = 0
        girl.mode = 1
        // The wolf races ahead to Grandmother's and slips inside.
        wolf.flag = true
        move(wolf, to: door, speed: 420, size: 0.8) { [weak self] in
            guard let self else { return }
            self.pop("KLOPF KLOPF!", at: self.door + CGPoint(x: 0, y: 200), in: self.fx, scale: 0.55)
            self.wolf.run(SKAction.fadeOut(withDuration: 0.4))
            self.content.run(SKAction.sequence([SKAction.wait(forDuration: 1.2), SKAction.run { [weak self] in
                guard let self else { return }
                self.pop("HAPPS!", at: self.window + CGPoint(x: 0, y: 120), in: self.fx, scale: 0.8, color: .systemRed)
                self.peeking = true
            }]))
        }
        hopToFlower()
    }

    private func hopToFlower() {
        guard phase == .flowers, let spot = flowerSpots.filter({ $0.x < 1300 }).randomElement() else { return }
        move(girl, to: spot + CGPoint(x: -20, y: 0), speed: 200, size: 0.95) { [weak self] in
            guard let self, self.phase == .flowers else { return }
            self.pop(["BLÜMCHEN!", "OH, WIE SCHÖN!", "PFLÜCK!"].randomElement()!, at: self.head(self.girl, 260), in: self.fx, scale: 0.45, color: .systemPink)
        }
    }

    private func knock() {
        phase = .questions
        phaseBars = 0
        question = 0
        girl.mode = 1
        move(girl, to: door + CGPoint(x: -160, y: -10), speed: 220, size: 0.95) { [weak self] in
            guard let self else { return }
            self.girl.mode = 0
            self.girl.xScale = abs(self.girl.xScale)
        }
    }

    /// The four questions (ears, eyes, hands, mouth): the wolf leans out a little further each bar.
    private func ask() {
        guard question < 4 else { return chase() }
        question += 1
    }

    private func chase() {
        phase = .chase
        phaseBars = 0
        peeking = false
        wolf.mode = 1
        wolf.position = door
        wolf.alpha = 1
        wolf.flag = true
        move(wolf, to: girl.position + CGPoint(x: 40, y: 0), speed: 520, size: 0.8) { [weak self] in
            guard let self else { return }
            self.pop("HAPPS!", at: self.head(self.girl, 180), in: self.fx, scale: 1.2, color: .systemRed)
            self.puff(at: self.girl.position + CGPoint(x: 0, y: 60), in: self.fx, scale: 0.6)
            self.girl.flag = true
            self.wolf.mode = 3
            self.move(self.wolf, to: CGPoint(x: 1150, y: 150), speed: 120, size: 0.8) { [weak self] in
                guard let self else { return }
                self.wolf.flag = false
                self.wolf.zRotation = -0.12
                self.phase = .sleeping
                self.phaseBars = 0
            }
        }
    }

    private func rescue() {
        phase = .rescue
        phaseBars = 0
        let spot = wolf.position + CGPoint(x: -110, y: -10)
        if errand(near: spot.x, to: spot, speed: 320, then: { [weak self] p in self?.cutOpen(by: p) }) == nil { cutOpen(by: nil) }
    }

    private func cutOpen(by hunter: PirateNode?) {
        guard phase == .rescue else { return }
        phase = .away
        phaseBars = 0
        let belly = wolf.position + CGPoint(x: 0, y: 110 * wolf.yScale)
        let sc = SKSpriteNode(texture: ComicArt.scissors(open: true), size: ComicArt.scissorsSize)
        sc.position = belly
        sc.setScale(0.7)
        sc.zPosition = 300
        fx.addChild(sc)
        let snip = SKAction.sequence([SKAction.setTexture(ComicArt.scissors(open: false)), SKAction.wait(forDuration: 0.15),
                                      SKAction.setTexture(ComicArt.scissors(open: true)), SKAction.wait(forDuration: 0.15)])
        sc.run(SKAction.sequence([SKAction.repeat(snip, count: 4), SKAction.fadeOut(withDuration: 0.2), SKAction.removeFromParent()]))
        pop("SCHNIPP SCHNAPP!", at: belly + CGPoint(x: 20, y: 80), in: fx, scale: 0.6)
        content.run(SKAction.sequence([SKAction.wait(forDuration: 1.3), SKAction.run { [weak self] in
            guard let self else { return }
            // Out she jumps, and the stones go in.
            self.girl.flag = false
            self.girl.position = self.wolf.position + CGPoint(x: -60, y: -20)
            self.fit(self.girl, size: 0.95)
            self.girl.run(SKAction.sequence([SKAction.moveBy(x: -60, y: 120, duration: 0.25), SKAction.moveBy(x: -40, y: -120, duration: 0.25)]))
            self.pop("JUCHHU!", at: self.head(self.girl, 300), in: self.fx, scale: 0.7, color: .systemPink)
            self.puff(at: belly, in: self.fx, scale: 0.5)
            for i in 0..<5 {
                let s = SKSpriteNode(texture: ComicArt.fieldStone(), size: ComicArt.stoneSize)
                s.position = belly + CGPoint(x: CGFloat(i - 2) * 120, y: -60)
                s.zPosition = 300
                s.setScale(0.8)
                self.fx.addChild(s)
                s.run(SKAction.sequence([SKAction.wait(forDuration: Double(i) * 0.15), SKAction.move(to: belly, duration: 0.3),
                                         SKAction.removeFromParent()]))
            }
            self.pop("PLUMPS!", at: belly + CGPoint(x: 0, y: 140), in: self.fx, scale: 0.8)
        }, SKAction.wait(forDuration: 1.2), SKAction.run { [weak self] in
            guard let self else { return }
            self.wolf.mode = 2
            self.wolf.zRotation = 0
            self.wolf.flag = true
            self.pop("AUA!", at: self.head(self.wolf, 260), in: self.fx, scale: 0.7)
            self.move(self.wolf, to: CGPoint(x: self.size.width + 300, y: 200), speed: 260, size: 0.8)
            self.girl.mode = 1
            self.move(self.girl, to: CGPoint(x: -150, y: 120), speed: 180, size: 0.95)
        }]))
        if let hunter { pop("PENG!", at: mouth(of: hunter), in: fx, scale: 0.6) }
    }

    override func tale(bar index: Int) {
        phaseBars += 1
        switch phase {
        case .enter: if phaseBars > 6 { meet() }
        case .meet: if phaseBars >= 3 { pickFlowers() }
        case .flowers:
            if phaseBars >= 4 { knock() } else { hopToFlower() }
        case .questions:
            if !isWalking(girl) && peeking { ask() }
            if phaseBars > 10 { chase() }
        case .chase: if phaseBars > 6 { phase = .sleeping; phaseBars = 0 }
        case .sleeping:
            pop(["SCHNARCH!", "ZZZ…", "CHRRR…"].randomElement()!, at: head(wolf, 260), in: fx, scale: 0.6)
            if phaseBars >= 2 { rescue() }
        case .rescue:
            if phaseBars > 3 { cutOpen(by: nil) }
        case .away:
            if phaseBars >= 3 { restart() }
        }
        if Double.random(in: 0...1) < 0.3 {
            let b = Critters.flyer(.seagull, y: .random(in: flyBand), leftToRight: Bool.random(), scale: .random(in: 0.3...0.5), duration: .random(in: 5...8))
            b.zPosition = flyerZ
            fx.addChild(b)
        }
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        animateSun(dt: dt)
        if let w = windowWolf {
            let target: CGFloat = peeking ? 6 + 6 * abs(sin(CGFloat(beat) * .pi)) : -110
            w.position.y += (target - w.position.y) * min(1, dt * 5)
        }
    }

    override func dropLife() {
        super.dropLife()
        showBurst("HAPPS!")
        for _ in 0..<2 { frogKing() }
    }
}

// MARK: - Schneewittchen

/// Winter behind the seven mountains: the seven dwarfs march between their mine and their little cottage
/// ("HEIHO!"), Snow White lies in the glass coffin, the magic mirror floats in the sky answering the queen,
/// a tree full of (poisoned) apples. On the drop Snow White coughs up the apple piece and sits up.
final class SnowWhiteScene: FairyScene {
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 40...255 }
    override var gloom: CGFloat { 0.1 }
    override var flyBand: ClosedRange<CGFloat> { 660...960 }
    override var flyerZ: CGFloat { -48 }
    override var burstWords: [String] { ["HEIHO!", "GLÜCK AUF!", "SPIEGLEIN!", "ES WAR EINMAL…", "SIMSALABIM!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 760), zoom: 2.1), Shot(center: CGPoint(x: 980, y: 360), zoom: 2),
         Shot(center: CGPoint(x: 1500, y: 450), zoom: 1.7), Shot(center: CGPoint(x: 420, y: 450), zoom: 1.8)]
    }

    private let mine = CGPoint(x: 1600, y: 380)
    private let cottagePos = CGPoint(x: 330, y: 300)
    private let coffinPos = CGPoint(x: 980, y: 248)
    private let mirrorPos = CGPoint(x: 960, y: 780)
    private var dwarfs: [Critter] = []
    private var path: [CGPoint] = []
    private var progress: [CGFloat] = []
    private var march: CGFloat = 1 // +1 to the cottage, -1 back to the mine
    private var awake = 0

    override func buildSet() {
        sky("schneewittchen", top: .rgb(0.35, 0.55, 0.9), bottom: .rgb(0.88, 0.92, 1), dot: .rgb(0.25, 0.4, 0.75))
        sun(at: CGPoint(x: 330, y: 930), scale: 0.6)
        clouds(3, minY: 860, maxY: 1010)
        prop("mountains", ComicArt.sevenMountains(), size: ComicArt.mountainsSize, at: CGPoint(x: 960, y: 340), scale: 1, grounded: false, z: -45)
        prop("snow-meadow", ComicArt.meadowGround(1), size: ComicArt.meadowSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -30)
        prop("cottage", ComicArt.cottage(1), size: ComicArt.cottageSize, at: cottagePos, scale: 0.62, grounded: false, z: -27)
        light(0, at: mine + CGPoint(x: 0, y: 40), color: .orange, radius: 160, strength: 0.4)
        // The apple tree
        prop("apple-tree", ComicArt.tree(0), size: ComicArt.treeSize, at: CGPoint(x: 1300, y: 300), scale: 1.15, grounded: false, z: -28)
        for (i, o) in [CGPoint(x: -70, y: 300), CGPoint(x: 40, y: 360), CGPoint(x: 90, y: 270), CGPoint(x: -20, y: 230), CGPoint(x: -100, y: 380)].enumerated() {
            prop("tree-apple-\(i)", ComicArt.apple(poison: i == 2), size: ComicArt.appleSize, at: CGPoint(x: 1300, y: 300) + o * 1.15, scale: 0.4,
                 grounded: false, z: -27.9)
        }
        // The glass coffin with Snow White.
        let coffin = claim("coffin") { () -> Critter in
            let base = SKSpriteNode(texture: ComicArt.coffinBase(), size: ComicArt.coffinSize)
            base.anchorPoint = CGPoint(x: 0.5, y: 0)
            let glass = SKSpriteNode(texture: ComicArt.coffinGlass(), size: ComicArt.coffinSize)
            glass.anchorPoint = CGPoint(x: 0.5, y: 0)
            glass.zPosition = 0.5
            let princess = Critters.snowWhite(scale: 1.05)
            princess.position = CGPoint(x: 130, y: 112)
            princess.zRotation = .pi / 2
            princess.zPosition = 0.2
            let c = Critter { c, f in
                // flag = sitting up (the lid swings open)
                let up = c.flag
                princess.zRotation += ((up ? 0.15 : .pi / 2) - princess.zRotation) * min(1, f.dt * 4)
                princess.position.x += ((up ? 60 : 130) - princess.position.x) * min(1, f.dt * 4)
                glass.zRotation += ((up ? 0.5 : 0) - glass.zRotation) * min(1, f.dt * 4)
                glass.position.y += ((up ? 160 : 0) - glass.position.y) * min(1, f.dt * 4)
            }
            c.addChild(base)
            c.addChild(princess)
            c.addChild(glass)
            c.depth = .land
            return c
        }
        coffin.position = coffinPos
        coffin.setScale(0.62)
        coffin.zPosition = 20
        coffin.flag = false
        // The mirror, floating in a ring of sparkles.
        let mirror = claim("mirror") { Critters.magicMirror(scale: 0.62) }
        mirror.position = mirrorPos
        mirror.setScale(0.62)
        mirror.zPosition = -20
        light(1, at: mirrorPos, color: .cyan, radius: 260, strength: 0.3)
        let wisps = claim("fairy-wisps") { Critters.wisps(count: 10, area: CGRect(x: 100, y: 150, width: 1720, height: 600), color: .systemPink) }
        wisps.position = .zero
        wisps.zPosition = 476
        // The dwarfs' way: out of the mine, down the slope, along the back of the floor, into the cottage.
        path = [mine, CGPoint(x: 1480, y: 262), CGPoint(x: 420, y: 262), CGPoint(x: cottagePos.x, y: cottagePos.y + 6)]
        dwarfs = (0..<7).map { i in
            let d = Critters.dwarf(color: i, scale: 0.5)
            d.zPosition = 20
            d.flag = true
            fx.addChild(d)
            return d
        }
        progress = (0..<7).map { -CGFloat($0) * 85 }
        march = 1
    }

    private var pathLength: CGFloat {
        zip(path, path.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }.reduce(0, +)
    }

    private func point(at s: CGFloat) -> CGPoint {
        var left = max(0, s)
        for (a, b) in zip(path, path.dropFirst()) {
            let l = hypot(b.x - a.x, b.y - a.y)
            if left <= l { return a + (b - a) * (left / l) }
            left -= l
        }
        return path.last!
    }

    /// The dwarfs march along their way (front one first), fading in out of the mine and out into the cottage.
    private func runDwarfs(dt: CGFloat) {
        let total = pathLength
        let speed: CGFloat = 70 + 50 * CGFloat(music.energy)
        for (i, d) in dwarfs.enumerated() {
            progress[i] += speed * dt
            let s = march > 0 ? progress[i] : total - progress[i]
            let p = point(at: min(total, max(0, s)))
            let dx = p.x - d.position.x
            d.position = p
            let base: CGFloat = 0.5 * (1 - 0.3 * depth(ofY: min(p.y, floor.upperBound)))
            d.yScale = base
            if abs(dx) > 0.01 { d.xScale = base * (dx > 0 ? 1 : -1) }
            let edge = min(progress[i], total - progress[i])
            d.alpha = max(0, min(1, edge / 60))
        }
        if let last = progress.last, last > total + 40 {
            // All inside: turn round after a short rest.
            march = -march
            progress = (0..<7).map { -CGFloat($0) * 85 - 160 }
            if march < 0 { pop("GLÜCK AUF!", at: CGPoint(x: cottagePos.x, y: cottagePos.y + 330), in: fx, scale: 0.6, color: .systemOrange) }
        }
    }

    override func tale(bar index: Int) {
        if index % 8 == 1 {
            // The mirror comes alive for a while.
            stage?.element("mirror").flatMap { $0 as? Critter }?.flag = true
            fx.run(SKAction.sequence([SKAction.wait(forDuration: barSeconds * 3), SKAction.run { [weak self] in
                (self?.stage?.element("mirror") as? Critter)?.flag = false
            }]))
        }
        if index % 8 == 5 {
            pop(["HEIHO!", "GLÜCK AUF!", "HEIHO, HEIHO!"].randomElement()!, at: (dwarfs.first(where: { $0.alpha > 0.5 })?.position ?? mine) + CGPoint(x: 0, y: 160),
                in: fx, scale: 0.6, color: .systemOrange)
        }
        if index % 8 == 3 {
            // The queen, disguised, sells her apple from her broom.
            spawnWitch(y: 600)
        }
        // Apples drop from the tree now and then.
        if Double.random(in: 0...1) < 0.5 {
            let a = SKSpriteNode(texture: ComicArt.apple(poison: Double.random(in: 0...1) < 0.3), size: ComicArt.appleSize)
            a.position = CGPoint(x: 1300 + .random(in: -120...120), y: 300 + .random(in: 250...400))
            a.setScale(0.4)
            a.zPosition = 30
            fx.addChild(a)
            let fall = SKAction.moveTo(y: .random(in: 60...250), duration: 0.7)
            fall.timingMode = .easeIn
            a.run(SKAction.sequence([fall, SKAction.moveBy(x: 20, y: 30, duration: 0.15), SKAction.moveBy(x: 20, y: -30, duration: 0.15),
                                     SKAction.wait(forDuration: 3), SKAction.fadeOut(withDuration: 0.5), SKAction.removeFromParent()]))
        }
        if awake > 0 {
            awake -= 1
            if awake == 0 { (stage?.element("coffin") as? Critter)?.flag = false }
        }
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        animateSun(dt: dt)
        runDwarfs(dt: dt)
        if Double.random(in: 0...1) < Double(dt) * 5 { snow(1) }
    }

    override func dropLife() {
        super.dropLife()
        // The apple piece pops out — she's alive!
        (stage?.element("coffin") as? Critter)?.flag = true
        awake = 6
        let top = coffinPos + CGPoint(x: -20, y: 200)
        pop("HUST!", at: top, in: fx, scale: 0.7)
        let piece = SKSpriteNode(texture: ComicArt.apple(poison: true), size: ComicArt.appleSize)
        piece.position = top
        piece.setScale(0.3)
        piece.zPosition = 300
        fx.addChild(piece)
        piece.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: 300, y: 500, duration: 0.8), SKAction.rotate(byAngle: 8, duration: 0.8)]),
                                     SKAction.fadeOut(withDuration: 0.2), SKAction.removeFromParent()]))
        rain([(ComicArt.apple(poison: false), ComicArt.appleSize), (ComicArt.apple(poison: true), ComicArt.appleSize)], count: 30, scale: 0.35...0.6)
        showBurst("HEIHO!")
    }
}

// MARK: - Rapunzel

/// Sunset over a tower without a door: Rapunzel leans out of the only window and sings (notes float out), her
/// golden braid hangs down to the ground and the crew climbs it. Someone calls "Rapunzel, Rapunzel, lass dein
/// Haar herunter!"; on the drop the witch's scissors go SCHNIPP SCHNAPP and the braid falls (and grows back).
/// Thorn hedges in front (the prince fell into them).
final class RapunzelScene: FairyScene {
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 40...250 }
    override var gloom: CGFloat { 0.2 }
    override var anticKinds: [Antics.Kind] { super.anticKinds + [.climb] }
    override var trees: [Antics.Tree] { [Antics.Tree(x: 960, baseY: 240, topY: 640, z: -25.8)] }
    override var flyBand: ClosedRange<CGFloat> { 600...980 }
    override var flyerZ: CGFloat { -42 }
    override var burstWords: [String] { ["RAPUNZEL!", "SCHNIPP SCHNAPP!", "ES WAR EINMAL…", "HOKUSPOKUS!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 840), zoom: 2.6), Shot(center: CGPoint(x: 960, y: 560), zoom: 1.5),
         Shot(center: CGPoint(x: 960, y: 420), zoom: 1.9), Shot(center: CGPoint(x: 400, y: 350), zoom: 1.7)]
    }

    private let towerPos = CGPoint(x: 960, y: 230)
    private let towerScale: CGFloat = 0.82
    private var windowSpot: CGPoint {
        let w = ComicArt.towerWindow
        return towerPos + CGPoint(x: (w.midX - ComicArt.towerSize.width / 2) * towerScale, y: w.minY * towerScale)
    }
    private var braid: SKSpriteNode?
    private var braidDown = true
    private var rapunzel: Critter?

    override func buildSet() {
        sky("rapunzel", top: .rgb(0.3, 0.2, 0.55), bottom: .rgb(1, 0.62, 0.38), dot: .rgb(0.2, 0.1, 0.4))
        sun(at: CGPoint(x: 1500, y: 640), scale: 1.1)
        clouds(4, minY: 760, maxY: 1000, tint: .systemPink)
        for (i, (x, s)) in [(100.0, 1.0), (380.0, 0.8), (1420.0, 0.9), (1700.0, 1.1), (1900.0, 0.8)].enumerated() {
            let t = prop("dtree-\(i)", ComicArt.tree(i % 2), size: ComicArt.treeSize, at: CGPoint(x: x, y: 300), scale: s, grounded: false, z: -40, flipped: i % 2 == 1)
            t.color = NSColor(srgbRed: 0.5, green: 0.25, blue: 0.4, alpha: 1)
            t.colorBlendFactor = 0.3
        }
        prop("meadow", ComicArt.meadowGround(0), size: ComicArt.meadowSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -30)
        prop("tower", ComicArt.tower(), size: ComicArt.towerSize, at: towerPos, scale: towerScale, grounded: false, z: -27)
        let w = ComicArt.towerWindow
        let r = claim("rapunzel") { Critters.rapunzel(window: CGSize(width: w.width * towerScale, height: w.height * towerScale)) }
        r.position = windowSpot
        r.zPosition = -26.9
        rapunzel = r
        let b = claim("braid") { () -> Critter in
            let s = SKSpriteNode(texture: ComicArt.braid(), size: ComicArt.braidSize)
            s.name = "braid"
            s.anchorPoint = CGPoint(x: 0.5, y: 1)
            return Critters.swinging(s, amplitude: 0.03, beatsPerSwing: 4)
        }
        b.position = windowSpot + CGPoint(x: 0, y: 8)
        b.setScale(0.79)
        b.zPosition = -26
        braid = b.childNode(withName: "braid") as? SKSpriteNode
        braidDown = true
        braid?.yScale = 1
        light(0, at: windowSpot + CGPoint(x: 0, y: 40), color: .yellow, radius: 180, strength: 0.4)
        // Thorn hedges with roses in front (Dornröschen says hi).
        prop("hedge-0", ComicArt.thornHedge(), size: ComicArt.hedgeSize, at: CGPoint(x: 160, y: -50), scale: 0.85, grounded: false, z: 48)
        prop("hedge-1", ComicArt.thornHedge(), size: ComicArt.hedgeSize, at: CGPoint(x: 1780, y: -50), scale: 0.85, grounded: false, z: 48, flipped: true)
        var rng = SplitMix64(seed: 5)
        for i in 0..<8 {
            let x = CGFloat(rng.next() % 1500) + 200
            let y = CGFloat(rng.next() % 220) + 30
            if abs(x - 960) < 120 { continue }
            prop("flower-\(i)", ComicArt.flower(i), size: ComicArt.flowerSize, at: CGPoint(x: x, y: y), scale: 0.6, grounded: true)
        }
    }

    /// Music notes floating out of the window while Rapunzel sings.
    private func sing() {
        guard let r = rapunzel, r.flag else { return }
        let n = SKSpriteNode(texture: ComicArt.note(.random(in: 0..<4)), size: ComicArt.noteSize)
        n.color = ComicArt.noteColors.randomElement()!
        n.colorBlendFactor = 0.6
        n.position = windowSpot + CGPoint(x: .random(in: -20...20), y: 60)
        n.setScale(0.6)
        n.zPosition = 200
        fx.addChild(n)
        let dir: CGFloat = Bool.random() ? 1 : -1
        n.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: dir * .random(in: 80...260), y: .random(in: 120...260), duration: 2),
                                                 SKAction.rotate(byAngle: dir * 0.8, duration: 2), SKAction.fadeOut(withDuration: 2)]),
                                 SKAction.removeFromParent()]))
    }

    private func letDown() {
        guard !braidDown else { return }
        braidDown = true
        braid?.removeAllActions()
        braid?.run(SKAction.scaleY(to: 1, duration: 1.2))
        pop("HUIII!", at: windowSpot + CGPoint(x: 80, y: -100), in: fx, scale: 0.6, color: ComicArt.Fairy.blonde)
    }

    override func tale(bar index: Int) {
        if index % 8 == 2 || (!braidDown && index % 2 == 0) {
            fx.run(SKAction.sequence([SKAction.wait(forDuration: barSeconds), SKAction.run { [weak self] in self?.letDown() }]))
        }
        if index % 4 == 3 { spawnWitch() }
    }

    override func handle(_ event: VisEvent) {
        super.handle(event)
        if case .beat = event, Bool.random() { sing() }
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        animateSun(dt: dt)
    }

    override func dropLife() {
        super.dropLife()
        guard braidDown, let braid else { return }
        // SCHNIPP SCHNAPP: the witch cuts off the braid.
        braidDown = false
        let cut = windowSpot + CGPoint(x: 0, y: -20)
        let sc = SKSpriteNode(texture: ComicArt.scissors(open: true), size: ComicArt.scissorsSize)
        sc.position = cut + CGPoint(x: 90, y: 0)
        sc.zPosition = 300
        fx.addChild(sc)
        let snip = SKAction.sequence([SKAction.setTexture(ComicArt.scissors(open: false)), SKAction.wait(forDuration: 0.12),
                                      SKAction.setTexture(ComicArt.scissors(open: true)), SKAction.wait(forDuration: 0.12)])
        sc.run(SKAction.sequence([SKAction.repeat(snip, count: 3), SKAction.fadeOut(withDuration: 0.2), SKAction.removeFromParent()]))
        pop("SCHNIPP SCHNAPP!", at: cut + CGPoint(x: 120, y: 40), in: fx, scale: 0.6)
        let falling = SKSpriteNode(texture: ComicArt.braid(), size: ComicArt.braidSize)
        falling.anchorPoint = CGPoint(x: 0.5, y: 1)
        falling.position = cut
        falling.setScale(0.79)
        falling.zPosition = 30
        fx.addChild(falling)
        let drop = SKAction.moveBy(x: 0, y: -900, duration: 1)
        drop.timingMode = .easeIn
        falling.run(SKAction.sequence([SKAction.wait(forDuration: 0.4), SKAction.group([drop, SKAction.rotate(byAngle: 0.6, duration: 1)]),
                                       SKAction.fadeOut(withDuration: 0.3), SKAction.removeFromParent()]))
        braid.removeAllActions()
        braid.yScale = 0.03
        showBurst("SCHNIPP SCHNAPP!")
    }
}

// MARK: - Bremer Stadtmusikanten

/// Night in the forest on the way to Bremen (signpost: 3 km, the city's towers far away): the robbers' cottage
/// with lit windows and their treasure, the donkey, dog, cat and rooster stacked up at the window making
/// "music". Their concert scares the robbers out of the house, howling about witches and ghosts.
final class BremenScene: FairyScene {
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 40...260 }
    override var gloom: CGFloat { 0.55 }
    override var anticKinds: [Antics.Kind] { super.anticKinds + [.lightFire] }
    override var fires: [Critter] { campfire.map { [$0] } ?? [] }
    override var flyerZ: CGFloat { -48 }
    override var burstWords: [String] { ["I-A!", "KIKERIKI!", "WAU WAU!", "MIAU!", "ES WAR EINMAL…"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 1120, y: 520), zoom: 1.8), Shot(center: CGPoint(x: 1000, y: 480), zoom: 2.4),
         Shot(center: CGPoint(x: 400, y: 450), zoom: 1.6), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.4)]
    }

    private let cottagePos = CGPoint(x: 1280, y: 300)
    private let cottageScale: CGFloat = 0.8
    private let stackPos = CGPoint(x: 1040, y: 275)
    private let stackScale: CGFloat = 0.55
    private var campfire: Critter?
    private var stack: Critter?

    override func buildSet() {
        sky("bremen", top: .rgb(0.02, 0.03, 0.15), bottom: .rgb(0.15, 0.17, 0.42), dot: .rgb(0.01, 0.02, 0.08))
        moon(at: CGPoint(x: 1650, y: 880), scale: 1.0)
        var rng = SplitMix64(seed: 99)
        for i in 0..<24 {
            let star = claim("star-\(i)") { Critters.twinklingStar(scale: 0.4 + CGFloat(rng.next() % 50) / 100) }
            star.position = CGPoint(x: CGFloat(rng.next() % 1920), y: 680 + CGFloat(rng.next() % 400))
            star.zPosition = -96
        }
        let city = prop("bremen-skyline", ComicArt.bremenSkyline(), size: ComicArt.skylineSize, at: CGPoint(x: 420, y: 320), scale: 0.6, grounded: false, z: -45)
        city.color = NSColor(srgbRed: 0.2, green: 0.2, blue: 0.45, alpha: 1)
        city.colorBlendFactor = 0.5
        for (i, x) in [60.0, 760.0, 1820.0].enumerated() {
            let t = prop("btree-\(i)", ComicArt.spookyTree(i % 2), size: ComicArt.spookyTreeSize, at: CGPoint(x: x, y: 320), scale: 0.6,
                         grounded: false, z: -40, flipped: i % 2 == 1)
            t.color = NSColor(srgbRed: 0.05, green: 0.08, blue: 0.2, alpha: 1)
            t.colorBlendFactor = 0.6
        }
        prop("forest-ground", ComicArt.forestGround(), size: ComicArt.forestGroundSize, at: CGPoint(x: 960, y: 0), scale: 1, grounded: false, z: -30)
        prop("cottage", ComicArt.cottage(2), size: ComicArt.cottageSize, at: cottagePos, scale: cottageScale, grounded: false, z: -27)
        for (i, w) in ComicArt.cottageWindows.enumerated() {
            let p = cottagePos + CGPoint(x: (w.midX - ComicArt.cottageSize.width / 2) * cottageScale, y: w.midY * cottageScale)
            light(i, at: p, color: .yellow, radius: 170, strength: 0.5)
        }
        prop("signpost", ComicArt.signpost(), size: ComicArt.signpostSize, at: CGPoint(x: 230, y: 230), scale: 0.6, grounded: true)
        prop("chest-bremen", ComicArt.treasureChest(), size: ComicArt.chestSize, at: CGPoint(x: 1640, y: 120), scale: 0.8, grounded: true)
        let fire = claim("campfire-bremen") { Critters.campfire(scale: 0.6, lit: false) }
        fire.position = CGPoint(x: 620, y: 110)
        fire.setScale(0.6)
        fire.zPosition = 20
        campfire = fire
        light(2, at: CGPoint(x: 620, y: 170), color: .orange, radius: 220, strength: 0.3)
        let s = claim("bremen") { Critters.bremenStack(scale: stackScale) }
        s.position = stackPos
        s.setScale(stackScale)
        s.zPosition = 20
        stack = s
        fogBanks([(y: 300, z: -29, alpha: 0.35, scale: 1.3), (y: 20, z: 47, alpha: 0.3, scale: 1.2)],
                 tint: NSColor(srgbRed: 0.5, green: 0.6, blue: 1, alpha: 1))
    }

    private func headSpot(_ i: Int) -> CGPoint {
        stackPos + Critters.bremenHeads[i] * stackScale
    }

    /// Notes rising out of the animals' mouths.
    private func note(from i: Int) {
        let n = SKSpriteNode(texture: ComicArt.note(.random(in: 0..<4)), size: ComicArt.noteSize)
        n.color = ComicArt.noteColors.randomElement()!
        n.colorBlendFactor = 0.6
        n.position = headSpot(i)
        n.setScale(0.55)
        n.zPosition = 200
        fx.addChild(n)
        n.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: .random(in: -120...160), y: .random(in: 150...280), duration: 1.8),
                                                 SKAction.fadeOut(withDuration: 1.8)]), SKAction.removeFromParent()]))
    }

    /// The four of them burst into "song" at the window; the glass breaks and the robbers run for it.
    private func concert() {
        guard let stack else { return }
        stack.flag = true
        stack.t = barSeconds * 2
        let calls = ["I-A!", "WAU WAU!", "MIAU!", "KIKERIKI!"]
        let colors: [NSColor] = [.white, .systemOrange, .systemPink, .systemRed]
        let step = barSeconds / 4
        var seq: [SKAction] = []
        for (i, c) in calls.enumerated() {
            seq.append(SKAction.run { [weak self] in
                guard let self else { return }
                self.pop(c, at: self.headSpot(i) + CGPoint(x: 0, y: 50), in: self.fx, scale: 0.75, color: colors[i])
            })
            seq.append(SKAction.wait(forDuration: step))
        }
        seq.append(SKAction.run { [weak self] in
            guard let self else { return }
            let w = ComicArt.cottageWindows[0]
            let glass = self.cottagePos + CGPoint(x: (w.midX - ComicArt.cottageSize.width / 2) * self.cottageScale, y: w.midY * self.cottageScale)
            self.pop("KLIRR!", at: glass + CGPoint(x: 0, y: 60), in: self.fx, scale: 1, color: .cyan)
            self.puff(at: glass, in: self.fx, scale: 0.5)
            self.robbersFlee()
        })
        fx.run(SKAction.sequence(seq), withKey: "concert")
    }

    private func robbersFlee() {
        let door = cottagePos + CGPoint(x: 0, y: -10)
        for i in 0..<3 {
            let ltr = i == 1
            let y = CGFloat.random(in: 60...220)
            run(after: Double(i) * 0.5) { [weak self] in
                guard let self else { return }
                let r = Critters.robber(from: door, to: CGPoint(x: ltr ? self.size.width + 150 : -150, y: y),
                                        scale: self.scale(atY: y) * 1.15, duration: 3)
                r.zPosition = 20
                self.fx.addChild(r)
            }
        }
    }

    private func run(after t: TimeInterval, _ block: @escaping () -> Void) {
        fx.run(SKAction.sequence([SKAction.wait(forDuration: t), SKAction.run(block)]))
    }

    override func tale(bar index: Int) {
        if index % 8 == 4 { concert() }
        if Double.random(in: 0...1) < 0.3 { spawnWitch() }
        if Double.random(in: 0...1) < 0.35 {
            let bat = Critters.flyer(.bat, y: .random(in: flyBand), leftToRight: Bool.random(), scale: .random(in: 0.4...0.7), duration: .random(in: 4...7))
            bat.zPosition = flyerZ + 1
            fx.addChild(bat)
        }
    }

    override func handle(_ event: VisEvent) {
        super.handle(event)
        if case .beat = event { note(from: .random(in: 0..<4)) }
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
    }

    override func dropLife() {
        super.dropLife()
        concert()
        for i in 0..<4 {
            run(after: Double(i) * 0.3) { [weak self] in
                guard let self else { return }
                self.fireworks(at: CGPoint(x: .random(in: 300...1600), y: .random(in: 650...950)),
                               color: [.systemPink, .yellow, .cyan, .orange][i])
            }
        }
        showBurst("KIKERIKI!")
    }
}
