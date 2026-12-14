import DJAnimatorCore
import SpriteKit

private typealias Sea = ComicArt.Sea

// MARK: - Home street

/// The street where the town lives: the teapot house puffing bubbles from its spout, the grand piano playing
/// itself, fish-tin towers, jar lamps, mailboxes, snail taxis and the Ferris wheel turning behind the roofs.
final class SeaStreetScene: DeepSeaScene {
    override var floor: ClosedRange<CGFloat> { 40...250 }
    override var strollers: Int { 6 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 500, y: 520), zoom: 1.6), Shot(center: CGPoint(x: 1380, y: 520), zoom: 1.6),
         Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5), Shot(center: CGPoint(x: 1000, y: 700), zoom: 1.7)]
    }
    private var teapot: Critter?, piano: Critter?, spout: Critter?, wheel: Critter?

    override func buildSet() {
        water("strasse", top: .rgb(0.36, 0.83, 0.95), bottom: .rgb(0.12, 0.55, 0.78), print: .rgb(0.62, 0.95, 0.85))
        prop("skyline-0", ComicArt.skyline(0), size: ComicArt.seaSkylineSize, at: CGPoint(x: 960, y: 290), scale: 1, grounded: false, z: -60)
        wheel = put("sea-wheel", at: CGPoint(x: 1000, y: 640), z: -55, scale: 0.8) { Critters.ferrisWheel(scale: 0.8) }
        ground(ComicArt.seabed(1), ComicArt.seabedSize, key: "seabed-1")
        kelps([(60, 300, 0.95, -29), (760, 310, 0.7, -29), (1860, 300, 1.0, -29), (1120, 305, 0.6, -29)])
        for (i, (x, s)) in [(CGFloat(800), CGFloat(0.72)), (1105, 0.8)].enumerated() {
            put("tin-\(i)", at: CGPoint(x: x, y: 296), z: -28, scale: s) { Critters.bouncy(ComicArt.tinTower(i), ComicArt.tinHouseSize, amount: 0.03, sway: 0.01, shift: Double(i) * 0.5) }
        }
        teapot = put("teapot", at: CGPoint(x: 410, y: 288), z: -27, scale: 1) { Critters.bouncy(ComicArt.teapotHouse(), ComicArt.teapotSize, amount: 0.035, sway: 0.008) }
        spout = put("spout", at: CGPoint(x: 410, y: 288) + ComicArt.teapotSpout, z: -26) { Critters.steam(scale: 0.7, bubbly: true) }
        piano = put("piano-house", at: CGPoint(x: 1500, y: 284), z: -27, scale: 0.98) { Critters.pianoHouse(scale: 0.98) }
        for (i, x) in [CGFloat(700), 1230].enumerated() {
            prop("lamp-\(i)", ComicArt.jarLamp(), size: ComicArt.lampSize, at: CGPoint(x: x, y: 262), scale: 0.95, grounded: false, z: -25)
            light(i, at: CGPoint(x: x, y: 508), color: .systemYellow, radius: 190, strength: 0.4)
        }
        prop("mail-0", ComicArt.mailbox(0), size: ComicArt.mailboxSize, at: CGPoint(x: 150, y: 250), scale: 0.8)
        prop("mail-1", ComicArt.mailbox(1), size: ComicArt.mailboxSize, at: CGPoint(x: 1800, y: 252), scale: 0.8, flipped: true)
        corals([(70, 60, 0.8, 0), (1850, 50, 0.9, 1), (1000, 20, 0.55, 2)])
        prop("urchin", ComicArt.urchin(), size: ComicArt.urchinSize, at: CGPoint(x: 620, y: 24), scale: 0.6)
        plankton(at: CGPoint(x: 330, y: 34), scale: 0.8)
        airBubbles()
    }

    override func happening(bar index: Int) {
        if index % 4 == 2 { pop("BLUBB!", at: CGPoint(x: 700, y: 720), in: fx, scale: 0.5, color: .cyan) }
    }

    override func onDrop() {
        // The teapot boils over, the piano goes wild, the wheel races.
        for c in [teapot, piano, spout, wheel] { c?.t = 8 }
        pop("PFIIIIT!", at: CGPoint(x: 660, y: 760), in: fx, scale: 1.2, color: .cyan)
    }
}

// MARK: - Inside the homes

