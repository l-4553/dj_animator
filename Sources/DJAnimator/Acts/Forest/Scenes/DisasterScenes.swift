import DJAnimatorCore
import SpriteKit

// MARK: - Forest fire

/// The forest is burning: flaming trees and smoke, a village family waving for help from the last green tree,
/// firefighter folk hosing the flames down to the beat and, on the drop, the water bomber sweeping over.
final class ForestFireScene: ForestScene {
    override var gloom: CGFloat { 0.2 }
    override var butterflies: Bool { false }
    override var burstWords: [String] { ["WASSER MARSCH!", "ES BRENNT!", "TATÜTATA!", "HEISS HEISS HEISS!", "FEUER FREI!", "SICK NATURE!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 500, y: 640), zoom: 1.6), Shot(center: CGPoint(x: 1650, y: 700), zoom: 1.9),
         Shot(center: CGPoint(x: 600, y: 300), zoom: 1.6), Shot(center: CGPoint(x: 1100, y: 600), zoom: 1.4)]
    }
    private var crew: [Critter] = [], deck: CGFloat = 0, sprayT: CGFloat = 0
    private let targets: [CGPoint] = [CGPoint(x: 760, y: 560), CGPoint(x: 1000, y: 380), CGPoint(x: 1250, y: 640)]

    override func buildSet() {
        sky("waldbrand", top: .rgb(0.3, 0.06, 0.04), bottom: .rgb(1, 0.5, 0.15), dot: .rgb(1, 0.35, 0.1))
        backdrop(3)
        ground(1)
        let trees: [(CGFloat, Int, CGFloat, CGFloat)] = [(200, 0, 0.8, -42), (760, 1, 0.7, -44), (1250, 0, 0.75, -43)]
        for (i, t) in trees.enumerated() {
            prop("burnt-\(i)", ComicArt.burntTree(t.1), size: ComicArt.burntTreeSize, at: CGPoint(x: t.0, y: 290), scale: t.2, grounded: false, z: t.3, flipped: i == 2)
        }
        let flames: [(CGFloat, CGFloat, CGFloat)] = [(200, 760, 1.5), (110, 650, 1.1), (300, 700, 1.2), (760, 640, 1.4), (690, 560, 1.0),
                                                     (1250, 720, 1.5), (1340, 620, 1.1), (450, 300, 1.3), (990, 300, 1.6), (1460, 300, 1.2)]
        for (i, f) in flames.enumerated() {
            put("flame-\(i)", at: CGPoint(x: f.0, y: f.1), z: -40 + CGFloat(i) * 0.01, scale: f.2) { Critters.bigFlame(scale: f.2) }
        }
        for (i, x) in [CGFloat(200), 760, 1250].enumerated() {
            put("smoke-\(i)", at: CGPoint(x: x, y: 820), z: -45, scale: 1.8) { Critters.steam(scale: 1.8, bubbly: false) }
        }
        light(0, at: CGPoint(x: 300, y: 700), color: .orange, radius: 460, strength: 0.5)
        light(1, at: CGPoint(x: 1000, y: 420), color: .orange, radius: 520, strength: 0.5)
        light(2, at: CGPoint(x: 1300, y: 680), color: .systemRed, radius: 420, strength: 0.4)
        // The last green tree, with a family on the deck waving for help
        prop("tree-safe", ComicArt.bigTree(0), size: ComicArt.bigTreeSize, at: CGPoint(x: 1700, y: 290), scale: 0.85, grounded: false, z: -39, flipped: true)
        deck = treehouse("house-safe", kind: 2, at: CGPoint(x: 1700, y: 600), scale: 0.75, z: -38, flipped: true)
        deckFolk("folk-safe", at: [1600, 1710, 1810], y: deck, scale: 0.44, z: -37)
        // The fire brigade, hoses to the right
        crew = [(CGFloat(180), CGFloat(140)), (330, 70), (470, 200), (120, 230)].enumerated().map { i, p in
            let c = put("firefighter-\(i)", at: CGPoint(x: p.0, y: p.1), z: 20, scale: nil) { Critters.treeFolk(scale: 1, hat: 4) }
            c.mode = 7
            fit(c, size: 0.95)
            if !locals.contains(where: { $0 === c }) { locals.append(c) }
            return c
        }
    }

