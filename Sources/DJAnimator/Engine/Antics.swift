import DJAnimatorCore
import SpriteKit

/// Little stories pirates act out on the ground between dancing: chasing each other, giving a shoulder ride,
/// digging for treasure and lugging the chest off, fishing, sword duels, a toast with bottles, climbing a tree,
/// lighting a campfire, and (Halloween) sneaking up to scare someone, a pistol shootout and dancing as a pair.
/// A scene owns one `Antics`, feeds it bars/beats/frames, and gets each pirate back
/// through `onFinish` when its antic is over. While busy, `PirateNode.antic` is set and scenes leave it alone.
final class Antics {
    struct Tree { var x: CGFloat; var baseY: CGFloat; var topY: CGFloat; var z: CGFloat }
    struct FishingSpot { var point: CGPoint; var facing: CGFloat; var depth: CGFloat }

    enum Kind: CaseIterable { case chase, carry, dig, fish, duel, toast, climb, lightFire, scare, shootout, pairDance }
    /// The antics of the Pirates act.
    static let classic: [Kind] = [.chase, .carry, .dig, .fish, .duel, .toast, .climb, .lightFire]

    final class Antic {
        let kind: Kind
        var pirates: [PirateNode]
        var phase = 0
        var t: CGFloat = 0
        var beats = 0
        var props: [SKNode] = []
        var tree: Tree?
        var spot: FishingSpot?
        var fire: Critter?
        init(kind: Kind, pirates: [PirateNode]) { self.kind = kind; self.pirates = pirates }
    }

    weak var scene: ActScene?
    /// Where pirates walk (parent coordinates) and the ground height for a pirate at x.
    var xRange: ClosedRange<CGFloat>
    var groundY: (PirateNode, CGFloat) -> CGFloat
    var kinds: [Kind]
    var trees: [Tree] = []
    var fishingSpots: [FishingSpot] = []
    var fires: [Critter] = []
    /// At most this share of the crew is busy with antics at once.
    var busyShare: Double = 0.5
    /// Chance per bar to start a new antic.
    var chance: Double = 0.6
    var onFinish: (PirateNode) -> Void = { _ in }

    private(set) var active: [Antic] = []

    init(scene: ActScene, xRange: ClosedRange<CGFloat>, kinds: [Kind], groundY: @escaping (PirateNode, CGFloat) -> CGFloat) {
        self.scene = scene
        self.xRange = xRange
        self.kinds = kinds
        self.groundY = groundY
    }

    private var bpm: Double { max(60, scene?.music.bpm ?? 120) }
    private func beats(_ n: Double) -> CGFloat { CGFloat(n * 60 / bpm) }

    // MARK: - Starting

    /// Maybe start something new among `pool` (pirates that are free, on the ground, not jumping).
    func bar(pool: [PirateNode], all: [PirateNode]) {
        let free = pool.filter { !$0.isBusy && !$0.isJumping && !$0.isMidAction && $0.parent != nil }
        let busy = all.filter(\.isBusy).count
        guard !free.isEmpty, Double(busy + 1) <= max(1, Double(all.count) * busyShare),
              Double.random(in: 0...1) < chance else { return }
        for kind in kinds.shuffled() where start(kind, free: free) { return }
    }

    @discardableResult
    func start(_ kind: Kind, free: [PirateNode]) -> Bool {
        let shuffled = free.shuffled()
        switch kind {
        case .chase, .carry, .duel, .toast, .scare, .shootout, .pairDance:
            guard shuffled.count >= 2 else { return false }
            var a = shuffled[0], b = shuffled[1]
            if kind == .shootout, let gunman = shuffled.first(where: { $0.item == .pistol }) {
                a = gunman
                b = shuffled.first { $0 !== a } ?? b
            }
            if kind == .duel, let swordsman = shuffled.first(where: { $0.item == .sword || $0.item == .swordShield || $0.item == .machete }) {
                a = swordsman
                b = shuffled.first { $0 !== a } ?? b
            }
            if kind == .toast, let drinker = shuffled.first(where: { $0.item == .bottle }) {
                a = drinker
                b = shuffled.first { $0 !== a } ?? b
            }
            begin(Antic(kind: kind, pirates: [a, b]))
        case .dig:
            begin(Antic(kind: kind, pirates: [shuffled[0]]))
        case .fish:
            let taken = active.compactMap { $0.spot?.point }
            guard let spot = fishingSpots.filter({ s in !taken.contains(s.point) }).randomElement() else { return false }
            let a = Antic(kind: kind, pirates: [shuffled[0]])
            a.spot = spot
            begin(a)
        case .climb:
            let taken = active.compactMap { $0.tree?.x }
            guard let tree = trees.filter({ !taken.contains($0.x) }).randomElement() else { return false }
            let a = Antic(kind: kind, pirates: [shuffled[0]])
            a.tree = tree
            begin(a)
        case .lightFire:
            let taken = active.compactMap { $0.fire }
            guard let fire = fires.filter({ f in !f.flag && !taken.contains { $0 === f } }).randomElement() else { return false }
            let a = Antic(kind: kind, pirates: [shuffled[0]])
            a.fire = fire
            begin(a)
        }
        return true
    }