/// Both houses cut open: the hermit crab's porcelain room with hammock and gramophone, the golden inside of the
/// piano with its hammer beds and the string trampoline. The party runs through a hole in the wall.
final class SeaHomesScene: DeepSeaScene {
    override var openWater: Bool { false }
    override var floor: ClosedRange<CGFloat> { 30...210 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 460, y: 480), zoom: 1.7), Shot(center: CGPoint(x: 1450, y: 480), zoom: 1.7), Shot(center: CGPoint(x: 960, y: 290), zoom: 1.6)]
    }
    private var dancers: [Critter] = []
    override var locals: [Critter] { dancers }

    override func buildSet() {
        water("wohnungen", top: .rgb(0.2, 0.62, 0.85), bottom: .rgb(0.08, 0.35, 0.62), print: .rgb(0.45, 0.85, 0.95))
        prop("homes", ComicArt.homesInside(), size: ComicArt.homesSize, at: CGPoint(x: 960, y: 230), scale: 1, grounded: false, z: -35)
        ground(ComicArt.galleyFloor(), ComicArt.galleyFloorSize, key: "parquet", y: -90)
        put("hammock", at: CGPoint(x: 250, y: 560), z: -25, scale: 0.85) { Critters.hammock(scale: 0.85) }
        put("gramophone", at: CGPoint(x: 820, y: 244), z: -24, scale: 1) { Critters.gramophone(scale: 1) }
        put("hermit-0", at: CGPoint(x: 560, y: 214), scale: 0.95) { Critters.hermit(scale: 0.95) }
        put("trampoline", at: CGPoint(x: 1500, y: 216), scale: 0.9) { Critters.trampoline(scale: 0.9) }
        // House guests on the spoon floor and the hammer beds
        let spots: [(CGFloat, CGFloat, CGFloat)] = [(120, 636, 0.62), (400, 636, 0.66), (1110, 740, 0.5), (1320, 784, 0.5), (1740, 784, 0.5)]
        dancers = spots.enumerated().map { i, s in
            let c = put("guest-\(i)", at: CGPoint(x: s.0, y: s.1), z: -24, scale: s.2) { Critters.resident(scale: s.2, look: 137 + i * 7919) }
            c.depth = .none
            return c
        }
        light(0, at: CGPoint(x: 460, y: 820), color: .systemOrange, radius: 420, strength: 0.25)
        light(1, at: CGPoint(x: 1480, y: 840), color: .systemYellow, radius: 460, strength: 0.25)
        corals([(40, 30, 0.6, 4), (1880, 30, 0.7, 5)])
        plankton(at: CGPoint(x: 1180, y: 40), scale: 0.8)
        airBubbles()
    }

    override func onDrop() {
        pop("HAUSPARTY!", at: CGPoint(x: 960, y: 560), in: fx, scale: 1.3, color: .systemPink)
        for x: CGFloat in [880, 960, 1040] { puff(at: CGPoint(x: x, y: 380), in: fx, scale: 1.4) }
        // Neighbours burst out of the hole in the wall, both ways.
        for i in 0..<6 {
            let r = Critters.resident(scale: 0.7), ltr = i % 2 == 0, y = CGFloat.random(in: floor)
            r.position = CGPoint(x: 960, y: 220)
            r.zPosition = 20
            r.flag = true
            fx.addChild(r)
            move(r, to: CGPoint(x: ltr ? 2040 : -120, y: y), speed: .random(in: 260...420), size: residentSize) { [weak r] in r?.removeFromParent() }
        }
    }
}

// MARK: - Burger bar, outside

