import DJAnimatorCore
import SpriteKit

/// What every Tiefsee set shares: patterned water with light shafts, rising bubbles, residents strolling by,
/// fish schools and bigger guests, and the crew's group dances: conga lines, a wave through the whole crew,
/// everybody doing the same move.
class DeepSeaScene: FairyScene {
    override var gloom: CGFloat { 0.08 }
    override var groundZ: CGFloat { -30 }
    override var floor: ClosedRange<CGFloat> { 40...260 }
    override var flyerZ: CGFloat { -42 }
    override var anticKinds: [Antics.Kind] { [.chase, .carry, .toast, .pairDance, .scare] }
    override var burstWords: [String] { ["BLUBB!", "PLATSCH!", "BLUBBERPARTY!", "ALLE FLOSSEN HOCH!", "PLOPP!", "LAND UNTER!"] }
    /// How many residents stroll through at the same time.
    var strollers: Int { 4 }
    /// Guests (schools, whales, angler, squid) swim past in this set.
    var openWater: Bool { true }

    private var residents: [Critter] = []
    private var cheerUntil = 0.0

    func water(_ id: String, top: SIMD4<Float>, bottom: SIMD4<Float>, print: SIMD4<Float>, rays: Float = 1) {
        let node = claim("water-\(id)") { () -> SKSpriteNode in
            let s = SKSpriteNode(color: .white, size: size)
            s.anchorPoint = .zero
            s.shader = Shaders.deepSea(top: top, bottom: bottom, print: print, rays: rays, aspect: Float(size.width / size.height))
            return s
        }
        node.position = .zero
        node.zPosition = -100
        node.alpha = 1
    }

    func airBubbles(z: CGFloat = 60) {
        let b = claim("sea-bubbles") { Critters.bubbles(30) }
        b.position = .zero
        b.zPosition = z
    }

    func ground(_ texture: SKTexture, _ size: CGSize, key: String, y: CGFloat = 0) {
        prop(key, texture, size: size, at: CGPoint(x: 960, y: y), scale: 1, grounded: false, z: groundZ)
    }

    /// A critter standing somewhere (sorted in depth if it has one).
    @discardableResult
    func put(_ key: String, at p: CGPoint, z: CGFloat = 20, scale: CGFloat? = nil, _ make: () -> Critter) -> Critter {
        let c = claim(key, make)
        c.position = p
        c.zPosition = z
        if let scale { c.setScale(scale) }
        return c
    }

    func kelps(_ spots: [(CGFloat, CGFloat, CGFloat, CGFloat)]) {
        for (i, k) in spots.enumerated() { put("kelp-\(i)", at: CGPoint(x: k.0, y: k.1), z: k.3, scale: k.2) { Critters.kelp(i, scale: k.2) } }
    }

    func corals(_ spots: [(CGFloat, CGFloat, CGFloat, Int)]) {
        for (i, k) in spots.enumerated() {
            let c = put("coral-\(i)", at: CGPoint(x: k.0, y: k.1), scale: k.2) { Critters.bouncy(ComicArt.coral(k.3), ComicArt.coralSize, amount: 0.08, shift: Double(i) * 0.25) }
            c.depth = .land
        }
    }

    /// The plankton gang and its boombox.
    func plankton(at p: CGPoint, scale: CGFloat) {
        gang = put("plankton-gang", at: p, scale: scale) { Critters.planktonGang(scale: scale) }
    }
    private var gang: Critter?

    // MARK: Residents

    /// Someone walks through (sometimes stopping in the middle to dance for a few bars).
    private func stroll() {
        residents.removeAll { $0.parent == nil }
        guard residents.count < strollers else { return }
        let ltr = Bool.random(), y = CGFloat.random(in: floor.lowerBound + 60...floor.upperBound + 20)
        let r = Critters.resident(scale: 1)
        r.position = CGPoint(x: ltr ? -90 : size.width + 90, y: y)
        r.zPosition = 20
        r.flag = true
        fit(r, size: residentSize)
        fx.addChild(r)
        residents.append(r)
        let exit = CGPoint(x: ltr ? size.width + 110 : -110, y: y), speed = CGFloat.random(in: 90...170)
        let leave: () -> Void = { [weak self, weak r] in
            guard let self, let r else { return }
            r.flag = true
            self.move(r, to: exit, speed: speed, size: self.residentSize) { [weak r] in r?.removeFromParent() }
        }
        guard Double.random(in: 0...1) < 0.65 else { leave(); return }
        move(r, to: CGPoint(x: .random(in: 250...1670), y: y), speed: speed, size: residentSize) { [weak r, weak self] in
            guard let r, let self else { return }
            r.flag = false
            r.run(SKAction.sequence([SKAction.wait(forDuration: self.barSeconds * Double.random(in: 2...5)), SKAction.run(leave)]))
        }
    }

    var residentSize: CGFloat { 0.95 }

    /// Every resident on stage cheers for a couple of bars.
    private func cheer(bars: Double) {
        cheerUntil = beat + bars * 4
        for c in everyone() where c.mode == 0 { c.mode = 1 }
    }

    private func everyone() -> [Critter] { residents.filter { $0.parent != nil } + locals }
    /// Residents with a fixed place in the set (they cheer along on the drop).
    var locals: [Critter] { [] }

    // MARK: Guests