    private func begin(_ a: Antic) {
        for p in a.pirates {
            p.antic = a
            p.walkTarget = nil
            p.onArrive = nil
            p.pose = .dance
        }
        active.append(a)
        let p = a.pirates[0]
        switch a.kind {
        case .chase:
            walk(p, to: farX(from: p.position.x), speed: 300)
        case .carry, .toast:
            let other = a.pirates[1]
            let side: CGFloat = p.position.x < other.position.x ? -1 : 1
            walk(p, to: clampX(other.position.x + side * (a.kind == .carry ? 4 : 90) * p.yScale), speed: 240)
        case .duel:
            let other = a.pirates[1]
            let side: CGFloat = other.position.x < p.position.x ? -1 : 1
            walk(other, to: clampX(p.position.x + side * 150 * p.yScale), speed: 260)
        case .scare:
            // Tiptoe up behind the other one.
            let other = a.pirates[1]
            walk(p, to: clampX(other.position.x - other.facing * 70 * p.yScale), speed: 130)
        case .shootout:
            let other = a.pirates[1]
            let side: CGFloat = other.position.x < p.position.x ? -1 : 1
            walk(other, to: clampX(p.position.x + side * 260 * p.yScale), speed: 240)
        case .pairDance:
            let other = a.pirates[1]
            let side: CGFloat = p.position.x < other.position.x ? -1 : 1
            walk(p, to: clampX(other.position.x + side * 110 * p.yScale), speed: 240)
        case .dig:
            walk(p, to: digX(for: p), speed: 160)
        case .fish:
            if let s = a.spot { p.walkSpeed = 200; p.walkTarget = s.point }
        case .climb:
            if let tree = a.tree { p.walkSpeed = 220; p.walkTarget = CGPoint(x: tree.x, y: tree.baseY) }
        case .lightFire:
            if let fire = a.fire {
                let side: CGFloat = p.position.x < fire.position.x ? -1 : 1
                walk(p, to: clampX(fire.position.x + side * 90 * abs(fire.yScale) / 0.8), speed: 220)
            }
        }
    }

    // MARK: - Running

    func tick(dt: CGFloat) {
        for a in active where !a.pirates.isEmpty { // empty = already ended (e.g. from a jump's completion)
            // The stage took one of them elsewhere (scene switch, bench, removed face): drop it.
            if a.pirates.contains(where: { $0.antic !== a || $0.parent == nil }) { end(a); continue }
            a.t += dt
            step(a, dt: dt)
        }
        active.removeAll { a in a.pirates.isEmpty }
    }

    func beat() {
        for a in active where !a.pirates.isEmpty {
            a.beats += 1
            let p = a.pirates[0]
            switch a.kind {
            case .dig where a.phase == 1:
                if let parent = p.parent { dirt(at: p.position + CGPoint(x: 70 * p.facing * p.yScale, y: 10), in: parent, scale: p.yScale) }
            case .fish where a.phase == 1 && a.beats % 4 == 0 && Double.random(in: 0...1) < 0.5:
                p.catchFish()
            case .duel where a.phase == 1:
                let mid = (p.position + a.pirates[1].position) * 0.5 + CGPoint(x: 0, y: 170 * p.yScale)
                if let parent = p.parent { clang(at: mid, in: parent, scale: p.yScale, word: a.beats % 4 == 0) }
            case .shootout where a.phase == 1 && a.beats % 2 == 0:
                bang(a)
            default:
                break
            }
        }
    }