    /// One drop of the hose's jet, from the nozzle in an arc into the fire.
    private func spray(from c: Critter) {
        guard c.parent != nil, c.mode == 7 else { return }
        let start = c.convert(CGPoint(x: 125, y: 176), to: fx)
        let target = targets.randomElement()! + CGPoint(x: .random(in: -60...60), y: .random(in: -40...40))
        let d = SKSpriteNode(texture: ComicArt.waterDrop(), size: ComicArt.dropSize)
        d.position = start
        d.zPosition = 30
        d.setScale(.random(in: 0.6...0.9) * abs(c.yScale) * 1.2)
        d.zRotation = -1.2
        fx.addChild(d)
        let t = 0.9, peak = max(start.y, target.y) + 160
        let up = SKAction.moveTo(y: peak, duration: t * 0.5); up.timingMode = .easeOut
        let down = SKAction.moveTo(y: target.y, duration: t * 0.5); down.timingMode = .easeIn
        d.run(SKAction.sequence([SKAction.group([SKAction.moveTo(x: target.x, duration: t), SKAction.sequence([up, down])]),
                                 SKAction.group([SKAction.scale(by: 2, duration: 0.2), SKAction.fadeOut(withDuration: 0.2)]), SKAction.removeFromParent()]))
    }

    /// The water bomber sweeps over and empties its tank onto the fire.
    private func bomber() {
        let plane = SKSpriteNode(texture: ComicArt.waterBomber(), size: ComicArt.planeSize)
        plane.position = CGPoint(x: -300, y: 900)
        plane.zPosition = 40
        fx.addChild(plane)
        let dump = SKAction.repeat(SKAction.sequence([SKAction.run { [weak self, weak plane] in
            guard let self, let plane, plane.position.x > 400, plane.position.x < 1500 else { return }
            for _ in 0..<3 {
                let d = SKSpriteNode(texture: ComicArt.waterDrop(), size: ComicArt.dropSize)
                d.position = plane.position + CGPoint(x: .random(in: -40...40), y: -50)
                d.zPosition = 39
                d.setScale(.random(in: 1.2...2))
                self.fx.addChild(d)
                d.run(SKAction.sequence([SKAction.moveBy(x: 80, y: -.random(in: 500...800), duration: 0.9), SKAction.fadeOut(withDuration: 0.2), SKAction.removeFromParent()]))
            }
        }, SKAction.wait(forDuration: 0.03)]), count: 120)
        plane.run(SKAction.group([dump, SKAction.sequence([SKAction.moveTo(x: 2300, duration: 3.6), SKAction.removeFromParent()])]))
        pop("WASSER MARSCH!", at: CGPoint(x: 960, y: 760), in: fx, scale: 1.2, color: .cyan)
    }

    override func happening(bar index: Int) {
        if index % 2 == 0 { pop(["HILFE!", "HIER OBEN!", "UNSER HAUS!"].randomElement()!, at: CGPoint(x: 1700, y: deck + 190), in: fx, scale: 0.5, color: .white) }
        if index % 8 == 6 { bomber() }
    }

    override func onDrop() { bomber() }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        sprayT -= dt
        guard sprayT <= 0 else { return }
        sprayT = 0.16
        crew.forEach(spray)
    }
}

// MARK: - Flood