/// The submarine that got stuck and became the town's favourite burger bar: flashing neon sign, a queue
/// hopping forward, parked clam cars, a periscope keeping an eye on the guests, the captain at the hatch.
final class SubmarineScene: DeepSeaScene {
    override var floor: ClosedRange<CGFloat> { 40...230 }
    override var strollers: Int { 3 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 880, y: 640), zoom: 1.5), Shot(center: CGPoint(x: 1450, y: 720), zoom: 1.9), Shot(center: CGPoint(x: 700, y: 330), zoom: 1.6)]
    }
    private let subAt = CGPoint(x: 860, y: 262)
    private var queue: [Critter] = [], sign: Critter?, funnel: Critter?, sub: SKNode?, cars: [Critter] = []
    override var locals: [Critter] { queue }
    private func slot(_ i: Int) -> CGPoint { CGPoint(x: 860 - CGFloat(i) * 112, y: 250 - CGFloat(i % 2) * 8) }

    override func buildSet() {
        water("uboot", top: .rgb(0.55, 0.42, 0.85), bottom: .rgb(0.98, 0.58, 0.6), print: .rgb(1, 0.8, 0.62))
        prop("skyline-1", ComicArt.skyline(1), size: ComicArt.seaSkylineSize, at: CGPoint(x: 960, y: 280), scale: 1, grounded: false, z: -60)
        ground(ComicArt.seabed(0), ComicArt.seabedSize, key: "seabed-0")
        kelps([(60, 310, 1.1, -33), (160, 300, 0.8, -32), (1800, 310, 1.15, -33), (1700, 300, 0.7, -32)])
        let node = claim("submarine") { () -> SKNode in
            let root = SKNode()
            let hull = SKSpriteNode(texture: ComicArt.submarine(), size: ComicArt.submarineSize)
            hull.anchorPoint = CGPoint(x: 0.5, y: 0)
            let hatch = CGPoint(x: ComicArt.submarineHatch.x - ComicArt.submarineSize.width / 2, y: ComicArt.submarineHatch.y)
            let captain = Critters.captain(scale: 0.95), scope = Critters.periscope(scale: 0.9)
            captain.position = hatch; captain.zPosition = -0.2
            scope.position = hatch + CGPoint(x: 100, y: -10); scope.zPosition = -0.1
            root.addChild(captain); root.addChild(scope); root.addChild(hull)
            return root
        }
        node.position = subAt
        node.zPosition = -28
        sub = node
        sign = put("neon", at: subAt + CGPoint(x: 400, y: 330), z: -27.5, scale: 0.9) { Critters.neon(scale: 0.9) }
        light(0, at: subAt + CGPoint(x: 400, y: 470), color: .systemPink, radius: 330, strength: 0.35)
        funnel = put("funnel", at: subAt + CGPoint(x: -330, y: 360), z: -28.5) { Critters.steam(scale: 0.8, bubbly: false) }
        cars = [(CGFloat(1560), CGFloat(225), 0), (1780, 180, 1)].map { x, y, k in
            let c = put("car-\(k)", at: CGPoint(x: x, y: y), scale: 0.85) { Critters.bouncy(ComicArt.clamCar(k), ComicArt.clamCarSize, amount: 0.05, shift: Double(k) * 0.5) }
            c.depth = .land
            return c
        }
        prop("menu", ComicArt.menuBoard(), size: ComicArt.menuBoardSize, at: CGPoint(x: 1090, y: 222), scale: 0.8)
        queue = (0..<6).map { i in
            let c = put("queue-\(i)", at: slot(i), scale: 0.62) { Critters.resident(scale: 0.62, look: 911 + i * 4447) }
            return c
        }
        corals([(60, 70, 0.8, 1), (1870, 40, 0.9, 3), (330, 24, 0.5, 5)])
        plankton(at: CGPoint(x: 560, y: 30), scale: 0.8)
        airBubbles()
    }

    /// The first in line goes in, everyone moves up, someone new joins at the back.
    override func happening(bar index: Int) {
        guard index % 2 == 0, let first = queue.first, !queue.contains(where: isWalking) else { return }
        queue.removeFirst()
        first.flag = true
        move(first, to: CGPoint(x: 862, y: 275), speed: 90) { [weak self, weak first] in
            guard let self, let first else { return }
            self.pop("MAHLZEIT!", at: CGPoint(x: 860, y: 540), in: self.fx, scale: 0.5, color: .systemYellow)
            first.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.3), SKAction.run { [weak self, weak first] in
                guard let self, let first else { return }
                first.position = CGPoint(x: -80, y: 244)
                first.alpha = 1
                self.queue.append(first)
                self.move(first, to: self.slot(self.queue.count - 1), speed: 240) { [weak first] in first?.flag = false }
            }]))
        }
        for (i, c) in queue.enumerated() {
            c.flag = true
            move(c, to: slot(i), speed: 130) { [weak c] in c?.flag = false }
        }
    }

    override func onDrop() {
        sign?.t = 10
        for c in cars { c.t = 8 }
        pop("ABTAUCHEN!", at: CGPoint(x: 860, y: 900), in: fx, scale: 1.2, color: .systemYellow)
        for i in 0..<7 { puff(at: CGPoint(x: 360 + CGFloat(i) * 170, y: 280), in: fx, scale: 1.3) }
        // The submarine shakes loose, hops a few times and settles back into the sand.
        let hop = SKAction.sequence([SKAction.group([SKAction.moveBy(x: 0, y: 90, duration: 0.45), SKAction.rotate(toAngle: 0.04, duration: 0.45)]).withTiming(.easeOut),
                                     SKAction.group([SKAction.moveBy(x: 0, y: -90, duration: 0.4), SKAction.rotate(toAngle: -0.02, duration: 0.4)]).withTiming(.easeIn)])
        sub?.run(SKAction.sequence([SKAction.repeat(hop, count: 4), SKAction.rotate(toAngle: 0, duration: 0.2), SKAction.move(to: subAt, duration: 0.1)]), withKey: "hop")
        // The neon sign and the funnel sit on the hull, so they hop along.
        for (n, home) in [(sign, subAt + CGPoint(x: 400, y: 330)), (funnel, subAt + CGPoint(x: -330, y: 360))] {
            guard let n, !isMoving(n) else { continue }
            let up = SKAction.moveBy(x: 0, y: 90, duration: 0.45), down = SKAction.moveBy(x: 0, y: -90, duration: 0.4)
            up.timingMode = .easeOut; down.timingMode = .easeIn
            n.run(SKAction.sequence([SKAction.repeat(SKAction.sequence([up, down]), count: 4), SKAction.wait(forDuration: 0.2), SKAction.move(to: home, duration: 0.1)]), withKey: "hop")
        }
    }
}