    private func step(_ a: Antic, dt: CGFloat) {
        guard let p = a.pirates.first else { return }
        let q = a.pirates.count > 1 ? a.pirates[1] : p
        let s = p.yScale
        switch a.kind {
        case .chase:
            if p.walkTarget == nil { walk(p, to: farX(from: p.position.x), speed: 300) }
            q.walkSpeed = 280
            q.walkTarget = CGPoint(x: p.position.x, y: groundY(q, p.position.x))
            if a.t > 1, abs(p.position.x - q.position.x) < 50 * s || a.t > 7 {
                // Tagged! The runner jumps in fright.
                p.jump(to: p.position, height: 90 * s, duration: 0.45)
                end(a)
            }
        case .carry:
            switch a.phase {
            case 0 where p.walkTarget == nil:
                a.phase = 1
                q.facing = p.facing
                q.jump(to: p.position + CGPoint(x: 0, y: PirateNode.shoulderY * s), height: 90 * s, duration: 0.5) { [weak q, weak p] in
                    guard let q, let p, q.antic === a else { return }
                    q.mount = p
                    q.pose = .ride
                    p.holdsOverhead = true
                    a.phase = 2
                    self.walk(p, to: self.farX(from: p.position.x), speed: 120)
                }
            case 2 where p.walkTarget == nil:
                a.phase = 3
                a.t = 0
            case 3 where a.t > beats(4):
                a.phase = 4
                q.mount = nil
                p.holdsOverhead = false
                let land = CGPoint(x: clampX(p.position.x + p.facing * 90 * s), y: 0)
                q.jump(to: CGPoint(x: land.x, y: groundY(p, land.x)), height: 70 * s, duration: 0.5) { [weak self] in self?.end(a) }
            default:
                break
            }
        case .toast:
            switch a.phase {
            case 0 where p.walkTarget == nil:
                a.phase = 1
                a.t = 0
                p.facing = q.position.x > p.position.x ? 1 : -1
                q.facing = -p.facing
                p.move = .drink
                q.move = .drink
            case 1 where a.t > beats(8):
                p.randomizeMove(); q.randomizeMove()
                end(a)
            default:
                break
            }
        case .duel:
            switch a.phase {
            case 0 where q.walkTarget == nil:
                a.phase = 1
                a.t = 0
                p.facing = q.position.x > p.position.x ? 1 : -1
                q.facing = -p.facing
                p.pose = .duel
                q.pose = .duel
            case 1:
                p.pose = .duel; q.pose = .duel
                if a.t > beats(8) {
                    // Someone loses and tumbles backwards.
                    let loser = Bool.random() ? p : q
                    let to = clampX(loser.position.x - loser.facing * 120 * s)
                    p.pose = .dance; q.pose = .dance
                    loser.jump(to: CGPoint(x: to, y: groundY(loser, to)), height: 60 * s, duration: 0.6, spin: true)
                    end(a)
                }
            default:
                break
            }
        case .scare:
            switch a.phase {
            case 0 where p.walkTarget == nil:
                a.phase = 1
                a.t = 0
                p.facing = q.position.x > p.position.x ? 1 : -1
                p.pose = .dance
                p.move = .armsUp
                if let parent = p.parent {
                    scene?.pop(["BOO!", "BUH!", "RAAH!"].randomElement()!, at: p.position + CGPoint(x: 0, y: 300 * s), in: parent,
                               scale: s / 0.42 * 0.55, color: .systemOrange)
                }
                // The other one leaps out of their skin and runs for it.
                q.facing = -p.facing
                let away = clampX(q.position.x + p.facing * 220 * s)
                q.jump(to: CGPoint(x: away, y: groundY(q, away)), height: 150 * s, duration: 0.6, spin: Bool.random())
            case 1 where a.t > beats(2) && !q.isJumping:
                p.randomizeMove()
                end(a)
            default:
                break
            }
        case .shootout:
            switch a.phase {
            case 0 where q.walkTarget == nil:
                a.phase = 1
                a.t = 0
                a.beats = 0
                p.facing = q.position.x > p.position.x ? 1 : -1
                q.facing = -p.facing
                p.pose = .aim
                q.pose = .dance
                q.move = .armsUp // hands up!
            case 1:
                p.pose = .aim
                if a.t > beats(6) {
                    // The last shot knocks the other one's hat off… well, them over.
                    p.pose = .dance
                    let to = clampX(q.position.x + p.facing * 140 * s)
                    q.jump(to: CGPoint(x: to, y: groundY(q, to)), height: 70 * s, duration: 0.6, spin: true)
                    end(a)
                }
            default:
                break
            }
        case .pairDance:
            switch a.phase {
            case 0 where p.walkTarget == nil:
                a.phase = 1
                a.t = 0
                p.facing = q.position.x > p.position.x ? 1 : -1
                q.facing = -p.facing
                let move = [PirateNode.Move.twist, .hiphop, .sway, .armsUp].randomElement()!
                p.move = move
                q.move = move
            case 1 where a.t > beats(8):
                // Finish with a high jump together.
                a.phase = 2
                p.jump(to: p.position, height: 110 * s, duration: 0.5)
                q.jump(to: q.position, height: 110 * s, duration: 0.5) { [weak self] in self?.end(a) }
            default:
                break
            }
        case .dig:
            switch a.phase {
            case 0 where p.walkTarget == nil:
                // Dig on the side where the hole is allowed (on the ground, away from fires, palms and water).
                let reach = 80 * s
                if !holeAllowed(p.position.x + reach * p.facing, scale: s) {
                    guard holeAllowed(p.position.x - reach * p.facing, scale: s) else { end(a); break }
                    p.facing = -p.facing
                }
                a.phase = 1
                a.t = 0
                p.pose = .dig
                if let parent = p.parent {
                    let hole = SKSpriteNode(texture: ComicArt.hole(), size: ComicArt.holeSize)
                    hole.position = p.position + CGPoint(x: 80 * p.facing * s, y: 4 * s)
                    hole.zPosition = p.zPosition - 0.5
                    hole.userData = ["ground": true] // depth-sorted with the figures (see Stage.sortByDepth)
                    hole.setScale(0.01)
                    parent.addChild(hole)
                    hole.run(SKAction.scale(to: s * 1.1, duration: Double(beats(8))))
                    // Never left lying around (e.g. when the scene changes mid-dig).
                    hole.run(SKAction.sequence([SKAction.wait(forDuration: 15), SKAction.fadeOut(withDuration: 0.6), SKAction.removeFromParent()]),
                             withKey: "expire")
                    a.props.append(hole)
                }
            case 1:
                p.pose = .dig
                guard a.t > beats(8) else { break }
                p.pose = .dance
                if Double.random(in: 0...1) < 0.65, let parent = p.parent, let hole = a.props.first {
                    // Found something! The chest pops out and goes up over the pirate's head.
                    a.phase = 2
                    let chest = SKSpriteNode(texture: ComicArt.smallChest(), size: ComicArt.smallChestSize)
                    chest.anchorPoint = CGPoint(x: 0.5, y: 0)
                    chest.position = hole.position
                    chest.zPosition = p.zPosition + 0.5
                    // The treasure is out: the hole fills in shortly after.
                    a.props.removeAll { $0 === hole }
                    hole.removeAction(forKey: "expire")
                    hole.run(SKAction.sequence([SKAction.wait(forDuration: 1.2), SKAction.fadeOut(withDuration: 0.6), SKAction.removeFromParent()]))
                    chest.setScale(s * 1.3)
                    parent.addChild(chest)
                    sparkle(chest, scale: s)
                    let top = p.position + CGPoint(x: 0, y: p.headTop * s)
                    chest.run(SKAction.sequence([
                        SKAction.moveBy(x: 0, y: 120 * s, duration: 0.3),
                        SKAction.move(to: top, duration: 0.35),
                        SKAction.removeFromParent(),
                    ])) { [weak p, weak self] in
                        guard let p, let self, p.antic === a else { return }
                        p.carriesChest = true
                        a.phase = 3
                        self.walk(p, to: self.farX(from: p.position.x), speed: 110)
                    }
                } else {
                    p.move = .headbang // nothing there, how annoying
                    end(a)
                }
            case 3 where p.walkTarget == nil:
                // Put the chest down; it sits there glinting for a while.
                p.carriesChest = false
                if let parent = p.parent {
                    let chest = Critters.treasure(scale: s * 0.6)
                    chest.position = p.position + CGPoint(x: 70 * p.facing * s, y: 0)
                    chest.zPosition = p.zPosition - 0.4
                    parent.addChild(chest)
                    chest.run(SKAction.sequence([SKAction.wait(forDuration: 10), SKAction.fadeOut(withDuration: 1), SKAction.removeFromParent()]))
                }
                end(a)
            default:
                break
            }
        case .fish:
            guard let spot = a.spot else { end(a); return }
            switch a.phase {
            case 0 where p.walkTarget == nil:
                a.phase = 1
                a.t = 0
                p.facing = spot.facing
                p.fishDepth = spot.depth / max(0.01, s)
                p.pose = .fish
            case 1:
                p.facing = spot.facing
                p.pose = .fish
                if a.t > beats(16) { p.pose = .dance; end(a) }
            default:
                break
            }
        case .climb:
            guard let tree = a.tree else { end(a); return }
            switch a.phase {
            case 0 where p.walkTarget == nil:
                a.phase = 1
                p.aloft = true
                p.zPosition = max(p.zPosition, tree.z + 0.6)
            case 1:
                p.pose = .climb
                p.position.y += dt * 30 * CGFloat(bpm / 60) * s / 0.42
                if p.position.y >= tree.topY {
                    p.position.y = tree.topY
                    p.pose = .dance
                    p.move = .armsUp
                    a.phase = 2
                    a.t = 0
                }
            case 2 where a.t > beats(6):
                a.phase = 3
                let x = clampX(tree.x + (Bool.random() ? 1 : -1) * 130 * s)
                p.jump(to: CGPoint(x: x, y: groundY(p, x)), height: 80 * s, duration: 0.8, spin: Bool.random()) { [weak self] in self?.end(a) }
            default:
                break
            }
        case .lightFire:
            guard let fire = a.fire else { end(a); return }
            switch a.phase {
            case 0 where p.walkTarget == nil:
                a.phase = 1
                a.t = 0
                p.facing = fire.position.x > p.position.x ? 1 : -1
                p.pose = .push
            case 1:
                p.pose = .push
                if a.t > beats(3) {
                    Critters.light(fire)
                    p.pose = .dance
                    p.move = .armsUp
                    end(a)
                }
            default:
                break
            }
        }
    }

