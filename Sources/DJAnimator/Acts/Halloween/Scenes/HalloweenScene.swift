import DJAnimatorCore
import SpriteKit

/// What every Halloween set shares: the crew spreads over a floor band (smaller toward the back), wanders
/// about and gets up to things with each other (scaring, shootouts, duels, dancing in pairs, toasts…),
/// while witches on brooms, bats, dragons with crew faces, spiders, ghosts and crows keep the place busy.
/// Subclasses build the scenery in `buildSet` and tune the knobs below.
class HalloweenScene: ActScene {
    /// Where the crew's feet go: front (y low) to back.
    var floor: ClosedRange<CGFloat> { 50...260 }
    var walkRange: ClosedRange<CGFloat> { 140...1780 }
    /// Spots on the floor the crew keeps away from (a campfire, say): nobody is placed or walks there.
    var keepClear: [CGRect] { [] }
    func isClear(_ p: CGPoint) -> Bool { !keepClear.contains { $0.contains(p) } }
    /// Pirate scale at the very front (shrinks 30% toward the back of the floor).
    var frontScale: CGFloat { 0.72 }
    /// Interactions in this set.
    var anticKinds: [Antics.Kind] { [.chase, .carry, .duel, .toast, .scare, .shootout, .pairDance] }
    var trees: [Antics.Tree] { [] }
    var fires: [Critter] { [] }
    /// Where flyers (witches, bats, dragons) cross, and their z.
    var flyBand: ClosedRange<CGFloat> { 620...960 }
    var flyerZ: CGFloat { -60 }
    /// z of the floor prop: small spiders crawl right on top of it, behind everything else.
    var groundZ: CGFloat { -19 }
    /// Big spiders drop on their threads from above the top of the screen (never starting mid-air).
    var spiderDrops: Bool { true }
    var spiderTopY: CGFloat { Stage.canvas.height + 40 }

    override var capacity: Int { 21 }
    override var gloom: CGFloat { 0.75 }
    override var burstWords: [String] { ["BOO!", "EEK!", "MWAHAHA!", "AAARGH!", "SPOOKY!", "HOWL!"] }

    private(set) var antics: Antics?
    private(set) var crows: [Critter] = []
    private let layoutSeed = UInt64.random(in: 0...UInt64.max)

    func buildSet() {}
    /// Cobwebs in the top corners (off for sets that aren't spooky).
    var cobwebbed: Bool { true }

    override func build() {
        buildSet()
        if cobwebbed { cobwebs() }
        _ = fx
        let antics = Antics(scene: self, xRange: walkRange, kinds: anticKinds) { p, _ in p.position.y }
        antics.trees = trees
        antics.fires = fires
        antics.busyShare = 0.5
        antics.chance = 0.75
        self.antics = antics
    }

    // MARK: - Crew

    func depth(ofY y: CGFloat) -> CGFloat { min(1, max(0, (y - floor.lowerBound) / (floor.upperBound - floor.lowerBound))) }

    func scale(atY y: CGFloat) -> CGFloat {
        let crowd = min(1, 12 / CGFloat(max(1, pirates.count)))
        return frontScale * (1 - 0.3 * depth(ofY: y)) * max(0.6, crowd)
    }

    private func slot(for index: Int, total: Int) -> CGPoint {
        var rng = SplitMix64(seed: layoutSeed &+ UInt64(total * 1000 + index))
        var strips = Array(0..<max(1, total))
        var stripRng = SplitMix64(seed: layoutSeed &+ UInt64(total))
        strips.shuffle(using: &stripRng)
        let strip = CGFloat(strips[min(index, strips.count - 1)])
        let w = (walkRange.upperBound - walkRange.lowerBound) / CGFloat(max(1, total))
        let x = walkRange.lowerBound + w * (strip + 0.5 + 0.6 * (CGFloat(rng.nextDouble()) - 0.5))
        let y = floor.lowerBound + (floor.upperBound - floor.lowerBound) * CGFloat(rng.nextDouble())
        var p = CGPoint(x: x, y: y)
        // Out of a keep-clear spot: step sideways past its nearer edge.
        if let r = keepClear.first(where: { $0.contains(p) }) { p.x = p.x < r.midX ? r.minX - 30 : r.maxX + 30 }
        return p
    }