// MARK: - Burger bar, inside

/// The galley: Oma Schwamm, a steaming chimney sponge, flips burgers at the grill, the octopus juggles beside
/// her, the pufferfish waiter lugs burgers around and the guests munch. On the drop the toppings fly, the waiter blows up and everyone dances on the furniture.
final class BurgerBarScene: DeepSeaScene {
    override var openWater: Bool { false }
    override var strollers: Int { 2 }
    override var floor: ClosedRange<CGFloat> { 30...200 }
    override var gloom: CGFloat { 0.2 }
    override var burstWords: [String] { ["MAMPF!", "BESTELLUNG!", "BURGERALARM!", "MAHLZEIT!", "PLING!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 700, y: 520), zoom: 1.8), Shot(center: CGPoint(x: 1400, y: 360), zoom: 1.6), Shot(center: CGPoint(x: 960, y: 290), zoom: 1.5)]
    }
    private var granny: Critter?, cook: Critter?, waiter: Critter?, guests: [Critter] = []

    override func buildSet() {
        prop("galley", ComicArt.galley(), size: ComicArt.galleySize, at: CGPoint(x: 960, y: 222), scale: 1, grounded: false, z: -45)
        ground(ComicArt.galleyFloor(), ComicArt.galleyFloorSize, key: "parquet", y: -90)
        cook = put("cook", at: CGPoint(x: 945, y: 345), z: -29, scale: 0.82) { Critters.octoCook(scale: 0.82) }
        granny = put("granny", at: CGPoint(x: 500, y: 352), z: -28.6, scale: 1) { Critters.grannySponge(scale: 1) }
        prop("counter", ComicArt.counter(), size: ComicArt.counterSize, at: CGPoint(x: 700, y: 226), scale: 1, grounded: false, z: -27)
        prop("grill", ComicArt.grill(), size: ComicArt.grillSize, at: CGPoint(x: 500, y: 382), scale: 1, grounded: false, z: -26.5)
        waiter = claim("waiter") { Critters.waiter(scale: 0.75) }
        if let w = waiter, w.userData == nil { w.userData = ["init": true]; w.position = CGPoint(x: 1200, y: 190) }
        waiter?.zPosition = 20
        guests = []
        // Bar stools with guests, and two tables
        for (i, x) in [CGFloat(330), 680, 830, 980].enumerated() {
            prop("stool-\(i)", ComicArt.stool(), size: ComicArt.stoolSize, at: CGPoint(x: x, y: 214), scale: 0.8, grounded: false, z: -26)
            seat(i, CGPoint(x: x, y: 286), 0.6, z: -25)
        }
        for (i, (x, y)) in [(CGFloat(1430), CGFloat(206)), (1740, 150)].enumerated() {
            let s = 0.95 * (1 - 0.2 * depth(ofY: y))
            seat(4 + i * 2, CGPoint(x: x - 130, y: y + 10), 0.7, z: 20).depth = .land
            seat(5 + i * 2, CGPoint(x: x + 130, y: y + 10), 0.7, z: 20).depth = .land
            prop("table-\(i)", ComicArt.burgerTable(i), size: ComicArt.burgerTableSize, at: CGPoint(x: x, y: y), scale: s)
        }
        // Lamps swinging over the bar
        for (i, x) in [CGFloat(300), 960, 1500].enumerated() {
            put("bar-lamp-\(i)", at: CGPoint(x: x, y: 1090), z: -24) { Critters.barLamp(i) }
            light(i, at: CGPoint(x: x, y: 820), color: NSColor(srgbRed: 1, green: 0.42, blue: 0.3, alpha: 1), radius: 300, strength: 0.3)
        }
        plankton(at: CGPoint(x: 1240, y: 34), scale: 0.8)
        airBubbles()
    }

    @discardableResult
    private func seat(_ i: Int, _ p: CGPoint, _ s: CGFloat, z: CGFloat) -> Critter {
        let c = put("diner-\(i)", at: p, z: z, scale: s) {
            let burger = SKSpriteNode(texture: ComicArt.burger(), size: ComicArt.burgerSize)
            burger.setScale(0.62)
            return Critters.resident(scale: s, look: 2203 + i * 6007, holding: burger)
        }
        c.depth = .none
        c.mode = 2
        guests.append(c)
        return c
    }

    override func happening(bar index: Int) {
        if index % 4 == 0 { pop("PLING!", at: CGPoint(x: 1050, y: 470), in: fx, scale: 0.5, color: .systemYellow) }
        if let g = guests.randomElement() { pop(["MAMPF!", "SCHMATZ!", "HAPS!"].randomElement()!, at: g.position + CGPoint(x: 0, y: 190), in: fx, scale: 0.4) }
        guard let w = waiter, w.mode == 0, !isWalking(w) else { return }
        w.flag = true
        move(w, to: CGPoint(x: .random(in: 300...1600), y: .random(in: 90...200)), speed: 190, size: 1.1) { [weak w] in w?.flag = false }
    }

    override func onDrop() {
        cook?.t = 8
        granny?.t = 8
        rain((0..<4).map { (ComicArt.topping($0), ComicArt.toppingSize) } + [(ComicArt.burger(), ComicArt.burgerSize)], count: 46, scale: 0.6...1.2)
        waiter?.mode = 1
        if let w = waiter { pop("ES REICHT!", at: w.position + CGPoint(x: 0, y: 260), in: fx, scale: 0.9, color: .systemRed) }
        for g in guests { g.mode = 1 }
        fx.run(SKAction.sequence([SKAction.wait(forDuration: barSeconds * 4), SKAction.run { [weak self] in
            self?.waiter?.mode = 0
            for g in self?.guests ?? [] { g.mode = 2 }
        }]))
    }
}

// MARK: - Jellyfish meadow

/// Night on the meadow: a dozen glowing jellyfish dance in formation (wave, ring, two rows, heart) over
/// swaying kelp and beat-opening anemones, with the crew dancing below.
final class JellyMeadowScene: DeepSeaScene {
    override var gloom: CGFloat { 0.35 }
    override var strollers: Int { 3 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 720), zoom: 1.4), Shot(center: CGPoint(x: 500, y: 320), zoom: 1.7), Shot(center: CGPoint(x: 1420, y: 320), zoom: 1.7)]
    }
    private var jellies: [Critter] = []
    private var formation = 0
    private var wild: CGFloat = 0

    override func buildSet() {
        water("quallen", top: .rgb(0.1, 0.09, 0.36), bottom: .rgb(0.36, 0.2, 0.62), print: .rgb(0.55, 0.4, 0.95), rays: 0.6)
        prop("skyline-hills", ComicArt.skyline(1), size: ComicArt.seaSkylineSize, at: CGPoint(x: 960, y: 200), scale: 1, grounded: false, z: -60)
        ground(ComicArt.seabed(2), ComicArt.seabedSize, key: "seabed-2")
        kelps([(50, 290, 1.2, -29), (190, 300, 0.9, -31), (420, 310, 0.7, -32), (1330, 310, 0.75, -32), (1560, 300, 0.9, -31), (1730, 300, 0.8, -31), (1880, 290, 1.25, -29)])
        for (i, (x, y, s)) in [(CGFloat(300), CGFloat(276), CGFloat(0.8)), (680, 286, 0.65), (1180, 284, 0.7), (1640, 270, 0.85), (110, 50, 0.9), (1810, 60, 0.95)].enumerated() {
            let a = put("anemone-\(i)", at: CGPoint(x: x, y: y), z: y > 200 ? -27 : 20, scale: s) {
                Critters.bouncy(ComicArt.anemone(i), ComicArt.giantFlowerSize, amount: 0.13, sway: 0.08, shift: Double(i % 2) * 0.5)
            }
            a.depth = y > 200 ? .none : .land
        }
        corals([(960, 20, 0.5, 1)])
        jellies = (0..<14).map { i in
            let s: CGFloat = i % 3 == 0 ? 0.8 : 0.62
            let j = claim("jelly-\(i)") { Critters.jelly(i, scale: s) }
            if j.userData == nil { j.userData = ["init": true]; j.position = spot(i, 0) }
            j.zPosition = -20 + CGFloat(i) * 0.1
            return j
        }
        for (i, x) in [CGFloat(400), 960, 1520].enumerated() { light(i, at: CGPoint(x: x, y: 700), color: [.systemPink, .cyan, .systemPurple][i], radius: 420, strength: 0.3) }
        let sparks = claim("plankton") { Critters.wisps(count: 22, area: CGRect(x: 60, y: 180, width: 1800, height: 800), color: .cyan) }
        sparks.position = .zero
        sparks.zPosition = 476
        plankton(at: CGPoint(x: 680, y: 34), scale: 0.8)
        airBubbles()
    }

    /// Where jellyfish `i` belongs in the current formation.
    private func spot(_ i: Int, _ b: CGFloat) -> CGPoint {
        let n = CGFloat(14), u = CGFloat(i) / n, a = u * 2 * .pi + b * .pi / 16
        switch formation {
        case 0: return CGPoint(x: 150 + 1620 * (CGFloat(i) + 0.5) / n, y: 760 + 130 * sin(u * 2 * .pi * 1.5 + b * .pi / 4))
        case 1: return CGPoint(x: 960 + 560 * cos(a), y: 740 + 215 * sin(a))
        case 2:
            let row = i % 2, x = 210 + 250 * CGFloat(i / 2)
            return CGPoint(x: x + (row == 0 ? 1 : -1) * 70 * sin(b * .pi / 4), y: row == 0 ? 890 : 640)
        default: // a heart
            let t = u * 2 * .pi
            let hx = 16 * pow(sin(t), 3), hy = 13 * cos(t) - 5 * cos(2 * t) - 2 * cos(3 * t) - cos(4 * t)
            let beatSize = 1 + 0.06 * sin(b * .pi)
            return CGPoint(x: 960 + hx * 30 * beatSize, y: 755 + hy * 15 * beatSize)
        }
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        wild = max(0, wild - dt)
        let b = CGFloat(beat) * (wild > 0 ? 2 : 1)
        for (i, j) in jellies.enumerated() where !isMoving(j) {
            let to = spot(i, b) + CGPoint(x: 0, y: 24 * abs(sin(.pi * CGFloat(beat) + CGFloat(i % 2) * .pi / 2)))
            j.position = j.position + (to - j.position) * min(1, dt * 2.2)
            j.zRotation = max(-0.4, min(0.4, (j.position.x - to.x) * 0.002)) + 0.12 * sin(.pi * CGFloat(beat) / 2)
        }
    }

    override func happening(bar index: Int) {
        if index % 4 == 0 { formation = (formation + 1) % 4 }
        // Now and then one gives someone a tickle.
        if index % 4 == 2, let p = free.randomElement() {
            pop("BZZZT!", at: mouth(of: p), in: fx, scale: 0.5, color: .cyan)
            p.jump(to: p.position, height: 120 * abs(p.yScale), duration: 0.5)
        }
    }

    override func onDrop() {
        wild = 10
        formation = 1
        for (i, j) in jellies.enumerated() {
            fireworks(at: j.position, color: Sea.jelly[i % 5])
        }
        showBurst("QUALLENDISCO!")
    }
}