    private func guest() {
        let ltr = Bool.random(), y = CGFloat.random(in: 620...900)
        let c: Critter
        switch Int.random(in: 0..<6) {
        case 0, 1, 2: c = Critters.school(leftToRight: ltr, y: y, scale: .random(in: 0.7...1.1), duration: .random(in: 7...11))
        case 3: c = Critters.angler(leftToRight: ltr, y: y, scale: .random(in: 0.5...0.8), duration: .random(in: 9...13))
        case 4: c = Critters.squid(leftToRight: ltr, y: y, scale: .random(in: 0.6...0.9), duration: .random(in: 7...10))
        default: c = Critters.snailTaxi(scale: 0.8); taxi(c); return
        }
        c.zPosition = flyerZ
        fx.addChild(c)
    }

    private func taxi(_ c: Critter) {
        guard element(c.kind) == nil else { return }
        let ltr = Bool.random(), y = CGFloat.random(in: floor.lowerBound + 30...floor.upperBound - 20)
        c.name = "taxi"
        c.position = CGPoint(x: ltr ? -220 : size.width + 220, y: y)
        c.zPosition = 20
        fit(c, size: 1.25)
        fx.addChild(c)
        move(c, to: CGPoint(x: ltr ? size.width + 240 : -240, y: y), speed: 170, size: 1.25) { [weak c] in c?.removeFromParent() }
    }

    private func element(_ kind: String) -> Critter? { fx.children.compactMap { $0 as? Critter }.first { $0.kind == kind } }

    // MARK: Group dances

    private final class Conga {
        var line: [PirateNode] = []
        var moving = false
        var dir: CGFloat = 1
        var since: CGFloat = 0
    }
    private var conga: Conga?

    /// Five to eight of the crew line up one behind the other and dance across the stage.
    private func startConga() {
        guard conga == nil else { return }
        let pool = free.filter { $0.walkTarget == nil }.shuffled().prefix(8)
        guard pool.count >= 4 else { return }
        let g = Conga()
        g.dir = Bool.random() ? 1 : -1
        g.line = pool.sorted { $0.position.x * g.dir > $1.position.x * g.dir }
        let y = CGFloat.random(in: floor.lowerBound...(floor.lowerBound + floor.upperBound) / 2)
        let gap = 190 * scale(atY: y), start = g.dir > 0 ? walkRange.lowerBound + gap * CGFloat(g.line.count) : walkRange.upperBound - gap * CGFloat(g.line.count)
        for (i, p) in g.line.enumerated() {
            p.antic = g
            p.walkSpeed = 420
            p.walkTarget = CGPoint(x: start - g.dir * gap * CGFloat(i), y: y)
        }
        conga = g
    }

    private func runConga(dt: CGFloat) {
        guard let g = conga else { return }
        g.since += dt
        g.line.removeAll { $0.antic !== g || $0.parent !== content }
        if !g.moving, g.line.allSatisfy({ $0.walkTarget == nil }) || g.since > 6 {
            g.moving = true
            g.since = 0
            let way = g.dir > 0 ? walkRange.upperBound - (g.line.first?.position.x ?? 0) : (g.line.first?.position.x ?? 0) - walkRange.lowerBound
            for p in g.line {
                p.inConga = true
                p.walkSpeed = 85 + 60 * CGFloat(music.energy)
                p.walkTarget = CGPoint(x: p.position.x + g.dir * max(60, way), y: p.position.y)
            }
        } else if g.line.count < 2 || (g.moving && g.line.contains { $0.walkTarget == nil }) || g.since > 24 {
            for p in g.line { p.inConga = false; p.antic = nil; p.walkTarget = nil; p.pose = .dance }
            conga = nil
        }
    }

    /// The whole crew does the same thing for a while.
    private func together(_ move: PirateNode.Move) { for p in free { p.want(move) } }

    override func moves(for vibe: Vibe) -> [PirateNode.Move] {
        switch vibe {
        case .chill: [.sway, .swim, .moonwalk, .noodleArms, .drink]
        case .build: [.hop, .robot, .raiseRoof, .hiphop, .conga]
        case .drop: [.raiseRoof, .worm, .salto, .hiphop, .twist, .handstand, .armsUp, .robot]
        case .breakdown: [.swim, .wave, .noodleArms, .sway]
        }
    }

    // MARK: Running

    /// This set's own happenings, every bar.
    func happening(bar index: Int) {}
    /// This set's big moment on a drop.
    func onDrop() {}

    override func spawnLife(bar index: Int) {
        if Double.random(in: 0...1) < 0.7 { stroll() }
        if openWater, Double.random(in: 0...1) < 0.4 { guest() }
        if index % 8 == 0 { startConga() }
        if index % 8 == 4 { together([.wave, .wave, .raiseRoof, .swim, .robot, .noodleArms].randomElement()!) }
        happening(bar: index)
    }

    override func dropLife() {
        cheer(bars: 4)
        gang?.t = 8
        together([.raiseRoof, .wave].randomElement()!)
        rain([(ComicArt.airBubble(), ComicArt.airSize)], count: 24, scale: 0.6...2, spin: false)
        onDrop()
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        runConga(dt: dt)
        if cheerUntil > 0, beat > cheerUntil {
            cheerUntil = 0
            for c in everyone() where c.mode == 1 { c.mode = 0 }
        }
    }
}