    override func place(_ pirate: PirateNode, index: Int, total: Int) {
        let pt = slot(for: index, total: total)
        pirate.position = pt
        pirate.setScale(scale(atY: pt.y))
        pirate.zPosition = 10 + 30 * (1 - depth(ofY: pt.y))
        content.addChild(pirate)
    }

    override func rosterDidChange() {
        for (i, p) in pirates.enumerated() where !p.isBusy && !p.isJumping {
            p.walkSpeed = 300
            p.walkTarget = slot(for: i, total: pirates.count)
        }
    }

    var free: [PirateNode] { pirates.filter { !$0.isBusy && !$0.isJumping && !$0.isMidAction && $0.parent === content } }

    /// Some of the idle crew stroll somewhere else on the floor, toward the emptiest spot they can find, so
    /// the crew spreads over the whole floor. Anyone standing in a clump is very likely to move.
    private func wander() {
        func spot(_ p: PirateNode) -> CGPoint { p.walkTarget ?? p.position }
        func crowding(_ pt: CGPoint, except me: PirateNode) -> CGFloat {
            pirates.filter { $0 !== me && $0.parent === content }.map { o in
                let d = spot(o)
                return hypot(pt.x - d.x, (pt.y - d.y) * 1.5)
            }.min() ?? 9999
        }
        for p in free where p.walkTarget == nil {
            let crowded = crowding(p.position, except: p) < 170
            guard Double.random(in: 0...1) < (crowded ? 0.85 : 0.3) else { continue }
            // Best of a few random spots: the one farthest from everybody else.
            var best = p.position, bestRoom: CGFloat = -1
            for _ in 0..<10 {
                let pt = CGPoint(x: .random(in: walkRange), y: .random(in: floor))
                guard isClear(pt) else { continue }
                let room = crowding(pt, except: p) - 0.05 * abs(pt.x - p.position.x) // a little preference for nearby spots
                if room > bestRoom { best = pt; bestRoom = room }
            }
            p.walkSpeed = 120 + 100 * CGFloat(music.energy)
            p.walkTarget = best
        }
    }

    // MARK: - Shared scenery

    /// Webs in the top corners (and wherever a set adds more).
    func cobwebs(extra: [(CGPoint, CGFloat, Bool)] = []) {
        let spots: [(CGPoint, CGFloat, Bool)] = [(CGPoint(x: 0, y: 1080), 1.1, false), (CGPoint(x: 1920, y: 1080), 1.0, true)] + extra
        for (i, s) in spots.enumerated() {
            let web = claim("cobweb-\(i)") { () -> SKSpriteNode in
                let w = SKSpriteNode(texture: ComicArt.cobweb(), size: ComicArt.cobwebSize)
                w.anchorPoint = CGPoint(x: 0, y: 1)
                return w
            }
            web.position = s.0
            web.yScale = s.1
            web.xScale = s.2 ? -s.1 : s.1
            web.zPosition = 300
            web.alpha = 0.85
        }
    }

    /// A wall torch with its light (the light cuts through the gloom).
    func torch(_ i: Int, at p: CGPoint, scale: CGFloat = 0.8, z: CGFloat = -15) {
        let t = claim("htorch-\(i)") { Critters.torch(scale: scale) }
        t.position = p
        t.setScale(scale)
        t.zPosition = z
        light(i, at: p + CGPoint(x: 0, y: 110 * scale), color: .orange, radius: 300)
    }

    func light(_ i: Int, at p: CGPoint, color: NSColor, radius: CGFloat, strength: CGFloat = 0.5) {
        let l = claim("light-\(i)") { Critters.light(color: color, radius: radius, strength: strength) }
        l.position = p
        l.zPosition = 475
    }