/// Land unter: the valley is flooded up to the tree houses. Folk drift past in swim rings, a rubber duck and
/// a whole house float by, the rain never stops. The crew parties on the last dry hill; the water surges on the drop.
final class FloodScene: ForestScene {
    override var gloom: CGFloat { 0.14 }
    override var butterflies: Bool { false }
    override var burstWords: [String] { ["LAND UNTER!", "PLATSCH!", "ALLE INS BOOT!", "BLUBB!", "SICK NATURE!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 400, y: 640), zoom: 1.8), Shot(center: CGPoint(x: 1560, y: 660), zoom: 1.8),
         Shot(center: CGPoint(x: 960, y: 440), zoom: 1.6), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }

    private final class Floater {
        let node: SKNode
        let speed: CGFloat
        let sink: CGFloat
        let phase = CGFloat.random(in: 0...6)
        init(node: SKNode, speed: CGFloat, sink: CGFloat) { self.node = node; self.speed = speed; self.sink = sink }
    }
    private var floaters: [Floater] = [], surge: CGFloat = 0, level: CGFloat = 470

    private func water() {
        sea("flood", y: 0, height: level, z: -33, deep: .rgb(0.3, 0.42, 0.36), light: .rgb(0.55, 0.72, 0.62))
    }

    override func buildSet() {
        for _ in 0..<3 { drift(); floaters.last?.node.position.x = .random(in: 300...1600) }
        sky("flut", top: .rgb(0.33, 0.4, 0.48), bottom: .rgb(0.72, 0.78, 0.82), dot: .rgb(0.5, 0.55, 0.62))
        clouds(6, minY: 820, maxY: 1020, tint: NSColor(white: 0.6, alpha: 1))
        backdrop(4, y: 220)
        water()
        ground(0)
        prop("tree-l", ComicArt.bigTree(0), size: ComicArt.bigTreeSize, at: CGPoint(x: 330, y: 240), scale: 0.88, grounded: false, z: -40)
        prop("tree-r", ComicArt.bigTree(1), size: ComicArt.bigTreeSize, at: CGPoint(x: 1600, y: 240), scale: 0.9, grounded: false, z: -40, flipped: true)
        let l = treehouse("house-l", kind: 0, at: CGPoint(x: 330, y: 600), scale: 0.8, z: -38)
        let r = treehouse("house-r", kind: 1, at: CGPoint(x: 1600, y: 620), scale: 0.8, z: -38, flipped: true)
        deckFolk("folk-l", at: [220, 340, 460], y: l, scale: 0.46, z: -37)
        deckFolk("folk-r", at: [1490, 1610, 1720], y: r, scale: 0.46, z: -37)
    }

    /// Something drifts past: folk in a swim ring, the rubber duck, or a whole house with people on its deck.
    private func drift() {
        let ltr = Bool.random(), node: SKNode, sink: CGFloat
        switch Int.random(in: 0..<6) {
        case 0:
            let d = SKSpriteNode(texture: ComicArt.rubberDuck(), size: ComicArt.duckSize)
            d.anchorPoint = CGPoint(x: 0.5, y: 0)
            d.xScale = ltr ? 1 : -1
            node = d; sink = 20
        case 1:
            let house = SKNode()
            let h = SKSpriteNode(texture: ComicArt.treehouse(.random(in: 0..<4)), size: ComicArt.treehouseSize)
            h.anchorPoint = CGPoint(x: 0.5, y: 0)
            house.addChild(h)
            for x: CGFloat in [-110, 0, 110] {
                let f = Critters.treeFolk(scale: 0.55)
                f.mode = 1
                f.depth = .none
                f.position = CGPoint(x: x, y: ComicArt.treehouseDeck - 4)
                f.zPosition = 1
                house.addChild(f)
            }
            house.setScale(0.55)
            node = house; sink = 34
        default:
            let f = Critters.treeFolk(scale: 0.5, hat: Bool.random() ? 5 : nil)
            f.depth = .none
            let ring = SKSpriteNode(texture: ComicArt.swimRing(.random(in: 0..<3)), size: ComicArt.ringSize)
            ring.position = CGPoint(x: 0, y: 84)
            ring.zPosition = 2
            f.addChild(ring)
            node = f; sink = 84 * 0.5
        }
        node.position = CGPoint(x: ltr ? -200 : size.width + 200, y: level)
        node.zPosition = -33.5
        fx.addChild(node)
        floaters.append(Floater(node: node, speed: (ltr ? 1 : -1) * .random(in: 60...120), sink: sink))
    }

    override func happening(bar index: Int) {
        drift()
        if Bool.random() { fx.run(SKAction.sequence([SKAction.wait(forDuration: barSeconds / 2), SKAction.run { [weak self] in self?.drift() }])) }
        rain([(ComicArt.waterDrop(), ComicArt.dropSize)], count: 26, scale: 0.6...1.1, spin: false)
        if index % 4 == 2 { pop(["PLATSCH!", "BLUBB!", "HUIII!"].randomElement()!, at: CGPoint(x: .random(in: 500...1400), y: level + 120), in: fx, scale: 0.5, color: .cyan) }
    }

    override func onDrop() {
        surge = 150
        for _ in 0..<3 { drift() }
        pop("LAND UNTER!", at: CGPoint(x: 960, y: 760), in: fx, scale: 1.3, color: .cyan)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        surge = max(0, surge - dt * 40)
        level = 470 + 50 * CGFloat(sin(beat / 64 * 2 * .pi)) + surge
        water()
        floaters.removeAll { $0.node.parent == nil }
        for f in floaters {
            f.node.position.x += f.speed * dt
            f.node.position.y = level - f.sink + 8 * sin(CGFloat(beat) * .pi + f.phase)
            f.node.zRotation = 0.06 * sin(CGFloat(beat) * .pi / 2 + f.phase)
            if f.node.position.x < -260 || f.node.position.x > size.width + 260 { f.node.removeFromParent() }
        }
    }
}

// MARK: - Storm

/// A tornado roams the valley and whirls up everything: planks, buckets, garden chairs, a sign, a very
/// surprised cow and a few villagers (who seem to enjoy it). Trees bend, rain lashes, lightning strikes on the beat.
final class StormScene: ForestScene {
    override var gloom: CGFloat { 0.22 }
    override var butterflies: Bool { false }
    override var burstWords: [String] { ["WIRBELSTURM!", "MUUUH!", "KAWUMM!", "FESTHALTEN!", "SICK NATURE!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 960, y: 620), zoom: 1.4), Shot(center: CGPoint(x: 330, y: 660), zoom: 1.8), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }

    private struct Orbit { let node: SKNode; var angle: CGFloat; let height: CGFloat; let spin: CGFloat }
    private var orbits: [Orbit] = [], bentTrees: [SKSpriteNode] = [], funnel: SKSpriteNode?, closer: CGFloat = 0
    /// What sits on the left tree (element key and resting spot), turned with it as it bends.
    private var aboard: [(String, CGPoint)] = []

    override func buildSet() {
        sky("sturm", top: .rgb(0.1, 0.15, 0.14), bottom: .rgb(0.42, 0.52, 0.48), dot: .rgb(0.3, 0.38, 0.36))
        clouds(6, minY: 860, maxY: 1040, tint: NSColor(white: 0.35, alpha: 1))
        backdrop(4)
        ground(1)
        funnel = claim("tornado") { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.tornado(0), size: ComicArt.tornadoSize)
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            return s
        }
        funnel?.position = CGPoint(x: 960, y: 270)
        funnel?.zPosition = -45
        bentTrees = [
            prop("tree-l", ComicArt.bigTree(0), size: ComicArt.bigTreeSize, at: CGPoint(x: 260, y: 280), scale: 0.86, grounded: false, z: -40),
            prop("tree-r", ComicArt.bigTree(1), size: ComicArt.bigTreeSize, at: CGPoint(x: 1690, y: 280), scale: 0.84, grounded: false, z: -40, flipped: true),
        ]
        let deck = treehouse("house-l", kind: 3, at: CGPoint(x: 260, y: 590), scale: 0.78, z: -38)
        deckFolk("folk-l", at: [150, 270, 380], y: deck, scale: 0.45, z: -37)
        // The house and its people ride the bending tree.
        aboard = [("house-l", CGPoint(x: 260, y: 590))] + [150, 270, 380].enumerated().map { ("folk-l-\($0.offset)", CGPoint(x: $0.element, y: deck)) }
        aboard = aboard.filter { stage?.element($0.0) != nil }
        // Everything the wind took
        var things: [SKNode] = []
        let cow = SKSpriteNode(texture: ComicArt.cow(), size: ComicArt.cowSize)
        things.append(cow)
        for k in 0..<4 { things.append(SKSpriteNode(texture: ComicArt.debris(k), size: ComicArt.debrisSize)) }
        for i in 0..<3 {
            let f = claim("flyer-\(i)") { () -> Critter in
                let f = Critters.treeFolk(scale: 0.42, hat: 5)
                f.mode = 8
                f.depth = .none
                return f
            }
            things.append(f)
        }
        orbits = things.enumerated().map { i, n in
            if n.parent == nil { fx.addChild(n) }
            return Orbit(node: n, angle: CGFloat(i) * 0.8, height: 0.15 + 0.1 * CGFloat(i), spin: .random(in: -3...3))
        }
    }

    private func strike() {
        stage?.lightning()
        let b = SKSpriteNode(texture: ComicArt.bolt(), size: ComicArt.boltSize)
        b.anchorPoint = CGPoint(x: 0.5, y: 1)
        b.position = CGPoint(x: .random(in: 300...1600), y: 1080)
        b.zPosition = -41
        b.setScale(.random(in: 1...1.4))
        fx.addChild(b)
        b.run(SKAction.sequence([SKAction.wait(forDuration: 0.12), SKAction.fadeOut(withDuration: 0.05), SKAction.fadeIn(withDuration: 0.05),
                                 SKAction.wait(forDuration: 0.1), SKAction.fadeOut(withDuration: 0.25), SKAction.removeFromParent()]))
        pop("KAWUMM!", at: b.position + CGPoint(x: 0, y: -300), in: fx, scale: 0.6, color: .yellow)
    }

    override func happening(bar index: Int) {
        rain([(ComicArt.waterDrop(), ComicArt.dropSize)], count: 30, scale: 0.6...1, spin: false)
        if index % 4 == 1 { strike() }
        if index % 4 == 3 { pop("MUUUH!", at: orbits.first.map { $0.node.position + CGPoint(x: 0, y: 90) } ?? .zero, in: fx, scale: 0.5, color: .white) }
    }

    override func onDrop() {
        closer = 1
        strike()
        pop("WIRBELSTURM!", at: CGPoint(x: 960, y: 800), in: fx, scale: 1.3, color: .systemGreen)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        let e = CGFloat(music.energy), b = CGFloat(beat)
        closer = max(0, closer - dt * 0.1)
        guard let funnel else { return }
        let s = 0.72 + 0.2 * closer
        funnel.position.x = 960 + 420 * sin(b / 32 * 2 * .pi)
        funnel.texture = ComicArt.tornado(Int(beat * 4) % 2)
        funnel.xScale = s * (1 + 0.05 * sin(b * .pi))
        funnel.yScale = s
        funnel.zRotation = 0.05 * sin(b * .pi / 2)
        for t in bentTrees { t.zRotation = (t.xScale < 0 ? 1 : -1) * 0.03 + 0.05 * sin(b * .pi / 2) * (0.5 + e) }
        if let tree = bentTrees.first, !isMoving(tree) {
            let a = tree.zRotation, pivot = tree.position
            for (key, rest) in aboard {
                guard let n = stage?.element(key), !isMoving(n) else { continue }
                let d = CGPoint(x: rest.x - pivot.x, y: rest.y - pivot.y)
                n.position = CGPoint(x: pivot.x + d.x * cos(a) - d.y * sin(a), y: pivot.y + d.x * sin(a) + d.y * cos(a))
                n.zRotation = a
            }
        }
        let top = ComicArt.tornadoSize.height * s
        for i in orbits.indices {
            orbits[i].angle += dt * (2.2 + 2 * e)
            let o = orbits[i], h = o.height * top
            let r = (60 + h * 0.36) * (1 + 0.1 * closer)
            o.node.position = CGPoint(x: funnel.position.x + r * cos(o.angle), y: funnel.position.y + h + 30 * sin(o.angle * 2))
            o.node.zPosition = sin(o.angle) > 0 ? -46 : -44
            o.node.zRotation += o.spin * dt
        }
    }
}
