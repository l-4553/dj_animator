import DJAnimatorCore
import SpriteKit

/// What every Goa set shares: folk in tie-dye headbands, goaMarigold wreaths, straw hats and crochet caps (all with
/// crew faces), speaker stacks pumping with the kick, things that spin (mandalas, fire poi), marigolds on the drop.
class GoaScene: ForestScene {
    override var gloom: CGFloat { 0.05 }
    override var butterflies: Bool { false }
    override var folkHat: Int? { 100 + Int.random(in: 0..<4) }
    override var dropRain: [(SKTexture, CGSize)] { (0..<3).map { (ComicArt.goaMarigold($0), ComicArt.goaMarigoldSize) } }
    override var burstWords: [String] { ["GOA!", "FULL MOON!", "PSYCHEDELISCH!", "TRANCE!", "NAMASTE!", "ANJUNA!", "4 UHR MORGENS!"] }

    /// Speaker stacks that pump with the kick (with their resting scale).
    private var pumps: [(SKNode, CGFloat)] = []
    /// Things that turn (with their speed in radians per second).
    var spinners: [(SKNode, CGFloat)] = []
    /// Extra spin speed on the drop, running down again.
    var spinBoost: CGFloat = 0

    func sandGround(_ kind: Int, top: CGFloat = 310) {
        prop("goa-sand-\(kind)", ComicArt.goaSandFloor(kind), size: ComicArt.goaSandFloorSize, at: CGPoint(x: 960, y: top - 560), scale: 1, grounded: false, z: -56)
    }

    func palm(_ key: String, kind: Int, at p: CGPoint, scale: CGFloat, z: CGFloat, flipped: Bool = false) {
        prop(key, ComicArt.goaPalm(kind), size: ComicArt.goaPalmSize, at: p, scale: scale, grounded: false, z: z, flipped: flipped)
    }

    /// Where a garland can be tied to a palm put up with `palm(…)`: just under its crown.
    func palmTop(kind: Int, at p: CGPoint, scale: CGFloat, flipped: Bool = false) -> CGPoint {
        let bend: CGFloat = [80, -70, 130][kind % 3]
        return CGPoint(x: p.x + (flipped ? -1 : 1) * bend * 0.93 * scale, y: p.y + 625 * scale)
    }

    /// Where a garland can be tied to the bamboo booth's roof (left or right eave).
    func boothEave(_ booth: CGPoint, scale: CGFloat, right: Bool) -> CGPoint {
        CGPoint(x: booth.x + (right ? 268 : -268) * scale, y: booth.y + 396 * scale)
    }

    /// The DJ's name on a neon board standing on the booth's roof, with the place's name small above it.
    /// The DJ's name on the booth's board, just above the thatched roof.
    func boothSign(_ booth: SKNode) {
        djSign(on: booth, at: CGPoint(x: 0, y: 350), width: 360, height: 84, style: .neon, z: 0.1)
    }