    func fogBanks(_ specs: [(y: CGFloat, z: CGFloat, alpha: CGFloat, scale: CGFloat)], tint: NSColor? = nil) {
        for (i, f) in specs.enumerated() {
            let fog = claim("hfog-\(i)") { Critters.fogBank(minX: 0, maxX: Stage.canvas.width, alpha: f.alpha, speed: .random(in: 14...30)) }
            if fog.userData == nil {
                fog.userData = ["init": true]
                fog.position.x = CGFloat(i) * 520 + 200
            }
            fog.position.y = f.y
            fog.setScale(f.scale)
            fog.zPosition = f.z
            for case let s as SKSpriteNode in fog.children {
                s.color = tint ?? .white
                s.colorBlendFactor = tint == nil ? 0 : 0.6
            }
        }
    }

    func skeletons(_ spots: [(CGPoint, CGFloat)]) {
        for (i, s) in spots.enumerated() {
            let sk = claim("skeleton-\(i)") { Critters.skeletonDancer(scale: s.1, style: i) }
            sk.position = s.0
            sk.setScale(s.1)
            sk.zPosition = 20
        }
    }

    func pumpkins(_ spots: [(CGPoint, CGFloat)]) {
        for (i, s) in spots.enumerated() {
            let p = claim("pumpkin-\(i)") { Critters.jackOLantern(kind: i, scale: s.1) }
            p.position = s.0
            p.setScale(s.1)
            p.zPosition = 20
        }
    }

    func ghosts(_ count: Int, y: ClosedRange<CGFloat>, z: CGFloat = 60) {
        for i in 0..<count {
            let g = claim("ghost-\(i)") { Critters.ghost(minX: 150, maxX: 1770, y: .random(in: y), scale: .random(in: 0.5...0.75)) }
            g.position.y = min(y.upperBound, max(y.lowerBound, g.position.y))
            g.zPosition = z
        }
    }

    func crowsOn(_ perches: [CGPoint], scale: CGFloat = 0.55, z: CGFloat) {
        crows = perches.enumerated().map { i, p in
            let c = claim("crow-\(i)") { Critters.crow(scale: scale, facingRight: i % 2 == 0) }
            c.position = p
            c.zPosition = z
            return c
        }
    }