    private func end(_ a: Antic) {
        for p in a.pirates where p.antic === a {
            p.clearAntics()
            p.walkTarget = nil
            p.onArrive = nil
            onFinish(p)
        }
        for prop in a.props {
            prop.removeAction(forKey: "expire")
            prop.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.8), SKAction.removeFromParent()]))
        }
        a.props = []
        a.pirates = []
    }

    // MARK: - Helpers

    private func clampX(_ x: CGFloat) -> CGFloat { min(xRange.upperBound, max(xRange.lowerBound, x)) }

    private func walk(_ p: PirateNode, to x: CGFloat, speed: CGFloat) {
        p.walkSpeed = speed * max(0.5, p.yScale / 0.6)
        p.walkTarget = CGPoint(x: x, y: groundY(p, x))
    }

    /// A random spot far-ish from `x` where nobody stands.
    private func farX(from x: CGFloat) -> CGFloat {
        let span = xRange.upperBound - xRange.lowerBound
        return pick { abs($0 - x) > span * 0.25 } ?? CGFloat.random(in: xRange)
    }

    /// A random spot where nobody stands or is heading.
    func freeX(for p: PirateNode) -> CGFloat {
        pick(except: p) { _ in true } ?? CGFloat.random(in: xRange)
    }

    /// Any random spot that passes `ok` and has a little room around it. Truly random among the free ones
    /// (picking "the emptiest" spot made everyone walk to the same few places).
    private func pick(except p: PirateNode? = nil, _ ok: (CGFloat) -> Bool) -> CGFloat? {
        let room: CGFloat = 70 * (p.map { abs($0.yScale) / 0.6 } ?? 1)
        let candidates = (0..<16).map { _ in CGFloat.random(in: xRange) }.filter(ok)
        return candidates.filter { crowd($0, except: p) > room }.randomElement() ?? candidates.randomElement()
    }

    /// Where a pirate can stand to dig: a hole fits on one side.
    private func digX(for p: PirateNode) -> CGFloat {
        let reach = 80 * abs(p.yScale)
        return pick(except: p) { holeAllowed($0 + reach, scale: abs(p.yScale)) || holeAllowed($0 - reach, scale: abs(p.yScale)) }
            ?? p.position.x
    }

    /// Treasure holes go on plain ground only: inside the walkable range (beyond it is water or a drop),
    /// not on or next to a campfire, a palm or tree, or a fishing spot at the water's edge.
    private func holeAllowed(_ x: CGFloat, scale: CGFloat) -> Bool {
        let margin = 70 * scale
        guard x > xRange.lowerBound + margin, x < xRange.upperBound - margin else { return false }
        if fires.contains(where: { abs($0.position.x - x) < 170 * max(0.4, abs($0.yScale)) + 60 * scale }) { return false }
        if trees.contains(where: { abs($0.x - x) < 120 * scale + 40 }) { return false }
        if fishingSpots.contains(where: { abs($0.point.x - x) < 120 * scale }) { return false }
        return true
    }

    /// Smaller = more crowded: distance to the nearest pirate (or walk target) at x.
    private func crowd(_ x: CGFloat, except: PirateNode? = nil) -> CGFloat {
        let others = (scene?.pirates ?? []).filter { $0 !== except && $0.parent === except?.parent ?? $0.parent }
        return others.map { min(abs($0.position.x - x), abs(($0.walkTarget?.x ?? $0.position.x) - x)) }.min() ?? .infinity
    }

    private func dirt(at point: CGPoint, in parent: SKNode, scale: CGFloat) {
        for _ in 0..<2 {
            let d = SKSpriteNode(texture: ComicArt.puff(), size: ComicArt.puffSize)
            d.color = NSColor(srgbRed: 0.75, green: 0.55, blue: 0.3, alpha: 1)
            d.colorBlendFactor = 0.8
            d.position = point
            d.zPosition = 300
            d.setScale(0.15 * scale / 0.42)
            parent.addChild(d)
            d.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: .random(in: -80...80) * scale, y: .random(in: 80...160) * scale, duration: 0.5),
                                SKAction.scale(to: 0.35 * scale / 0.42, duration: 0.5)]),
                SKAction.fadeOut(withDuration: 0.25),
                SKAction.removeFromParent(),
            ]))
        }
    }

    /// One shot in a shootout: a bang and smoke at the muzzle, the target flinches.
    private func bang(_ a: Antic) {
        guard a.pirates.count > 1, let parent = a.pirates[0].parent else { return }
        let p = a.pirates[0], q = a.pirates[1], s = p.yScale
        let muzzle = p.position + CGPoint(x: p.facing * 100 * s, y: 128 * s)
        scene?.puff(at: muzzle, in: parent, scale: 0.35 * s / 0.42)
        scene?.pop(["BANG!", "PENG!", "PEW!"].randomElement()!, at: muzzle + CGPoint(x: 0, y: 50 * s), in: parent,
                   scale: s / 0.42 * 0.45, color: .systemYellow)
        if !q.isJumping { q.jump(to: q.position, height: 50 * s, duration: 0.3) }
    }

    private func clang(at point: CGPoint, in parent: SKNode, scale: CGFloat, word: Bool) {
        for _ in 0..<6 {
            let spark = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 26, height: 26))
            spark.color = .systemYellow
            spark.colorBlendFactor = 0.6
            spark.position = point
            spark.zPosition = 320
            spark.setScale(scale / 0.42)
            parent.addChild(spark)
            let a = CGFloat.random(in: 0...(2 * .pi)), r = CGFloat.random(in: 40...90) * scale / 0.42
            spark.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: cos(a) * r, y: sin(a) * r, duration: 0.3), SKAction.fadeOut(withDuration: 0.3)]),
                SKAction.removeFromParent(),
            ]))
        }
        if word { scene?.pop(["CLANG!", "CLING!", "TSCHING!"].randomElement()!, at: point + CGPoint(x: 0, y: 60 * scale), in: parent, scale: scale / 0.42 * 0.5) }
    }

    private func sparkle(_ node: SKNode, scale: CGFloat) {
        guard let parent = node.parent else { return }
        for _ in 0..<5 {
            let g = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 32, height: 32))
            g.position = node.position + CGPoint(x: .random(in: -50...50) * scale, y: .random(in: 20...90) * scale)
            g.zPosition = node.zPosition + 1
            g.setScale(0.1)
            parent.addChild(g)
            g.run(SKAction.sequence([
                SKAction.wait(forDuration: .random(in: 0...0.4)),
                SKAction.scale(to: 1.2 * scale / 0.42, duration: 0.15),
                SKAction.group([SKAction.scale(to: 0.1, duration: 0.3), SKAction.fadeOut(withDuration: 0.3)]),
                SKAction.removeFromParent(),
            ]))
        }
    }
}