    func stack(_ key: String, at p: CGPoint, scale: CGFloat, z: CGFloat) {
        let s = claim(key) { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.goaSpeakerStack(), size: ComicArt.goaSpeakerStackSize)
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            return s
        }
        s.position = p
        s.zPosition = z
        s.setScale(scale)
        pumps.append((s, scale))
    }

    /// Someone at a fixed spot (DJ, seller, drummer); cheers on the drop.
    @discardableResult
    /// `onGround`: stands among the crowd, so it's sorted by its feet with the crew (lower feet in front);
    /// otherwise it keeps `z` (behind a booth, a stall or on a stage).
    func local(_ key: String, at p: CGPoint, scale: CGFloat, z: CGFloat, mode: Int = 0, hat: Int? = nil, flipped: Bool = false, onGround: Bool = false) -> Critter {
        let c = put(key, at: p, z: onGround ? 10 : z, scale: scale) { Critters.treeFolk(scale: scale, hat: hat ?? folkHat) }
        c.depth = onGround ? .land : .none
        c.mode = mode
        if flipped { c.xScale = -abs(c.xScale) }
        if !locals.contains(where: { $0 === c }) { locals.append(c) }
        return c
    }

    /// A DJ behind the bamboo booth whose bottom is at `y`.
    func boothDJ(_ key: String, boothAt p: CGPoint, scale: CGFloat, z: CGFloat) {
        let bottom = p.y
        local(key, at: CGPoint(x: p.x, y: bottom + 60 * scale), scale: 0.62 * scale, z: z - 0.5, mode: 3)
    }

    /// A fire dancer: swings two burning poi around in circles.
    func fireDancer(_ key: String, at p: CGPoint, scale: CGFloat, z: CGFloat) {
        let c = local(key, at: p, scale: scale, z: z, mode: 1, onGround: true)
        let poi = c.childNode(withName: "poi") ?? {
            let n = SKNode()
            n.name = "poi"
            n.position = CGPoint(x: 0, y: 190)
            n.zPosition = 2
            for s: CGFloat in [-1, 1] {
                let ball = SKShapeNode(circleOfRadius: 20)
                ball.fillColor = .systemOrange
                ball.strokeColor = .systemYellow
                ball.lineWidth = 8
                ball.glowWidth = 14
                ball.position = CGPoint(x: s * 120, y: 0)
                let tail = SKShapeNode(circleOfRadius: 12)
                tail.fillColor = .systemYellow
                tail.strokeColor = .clear
                tail.alpha = 0.6
                tail.position = CGPoint(x: s * 100, y: s * -40)
                n.addChild(tail)
                n.addChild(ball)
            }
            c.addChild(n)
            return n
        }()
        spinners.append((poi, 7))
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        let k = CGFloat(music.kick)
        for (s, base) in pumps { s.yScale = base * (1 + 0.05 * k); s.xScale = base * (1 + 0.02 * k) }
        spinBoost = max(0, spinBoost - dt * 1.5)
        for (n, speed) in spinners { n.zRotation += dt * speed * (1 + spinBoost) * (0.6 + 0.6 * CGFloat(music.energy)) }
    }

    override func onDrop() { spinBoost = 5 }
}

// MARK: - Full moon on Anjuna beach

/// Where it all began: a full moon party on Anjuna beach. The moon over the Arabian Sea, palms, a bamboo booth
/// between two speaker stacks, lanterns, fire dancers swinging poi, shooting stars.
final class FullMoonScene: GoaScene {
    override var gloom: CGFloat { 0.1 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 420), zoom: 1.6), Shot(center: CGPoint(x: 1400, y: 640), zoom: 1.7), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private var strings: [Critter] = []

    override func buildSet() {
        sky("goa-night", top: .rgb(0.04, 0.02, 0.18), bottom: .rgb(0.28, 0.1, 0.42), dot: .rgb(0.35, 0.2, 0.55))
        moon(at: CGPoint(x: 1480, y: 860), scale: 1.1)
        sea("goa-sea", y: 260, height: 150, z: -58, deep: .rgb(0.05, 0.08, 0.3), light: .rgb(0.45, 0.45, 0.8))
        sandGround(1)
        palm("palm-l1", kind: 0, at: CGPoint(x: 110, y: 150), scale: 1.0, z: -45)
        palm("palm-l2", kind: 2, at: CGPoint(x: 330, y: 250), scale: 0.75, z: -46)
        palm("palm-r1", kind: 1, at: CGPoint(x: 1820, y: 150), scale: 1.0, z: -45)
        stack("stack-l", at: CGPoint(x: 560, y: 150), scale: 0.62, z: -41)
        stack("stack-r", at: CGPoint(x: 1360, y: 150), scale: 0.62, z: -41)
        let booth = CGPoint(x: 960, y: 170)
        let b = prop("booth", ComicArt.goaBambooBooth(""), size: ComicArt.goaBoothSize, at: booth, scale: 0.9, grounded: false, z: -40)
        boothSign(b)
        boothDJ("dj", boothAt: booth, scale: 0.9, z: -40)
        // Lanterns strung from the palms to the booth's eaves
        strings = [
            garland("anjuna-l", from: palmTop(kind: 0, at: CGPoint(x: 110, y: 150), scale: 1), to: boothEave(booth, scale: 0.9, right: false), sag: 70, z: -38),
            garland("anjuna-r", from: boothEave(booth, scale: 0.9, right: true), to: palmTop(kind: 1, at: CGPoint(x: 1820, y: 150), scale: 1), sag: 70, z: -38),
            garland("anjuna-back", from: palmTop(kind: 2, at: CGPoint(x: 330, y: 250), scale: 0.75), to: palmTop(kind: 0, at: CGPoint(x: 110, y: 150), scale: 1), sag: 40, z: -46.5, lanternScale: 0.6),
        ]
        fireDancer("poi-l", at: CGPoint(x: 330, y: 120), scale: 0.6, z: 40)
        fireDancer("poi-r", at: CGPoint(x: 1600, y: 110), scale: 0.6, z: 40)
        light(0, at: CGPoint(x: 960, y: 330), color: .systemPurple, radius: 520, strength: 0.4)
        light(1, at: CGPoint(x: 330, y: 300), color: .systemOrange, radius: 260, strength: 0.4)
        light(2, at: CGPoint(x: 1600, y: 290), color: .systemOrange, radius: 260, strength: 0.4)
    }

    override func happening(bar index: Int) {
        if index % 4 == 1 { shootingStar(minY: 760) }
        if index % 8 == 6 { pop(["FULL MOON!", "ANJUNA!", "SINCE 1976!"].randomElement()!, at: CGPoint(x: 960, y: 640), in: fx, scale: 0.6, color: .systemYellow) }
    }

    override func onDrop() {
        super.onDrop()
        for s in strings { s.t = 8 }
        pop("FULL MOON PARTY!", at: CGPoint(x: 960, y: 760), in: fx, scale: 1.2, color: .systemYellow)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        animateMoon()
    }
}