    /// A plain sprite element standing on the floor (sorted in depth with the crew).
    @discardableResult
    func prop(_ key: String, _ texture: @autoclosure () -> SKTexture, size: CGSize, at p: CGPoint, scale: CGFloat,
              grounded: Bool = true, z: CGFloat = 20, flipped: Bool = false) -> SKSpriteNode {
        let s = claim(key) { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: texture(), size: size)
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            return s
        }
        s.position = p
        s.zRotation = 0 // another set may have bent or tilted it
        s.yScale = scale
        s.xScale = flipped ? -scale : scale
        s.zPosition = z
        s.userData = grounded ? ["ground": true] : nil
        return s
    }

    // MARK: - Life

    func spawnWitch(y: CGFloat? = nil, z: CGFloat? = nil, fast: Bool = false) {
        let w = Critters.witchOnBroom(y: y ?? .random(in: flyBand), leftToRight: Bool.random(), scale: .random(in: 0.55...0.8),
                                      duration: fast ? .random(in: 3...4) : .random(in: 5...8), color: .random(in: 0..<6))
        w.zPosition = z ?? flyerZ
        fx.addChild(w)
        if Double.random(in: 0...1) < 0.4 {
            w.run(SKAction.sequence([SKAction.wait(forDuration: .random(in: 1...2.5)), SKAction.run { [weak self, weak w] in
                guard let self, let w, let parent = w.parent else { return }
                self.pop(["MWAHAHA!", "HEHEHE!", "CACKLE!"].randomElement()!, at: w.position + CGPoint(x: 0, y: 90), in: parent, scale: 0.6, color: .systemGreen)
            }]))
        }
    }

    func spawnDragon(z: CGFloat? = nil) {
        let d = Critters.faceDragon(y: .random(in: flyBand), leftToRight: Bool.random(), scale: .random(in: 0.55...0.75),
                                    duration: .random(in: 6...9), breathe: Bool.random()) { [weak self] p, parent, dir, z in
            self?.firePuff(at: p, in: parent, direction: dir, z: z)
        }
        d.zPosition = z ?? flyerZ
        fx.addChild(d)
    }

    func spawnBigSpider() {
        guard spiderDrops else { return }
        let s = Critters.bigSpider(drop: .random(in: 260...560), scale: .random(in: 0.5...0.85), hang: .random(in: 3...6))
        s.position = CGPoint(x: .random(in: 200...1720), y: spiderTopY)
        s.zPosition = 280
        fx.addChild(s)
    }

    func spawnSmallSpiders(_ n: Int) {
        for _ in 0..<n {
            let ltr = Bool.random()
            let y = CGFloat.random(in: 10...(floor.upperBound + 40))
            let s = Critters.crawlingSpider(from: CGPoint(x: ltr ? -40 : 1960, y: y), to: CGPoint(x: ltr ? 1960 : -40, y: y + .random(in: -60...60)),
                                            scale: .random(in: 0.12...0.2), speed: .random(in: 140...260))
            s.zPosition = groundZ + 0.5 // on the floor, behind everything standing on it
            fx.addChild(s)
        }
    }

    /// Spooky things happen all the time; sets add their own on top.
    func spawnLife(bar index: Int) {
        if Double.random(in: 0...1) < 0.5 { spawnWitch() }
        if Double.random(in: 0...1) < 0.45 {
            let bat = Critters.flyer(.bat, y: .random(in: flyBand), leftToRight: Bool.random(), scale: .random(in: 0.45...0.8), duration: .random(in: 4...7))
            bat.zPosition = flyerZ + 1
            fx.addChild(bat)
        }
        if index % 8 == 3 { spawnDragon() }
        if index % 4 == 1 || Double.random(in: 0...1) < 0.2 { spawnBigSpider() }
        if Double.random(in: 0...1) < 0.6 { spawnSmallSpiders(.random(in: 1...3)) }
        if let crow = crows.randomElement(), Double.random(in: 0...1) < 0.5 {
            Critters.caw(crow)
            if let parent = crow.parent { pop("CAW!", at: crow.position + CGPoint(x: 0, y: 70), in: parent, scale: 0.45) }
        }
    }

    // MARK: - Running

    override func tick(dt: CGFloat) {
        animateMoon()
        antics?.tick(dt: dt)
        // Size follows depth, so walking toward the back makes them smaller.
        for p in pirates where p.parent === content && !p.isJumping && p.mount == nil && !p.aloft {
            let target = scale(atY: p.position.y)
            p.setScale(p.yScale + (target - p.yScale) * min(1, dt * 6))
        }
    }

    override func handle(_ event: VisEvent) {
        switch event {
        case .bar(let index):
            if index % 4 == 0 { for p in free where Bool.random() { p.randomizeMove() } }
            antics?.bar(pool: free.filter { $0.walkTarget == nil }, all: pirates)
            wander()
            spawnLife(bar: index)
        case .beat:
            antics?.beat()
        case .vibeChanged(let vibe):
            let moves = moves(for: vibe)
            for p in pirates where !p.isBusy { p.want(moves.randomElement()!) }
        case .drop:
            for p in free where p.walkTarget == nil {
                p.jump(to: p.position, height: 200 * p.yScale / 0.7, duration: 2 * 60 / music.bpm, spin: Bool.random())
            }
            dropLife()
        default:
            break
        }
    }

    /// The dance moves that fit a vibe.
    func moves(for vibe: Vibe) -> [PirateNode.Move] {
        switch vibe {
        case .chill: [.sway, .headbang, .drink]
        case .build: [.hop, .armsUp, .hiphop]
        case .drop: [.hop, .armsUp, .twist, .salto, .hiphop, .handstand]
        case .breakdown: [.sway, .armsUp, .handstand]
        }
    }

    /// What flies and crawls in on a drop.
    func dropLife() {
        for i in 0..<3 { spawnWitch(y: flyBand.lowerBound + CGFloat(i) * 110, fast: true) }
        spawnDragon()
        spawnSmallSpiders(5)
    }
}