// MARK: - The geode

/// A quiet lagoon with one resident who wants nothing but to chill: Kalle the sea cucumber lives in a big geode.
/// Everybody dances in a ring around it anyway, and now and then the stone swings open and Kalle nods along.
final class GeodeScene: DeepSeaScene {
    override var strollers: Int { 1 }
    override var capacity: Int { 9 }
    override var floor: ClosedRange<CGFloat> { 40...260 }
    override var gloom: CGFloat { 0.15 }
    override var burstWords: [String] { ["AUFSTEHEN!", "KALLE!", "MOIN!", "ALLE FLOSSEN HOCH!", "BLUBB!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 400), zoom: 1.6), Shot(center: CGPoint(x: 600, y: 320), zoom: 1.6), Shot(center: CGPoint(x: 1320, y: 320), zoom: 1.6)]
    }
    private let home = CGPoint(x: 960, y: 170)
    private var geode: Critter?, ring: [Critter] = [], turn: CGFloat = 0, wasOpen = false
    override var locals: [Critter] { ring }

    override func buildSet() {
        water("geode", top: .rgb(0.1, 0.55, 0.62), bottom: .rgb(0.98, 0.72, 0.5), print: .rgb(0.65, 0.95, 0.8))
        prop("skyline-2", ComicArt.skyline(2), size: ComicArt.seaSkylineSize, at: CGPoint(x: 960, y: 220), scale: 1, grounded: false, z: -60)
        ground(ComicArt.seabed(0), ComicArt.seabedSize, key: "seabed-0")
        kelps([(70, 300, 1.1, -33), (230, 310, 0.8, -33), (430, 312, 0.6, -33), (1500, 312, 0.6, -33), (1700, 310, 0.85, -33), (1860, 300, 1.15, -33)])
        geode = put("geode", at: home, scale: 1.05) { Critters.geode(scale: 1.05) }
        ring = (0..<7).map { i in claim("ring-\(i)") { Critters.resident(scale: 0.8, look: 71 + i * 5003) } }
        for r in ring { r.zPosition = 20 }
        placeRing()
        prop("quiet-sign", ComicArt.quietSign(), size: ComicArt.quietSignSize, at: CGPoint(x: 1420, y: 60), scale: 0.9)
        for (i, x) in [CGFloat(330), 1600].enumerated() {
            put("anemone-\(i)", at: CGPoint(x: x, y: 290), z: -27, scale: 0.75) { Critters.bouncy(ComicArt.anemone(i), ComicArt.giantFlowerSize, amount: 0.13, sway: 0.08, shift: Double(i) * 0.5) }
        }
        corals([(70, 50, 0.9, 3), (1850, 50, 0.9, 4), (1180, 16, 0.5, 2)])
        plankton(at: CGPoint(x: 400, y: 34), scale: 0.8)
        airBubbles()
    }

    /// The residents circle the stone, passing in front of it and behind it.
    private func placeRing() {
        for (i, r) in ring.enumerated() {
            let a = turn + CGFloat(i) / CGFloat(ring.count) * 2 * .pi
            r.position = home + CGPoint(x: 520 * cos(a), y: 100 * sin(a) + 5)
            r.setScale(0.88 * (1 - 0.22 * depth(ofY: r.position.y)))
        }
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        turn += dt * (0.16 + 0.3 * CGFloat(music.energy))
        placeRing()
        let open = geode?.mode == 1
        if open != wasOpen {
            wasOpen = open
            pop(open ? "MOIN!" : "KLONK!", at: home + CGPoint(x: open ? 190 : 0, y: open ? 480 : 360), in: fx, scale: 0.7, color: open ? .systemYellow : .white)
            if !open { for x: CGFloat in [-260, 260] { puff(at: home + CGPoint(x: x, y: 20), in: fx, scale: 0.9) } }
        }
    }

    override func onDrop() { geode?.t = 10 }
}

// MARK: - Shell theatre

/// The big show on the shell stage: the fish orchestra on its risers, the lobster conductor, sweeping lights
/// and a hopping audience in front. On the drop: pyro, bubble cannons and fireworks.
final class ShellTheatreScene: DeepSeaScene {
    override var openWater: Bool { false }
    override var strollers: Int { 0 }
    override var floor: ClosedRange<CGFloat> { 120...250 }
    override var frontScale: CGFloat { 0.64 }
    override var walkRange: ClosedRange<CGFloat> { 230...1690 }
    override var gloom: CGFloat { 0.35 }
    override var burstWords: [String] { ["ZUGABE!", "BRAVO!", "TUSCH!", "ALLE FLOSSEN HOCH!", "TATAAA!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 450), zoom: 1.5), Shot(center: CGPoint(x: 560, y: 450), zoom: 1.8), Shot(center: CGPoint(x: 1360, y: 450), zoom: 1.8)]
    }
    private var beams: [Critter] = [], boxes: [Critter] = []
    override var locals: [Critter] { boxes }

    override func buildSet() {
        water("theater", top: .rgb(0.08, 0.07, 0.3), bottom: .rgb(0.2, 0.16, 0.5), print: .rgb(0.4, 0.35, 0.85), rays: 0.3)
        let theatre = prop("theatre", ComicArt.theatre(), size: ComicArt.theatreSize, at: CGPoint(x: 960, y: 270), scale: 1, grounded: false, z: -45)
        // The marquee over the stage bills tonight's DJ.
        djSign(on: theatre, at: CGPoint(x: 0, y: 560), width: 600, height: 140, style: .marquee, subtitle: "HEUTE ABEND", z: 0.5)
        ground(ComicArt.boards(), ComicArt.boardsSize, key: "boards")
        // Orchestra in two rows (the middle of the front row stays free for the conductor).
        for i in 0..<8 {
            let back = i >= 4, x: CGFloat = back ? [470, 750, 1170, 1450][i - 4] : [330, 610, 1310, 1590][i]
            let s: CGFloat = back ? 0.72 : 0.86
            let m = put("musician-\(i)", at: CGPoint(x: x, y: back ? 486 : 336), z: back ? -36 : -32, scale: s) { Critters.musician(i, scale: s) }
            m.depth = .none
        }
        // The back row stands on blocks of brain coral
        for i in 0..<4 {
            prop("riser-\(i)", ComicArt.coral(2 + i % 2 * 3), size: ComicArt.coralSize, at: CGPoint(x: [470, 750, 1170, 1450][i], y: 332), scale: 1.15, grounded: false, z: -34)
        }
        put("maestro", at: CGPoint(x: 960, y: 262), scale: 0.78) { Critters.maestro(scale: 0.78) }
        // Guests in the boxes
        boxes = [(CGFloat(120), CGFloat(520)), (120, 740), (1800, 520), (1800, 740)].enumerated().map { i, p in
            let c = put("box-\(i)", at: CGPoint(x: p.0, y: p.1), z: -44, scale: 0.5) { Critters.resident(scale: 0.5, look: 505 + i * 8111) }
            c.depth = .none
            return c
        }
        let colors: [NSColor] = [.systemPink, .cyan, .systemYellow, .systemPurple, .systemGreen]
        beams = (0..<5).map { i in
            put("beam-\(i)", at: CGPoint(x: 280 + CGFloat(i) * 340, y: 1100), z: 470) { Critters.beam(colors[i], phase: CGFloat(i) * 1.1) }
        }
        for i in 0..<2 { put("crowd-\(i)", at: CGPoint(x: 960 + CGFloat(i) * 46, y: i == 0 ? -20 : -62), z: 250 + CGFloat(i)) { Critters.crowd(i) } }
        airBubbles(z: 240)
    }

    private func cannon(_ x: CGFloat) {
        for _ in 0..<16 {
            let s = SKSpriteNode(texture: ComicArt.airBubble(), size: ComicArt.airSize)
            s.position = CGPoint(x: x, y: 130)
            s.setScale(.random(in: 0.4...1.6))
            s.zPosition = 245
            fx.addChild(s)
            s.run(SKAction.sequence([SKAction.move(by: CGVector(dx: .random(in: -260...260), dy: .random(in: 500...1000)), duration: .random(in: 0.9...1.8)).withTiming(.easeOut),
                                     SKAction.fadeOut(withDuration: 0.3), SKAction.removeFromParent()]))
        }
    }

    override func happening(bar index: Int) {
        if index % 4 == 3 { cannon(300); cannon(1620) }
        if index % 4 == 1 { pop(["BRAVO!", "ZUGABE!", "JUHU!"].randomElement()!, at: CGPoint(x: .random(in: 300...1600), y: 190), in: fx, scale: 0.6, color: .systemYellow) }
    }

    override func onDrop() {
        for b in beams { b.t = 10 }
        for i in 0..<5 {
            let x = 260 + CGFloat(i) * 350
            cannon(x)
            for k in 0..<3 { firePuff(at: CGPoint(x: x, y: 290 + CGFloat(k) * 90), in: fx, direction: 0, z: 9) }
            fireworks(at: CGPoint(x: x, y: .random(in: 750...980)), color: [.systemPink, .cyan, .systemYellow, .white, .systemGreen][i])
        }
    }
}