// MARK: - UV jungle

/// Deep in the palm jungle under black light: string-art mandalas spinning and glowing, painted tapestries,
/// a goaParachute over the floor, stacks and a booth, neon lights.
final class UVJungleScene: GoaScene {
    override var gloom: CGFloat { 0.12 }
    override var burstWords: [String] { ["UV!", "PSYCHEDELISCH!", "FLUORO!", "TRANCE!", "GOA!", "BLACKLIGHT!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 620), zoom: 1.6), Shot(center: CGPoint(x: 420, y: 560), zoom: 1.8), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private var mandalas: [SKSpriteNode] = []

    override func buildSet() {
        sky("goa-uv", top: .rgb(0.02, 0, 0.08), bottom: .rgb(0.12, 0.02, 0.24), dot: .rgb(0.3, 0, 0.45))
        backdrop(1, y: 260)
        ground(1)
        prop("goaParachute", ComicArt.goaParachute(), size: ComicArt.goaParachuteSize, at: CGPoint(x: 960, y: 745), scale: 1.15, grounded: false, z: -50)
        for (i, x) in [CGFloat(150), 660, 1260, 1770].enumerated() {
            prop("goaTapestry-\(i)", ComicArt.goaTapestry(i), size: ComicArt.goaTapestrySize, at: CGPoint(x: x, y: 300), scale: 0.62, grounded: false, z: -49)
        }
        mandalas = [(CGFloat(410), CGFloat(650), CGFloat(0.62)), (960, 700, 0.95), (1510, 650, 0.62)].enumerated().map { i, m in
            let s = claim("goaMandala-\(i)") { SKSpriteNode(texture: ComicArt.goaMandala(i), size: ComicArt.goaMandalaSize) }
            s.position = CGPoint(x: m.0, y: m.1)
            s.zPosition = -48
            s.setScale(m.2)
            s.userData = ["base": m.2]
            spinners.append((s, i % 2 == 0 ? 0.5 : -0.35))
            return s
        }
        stack("stack-l", at: CGPoint(x: 260, y: 120), scale: 0.6, z: -41)
        stack("stack-r", at: CGPoint(x: 1660, y: 120), scale: 0.6, z: -41)
        // The tapestries and mandalas hang on cords from the parachute (the cords run behind them).
        let cords = claim("uv-cords") { () -> SKShapeNode in
            let p = CGMutablePath()
            for x in [CGFloat(150), 660, 1260, 1770] { p.move(to: CGPoint(x: x, y: 600)); p.addLine(to: CGPoint(x: x, y: 880)) }
            for (x, y) in [(CGFloat(410), CGFloat(650)), (1510, 650)] { p.move(to: CGPoint(x: x, y: y)); p.addLine(to: CGPoint(x: x, y: 900)) }
            let s = SKShapeNode(path: p)
            s.strokeColor = NSColor(srgbRed: 0.75, green: 1, blue: 0.4, alpha: 0.85)
            s.lineWidth = 3
            s.glowWidth = 2
            return s
        }
        cords.zPosition = -49.5
        let booth = CGPoint(x: 960, y: 160)
        let b = prop("booth", ComicArt.goaBambooBooth(""), size: ComicArt.goaBoothSize, at: booth, scale: 0.85, grounded: false, z: -40)
        boothSign(b)
        boothDJ("dj", boothAt: booth, scale: 0.85, z: -40)
        light(0, at: CGPoint(x: 410, y: 650), color: .magenta, radius: 380, strength: 0.5)
        light(1, at: CGPoint(x: 960, y: 700), color: .cyan, radius: 460, strength: 0.5)
        light(2, at: CGPoint(x: 1510, y: 650), color: .green, radius: 380, strength: 0.5)
    }

    override func happening(bar index: Int) {
        if index % 8 == 0 { spinners = spinners.map { ($0.0, -$0.1) } }
        if index % 4 == 3 { pop(["UV!", "FLUORO!", "OM!"].randomElement()!, at: CGPoint(x: .random(in: 400...1500), y: 860), in: fx, scale: 0.55, color: .green) }
    }

    override func onDrop() {
        super.onDrop()
        pop("BLACKLIGHT!", at: CGPoint(x: 960, y: 860), in: fx, scale: 1.2, color: .magenta)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        let k = CGFloat(music.kick)
        for m in mandalas { let b = m.userData?["base"] as? CGFloat ?? 1; m.setScale(b * (1 + 0.06 * k)) }
    }
}

// MARK: - Anjuna flea market

/// The Wednesday flea market by the beach: stalls with spices, scarves, brass lamps and jewellery, sellers
/// calling out, a chai cart, and a holy cow taking her time across the market.
final class FleaMarketScene: GoaScene {
    override var burstWords: [String] { ["FLOHMARKT!", "GOOD PRICE!", "HANDGEMACHT!", "CHAI!", "ANJUNA!", "NAMASTE!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 700, y: 400), zoom: 1.7), Shot(center: CGPoint(x: 1450, y: 420), zoom: 1.7), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private let stalls: [CGFloat] = [250, 700, 1180, 1630]

    override func buildSet() {
        sky("goa-day", top: .rgb(0.2, 0.55, 1), bottom: .rgb(0.85, 0.95, 1), dot: .rgb(0.6, 0.85, 1))
        sun(at: CGPoint(x: 1700, y: 930), scale: 0.6, dip: 0)
        clouds(3, minY: 820, maxY: 980)
        sea("goa-sea-day", y: 330, height: 110, z: -58, deep: .rgb(0.05, 0.45, 0.7), light: .rgb(0.35, 0.85, 0.95))
        sandGround(0, top: 350)
        palm("palm-l", kind: 0, at: CGPoint(x: 40, y: 230), scale: 0.95, z: -47)
        palm("palm-r", kind: 1, at: CGPoint(x: 1880, y: 230), scale: 0.95, z: -47)
        let s: CGFloat = 0.72, y: CGFloat = 215
        let bottom = y
        for (i, x) in stalls.enumerated() {
            prop("stall-\(i)", ComicArt.goaStallBack(i), size: ComicArt.goaStallSize, at: CGPoint(x: x, y: y), scale: s, grounded: false, z: -44)
            local("seller-\(i)", at: CGPoint(x: x, y: bottom + 40), scale: 0.42, z: -43.5, mode: i % 2 == 0 ? 1 : 0, flipped: i % 2 == 1)
            prop("table-\(i)", ComicArt.goaStallTable(i), size: ComicArt.goaStallTableSize, at: CGPoint(x: x, y: bottom), scale: s, grounded: false, z: -43)
        }
        prop("chai", ComicArt.goaChaiStand(), size: ComicArt.goaChaiSize, at: CGPoint(x: 1405, y: 150), scale: 0.44, grounded: true, z: 10)
    }

    /// The cow strolls across the market, in no hurry at all.
    private func cow() {
        let ltr = Bool.random()
        let c = SKSpriteNode(texture: ComicArt.cow(), size: ComicArt.cowSize)
        c.xScale = ltr ? -1.3 : 1.3
        c.yScale = 1.3
        c.position = CGPoint(x: ltr ? -150 : 2070, y: .random(in: 90...150))
        c.zPosition = 45
        fx.addChild(c)
        let bob = SKAction.repeatForever(SKAction.sequence([SKAction.moveBy(x: 0, y: 6, duration: 0.35), SKAction.moveBy(x: 0, y: -6, duration: 0.35)]))
        c.run(bob)
        c.run(SKAction.sequence([SKAction.moveTo(x: ltr ? 2070 : -150, duration: 26), SKAction.removeFromParent()]))
        pop("MUH!", at: CGPoint(x: ltr ? 200 : 1720, y: 330), in: fx, scale: 0.5, color: .white)
    }

    override func happening(bar index: Int) {
        if index % 16 == 2 { cow() }
        if index % 2 == 1 {
            let x = stalls.randomElement()!
            pop(["GOOD PRICE!", "NUR 100 RUPIEN!", "LOOKING IS FREE!", "HANDGEMACHT!", "CHAI CHAI!"].randomElement()!, at: CGPoint(x: x, y: 560), in: fx, scale: 0.45, color: .white)
        }
    }

    override func onDrop() {
        super.onDrop()
        cow()
        pop("FLOHMARKT!", at: CGPoint(x: 960, y: 820), in: fx, scale: 1.2, color: .systemOrange)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        animateSun(dt: dt)
    }
}

// MARK: - Chapora Fort at sunset

/// Sunset at Chapora Fort: the red laterite walls on the hill with folk dancing on the battlements, the sun
/// sinking into the Arabian Sea, painted fishing boats bobbing, a drum circle on the beach.
final class ChaporaScene: GoaScene {
    override var burstWords: [String] { ["SUNSET!", "CHAPORA!", "BOM BOM!", "GOA!", "SHANTI!", "WOW!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 1280, y: 560), zoom: 1.7), Shot(center: CGPoint(x: 450, y: 380), zoom: 1.8), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private var boats: [(SKSpriteNode, CGFloat)] = []

    override func buildSet() {
        sky("goa-sunset", top: .rgb(0.3, 0.12, 0.45), bottom: .rgb(1, 0.62, 0.3), dot: .rgb(1, 0.72, 0.5))
        sun(at: CGPoint(x: 520, y: 470), scale: 1.0, dip: 220)
        sea("goa-sea-sunset", y: 0, height: 400, z: -58, deep: .rgb(0.3, 0.12, 0.4), light: .rgb(1, 0.55, 0.35))
        sandGround(2, top: 290)
        let fort = CGPoint(x: 1300, y: 170), fs: CGFloat = 0.82
        prop("fort", ComicArt.goaChaporaFort(), size: ComicArt.goaFortSize, at: fort, scale: fs, grounded: false, z: -45)
        let walk = fort.y + ComicArt.goaFortWalk * fs
        deckFolk("wall", at: [1000, 1130, 1260, 1390, 1520], y: walk, scale: 0.36, z: -44.5)
        boats = [(CGFloat(180), CGFloat(360), CGFloat(0.55), 0), (520, 330, 0.7, 1), (300, 300, 0.45, 2)].enumerated().map { i, b in
            let s = claim("boat-\(i)") { SKSpriteNode(texture: ComicArt.goaFishingBoat(b.3), size: ComicArt.goaBoatSize) }
            s.position = CGPoint(x: b.0, y: b.1)
            s.zPosition = -57 + CGFloat(i) * 0.1
            s.setScale(b.2)
            return (s, b.1)
        }
        // The drum circle
        for (i, x) in [CGFloat(260), 420, 580].enumerated() {
            let d = local("drummer-\(i)", at: CGPoint(x: x, y: 170 - CGFloat(i % 2) * 30), scale: 0.62, z: 30 + CGFloat(i), mode: 7, flipped: i == 2, onGround: true)
            if d.childNode(withName: "drum") == nil {
                let drum = SKSpriteNode(texture: ComicArt.goaDjembe(i), size: ComicArt.goaDjembeSize)
                drum.name = "drum"
                drum.anchorPoint = CGPoint(x: 0.5, y: 0)
                drum.position = CGPoint(x: 40, y: 0)
                drum.zPosition = 2
                d.addChild(drum)
            }
        }
        light(0, at: CGPoint(x: 520, y: 420), color: .systemOrange, radius: 600, strength: 0.35)
    }

    override func happening(bar index: Int) {
        if index % 2 == 0 { pop(["BOM!", "BOM BOM!", "TAK!"].randomElement()!, at: CGPoint(x: .random(in: 260...580), y: 360), in: fx, scale: 0.45, color: .systemYellow) }
        if index % 8 == 5 { pop("CHAPORA FORT · 1617", at: CGPoint(x: 1300, y: 760), in: fx, scale: 0.5, color: .white) }
    }

    override func onDrop() {
        super.onDrop()
        pop("SONNENUNTERGANG!", at: CGPoint(x: 960, y: 820), in: fx, scale: 1.2, color: .systemOrange)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        animateSun(dt: dt)
        let b = CGFloat(beat)
        for (i, (s, y)) in boats.enumerated() {
            s.position.y = y + 8 * sin(b * .pi / 2 + CGFloat(i))
            s.zRotation = 0.05 * sin(b * .pi / 2 + CGFloat(i) * 1.7)
        }
    }
}

// MARK: - Hilltop, Vagator

/// Hilltop in Vagator: the stage in the palm jungle with its neon-framed back wall, a giant goaMandala turning
/// behind the DJ, stacks left and right, lasers sweeping over the crowd.
final class HilltopScene: GoaScene {
    override var gloom: CGFloat { 0.1 }
    override var burstWords: [String] { ["HILLTOP!", "VAGATOR!", "TRANCE!", "LASER!", "GOA!", "NOCH LAUTER!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 520), zoom: 1.6), Shot(center: CGPoint(x: 960, y: 700), zoom: 2.0), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private var lasers: [SKShapeNode] = []
    private let origin = CGPoint(x: 960, y: 600)

    override func buildSet() {
        sky("goa-hill", top: .rgb(0.03, 0.02, 0.12), bottom: .rgb(0.2, 0.06, 0.35), dot: .rgb(0.3, 0.1, 0.5))
        backdrop(1, y: 240)
        ground(1)
        palm("palm-l", kind: 2, at: CGPoint(x: 90, y: 160), scale: 0.95, z: -47)
        palm("palm-r", kind: 0, at: CGPoint(x: 1830, y: 160), scale: 0.95, z: -47, flipped: true)
        let st = CGPoint(x: 960, y: 200), ss: CGFloat = 0.95
        let stage = prop("stage", ComicArt.goaHilltopStage(), size: ComicArt.goaHilltopSize, at: st, scale: ss, grounded: false, z: -44)
        djSign(on: stage, at: CGPoint(x: 0, y: 540), width: 600, height: 130, style: .neon, mount: .posts(28), z: -0.1)
        let bottom = st.y, deck = bottom + ComicArt.goaHilltopDeck * ss
        let m = claim("big-goaMandala") { SKSpriteNode(texture: ComicArt.goaMandala(1), size: ComicArt.goaMandalaSize) }
        m.position = CGPoint(x: 960, y: deck + 190)
        m.zPosition = -43.8
        m.setScale(0.62)
        spinners.append((m, 0.4))
        local("dj", at: CGPoint(x: 960, y: deck - 4), scale: 0.5, z: -43, mode: 3)
        deckFolk("stage-dancers", at: [640, 1280], y: deck - 4, scale: 0.42, z: -43.2)
        stack("stack-l", at: CGPoint(x: 330, y: 150), scale: 0.66, z: -41)
        stack("stack-r", at: CGPoint(x: 1590, y: 150), scale: 0.66, z: -41)
        // Lanterns from the palms to the top corners of the stage frame
        let corner = { (x: CGFloat) in CGPoint(x: st.x + (x - 500) * ss, y: st.y + 515 * ss) }
        garland("hill-l", from: palmTop(kind: 2, at: CGPoint(x: 90, y: 160), scale: 0.95), to: corner(84), sag: 60, z: -46, lanternScale: 0.75)
        garland("hill-r", from: corner(916), to: palmTop(kind: 0, at: CGPoint(x: 1830, y: 160), scale: 0.95, flipped: true), sag: 60, z: -46, lanternScale: 0.75)
        lasers = (0..<6).map { i in
            let l = claim("laser-\(i)") { () -> SKShapeNode in
                let p = CGMutablePath()
                p.move(to: .zero); p.addLine(to: CGPoint(x: 0, y: -1400))
                let s = SKShapeNode(path: p)
                s.lineWidth = 6
                s.glowWidth = 8
                s.blendMode = .add
                return s
            }
            l.strokeColor = [NSColor.green, .cyan, .magenta][i % 3]
            l.position = origin
            l.zPosition = 260
            l.alpha = 0.55
            return l
        }
        light(0, at: CGPoint(x: 960, y: 520), color: .magenta, radius: 600, strength: 0.45)
    }

    override func happening(bar index: Int) {
        let cols: [NSColor] = [.green, .cyan, .magenta, .yellow]
        for (i, l) in lasers.enumerated() { l.strokeColor = cols[(index + i) % cols.count] }
        if index % 8 == 4 { pop("HILLTOP!", at: CGPoint(x: 960, y: 900), in: fx, scale: 0.7, color: .green) }
    }

    override func onDrop() {
        super.onDrop()
        pop("LASERSHOW!", at: CGPoint(x: 960, y: 880), in: fx, scale: 1.2, color: .cyan)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        let b = CGFloat(beat), fast = 1 + spinBoost * 0.5
        for (i, l) in lasers.enumerated() {
            let side: CGFloat = i % 2 == 0 ? 1 : -1
            l.zRotation = side * (0.25 + 0.9 * abs(sin(b * .pi / 4 * fast + CGFloat(i) * 0.6)))
            l.alpha = 0.25 + 0.5 * CGFloat(music.kick)
        }
    }
}

// MARK: - Sunrise

/// Six in the morning: the sun comes up behind the palms, the sea turns pink, the party is still going.
/// Cows doze on the sand, the chai cart is busy, a motorbike waits to take someone home.
final class SunriseScene: GoaScene {
    override var burstWords: [String] { ["GUTEN MORGEN GOA!", "NOCH EIN TRACK!", "SUNRISE!", "CHAI?", "6 UHR!", "WEITER!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 1400, y: 560), zoom: 1.6), Shot(center: CGPoint(x: 500, y: 380), zoom: 1.8), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }

    override func buildSet() {
        sky("goa-dawn", top: .rgb(0.42, 0.55, 0.9), bottom: .rgb(1, 0.76, 0.62), dot: .rgb(1, 0.82, 0.72))
        sun(at: CGPoint(x: 1450, y: 640), scale: 0.85, dip: 120)
        clouds(4, minY: 760, maxY: 960, tint: NSColor(srgbRed: 1, green: 0.85, blue: 0.85, alpha: 1))
        sea("goa-sea-dawn", y: 280, height: 140, z: -58, deep: .rgb(0.35, 0.4, 0.7), light: .rgb(1, 0.78, 0.7))
        sandGround(2)
        palm("palm-1", kind: 1, at: CGPoint(x: 1240, y: 250), scale: 0.9, z: -47)
        palm("palm-2", kind: 0, at: CGPoint(x: 1700, y: 220), scale: 1.0, z: -46, flipped: true)
        palm("palm-3", kind: 2, at: CGPoint(x: 120, y: 200), scale: 0.85, z: -46)
        prop("chai", ComicArt.goaChaiStand(), size: ComicArt.goaChaiSize, at: CGPoint(x: 1560, y: 170), scale: 0.65, grounded: true, z: 10)
        local("chai-wallah", at: CGPoint(x: 1680, y: 175), scale: 0.48, z: -42.5, mode: 0, flipped: true, onGround: true)
        prop("bike", ComicArt.goaEnfield(), size: ComicArt.goaEnfieldSize, at: CGPoint(x: 360, y: 170), scale: 0.75, grounded: true, z: 10)
        for (i, p) in [CGPoint(x: 760, y: 250), CGPoint(x: 1080, y: 230)].enumerated() {
            let c = claim("cow-\(i)") { SKSpriteNode(texture: ComicArt.cow(), size: ComicArt.cowSize) }
            c.position = p
            c.zPosition = -42 + CGFloat(i) * 0.1
            c.xScale = i == 0 ? 1.1 : -1.1
            c.yScale = 1.1
        }
        stack("stack", at: CGPoint(x: 560, y: 160), scale: 0.5, z: -41)
        light(0, at: CGPoint(x: 1450, y: 640), color: .systemOrange, radius: 520, strength: 0.35)
    }

    override func happening(bar index: Int) {
        if index % 4 == 2 { pop(["CHAI?", "GUTEN MORGEN!", "NOCH EIN TRACK!", "MUH!"].randomElement()!, at: CGPoint(x: .random(in: 500...1600), y: 560), in: fx, scale: 0.5, color: .white) }
    }

    override func onDrop() {
        super.onDrop()
        pop("SUNRISE!", at: CGPoint(x: 960, y: 820), in: fx, scale: 1.3, color: .systemYellow)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        animateSun(dt: dt)
    }
}
