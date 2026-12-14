import DJAnimatorCore
import SpriteKit

/// Close-up on the beach: the crew in two rows, dancing big to the beat.
final class IslandZoomScene: ActScene {
    private var antics: Antics?
    private var monkey: Critter?
    private var seaLion: Critter?

    override var capacity: Int { 15 }

    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 620, y: 380), zoom: 1.5),
         Shot(center: CGPoint(x: 1300, y: 380), zoom: 1.5),
         Shot(center: CGPoint(x: 960, y: 300), zoom: 1.35),
         Shot(center: CGPoint(x: 260, y: 620), zoom: 2.1),
         Shot(center: CGPoint(x: 1650, y: 200), zoom: 2.0),
         Shot(center: CGPoint(x: 1560, y: 560), zoom: 2.0)]
    }

    override var burstWords: [String] { ["BOOM!", "YO HO!", "PARTY!", "KABOOM!", "WOOHOO!"] }

    override func build() {
        sky("zoom", top: .rgb(1, 0.6, 0.3), bottom: .rgb(1, 0.9, 0.55), dot: .rgb(1, 0.45, 0.2))
        sun(at: CGPoint(x: 360, y: 860), scale: 1.3, dip: 300)
        clouds(4, minY: 780, maxY: 1020)
        sea(y: 380, height: 240)
        let beach = claim("beach") { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.beach(), size: ComicArt.beachSize)
            s.anchorPoint = .zero
            return s
        }
        beach.position = .zero
        beach.zPosition = -40
        palm(0, at: CGPoint(x: 120, y: 200), scale: 1.25, z: -30)
        palm(1, at: CGPoint(x: 1800, y: 200), scale: 1.15, flipped: true, z: -30)

        // Detail: a parrot in one palm, a pirate monkey in the other, treasure, shells, crabs and a campfire.
        if let palm0 = stage?.element("palm-0"), palm0.childNode(withName: "perch") == nil {
            let perch = SKNode()
            perch.name = "perch"
            perch.position = CGPoint(x: 40, y: 318)
            perch.zPosition = 0.5
            perch.addChild(Critters.perchedParrot(scale: 0.8))
            palm0.addChild(perch)
        }
        let monkey = claim("monkey") { Critters.monkey(scale: 0.9) }
        monkey.position = CGPoint(x: 1770, y: 560)
        monkey.setScale(0.9)
        monkey.zPosition = -29
        self.monkey = monkey
        let chest = claim("chest-beach") { Critters.treasure(scale: 0.9) }
        chest.position = CGPoint(x: 1640, y: 40)
        chest.setScale(0.9)
        chest.zPosition = 35
        for (i, (x, y)) in [(300.0, 30.0), (820.0, 140.0), (1240.0, 24.0), (1480.0, 170.0), (600.0, 210.0)].enumerated() {
            let shell = claim("shell-\(i)") { SKSpriteNode(texture: ComicArt.shell(i), size: CGSize(width: 60, height: 50)) }
            shell.position = CGPoint(x: x, y: y)
            shell.zPosition = 30
        }
        for i in 0..<3 {
            let crab = claim("crab-\(i)") { Critters.crab(minX: 150, maxX: 1770, y: [30.0, 120.0, 200.0][i], scale: 0.7) }
            crab.zPosition = [45.0, 25.0, 12.0][i]
        }
        let fire = claim("campfire-beach") { Critters.campfire(scale: 0.8, lit: true) }
        fire.position = CGPoint(x: 1350, y: 200)
        fire.setScale(0.8)
        fire.zPosition = 26
        let lion = claim("sealion") { Critters.seaLion(scale: 0.6) { [weak self] p, parent in self?.oink(at: p, in: parent) } }
        lion.position = CGPoint(x: 1560, y: 430)
        lion.setScale(0.6)
        lion.zPosition = -35
        seaLion = lion
        _ = fx

        // Antics happen along each row; afterwards everyone walks back to their spot.
        let antics = Antics(scene: self, xRange: 260...1660, kinds: [.chase, .carry, .duel, .toast, .dig, .climb, .lightFire]) { p, _ in
            p.position.y < 200 ? 70 : 330
        }
        antics.trees = [
            Antics.Tree(x: 150, baseY: 330, topY: 560, z: -30),
            Antics.Tree(x: 1760, baseY: 330, topY: 520, z: -30),
        ]
        antics.fires = [fire]
        antics.busyShare = 0.4
        antics.onFinish = { [weak self] p in self?.backToSpot(p) }
        self.antics = antics
    }

    /// Different spread every time the beach comes up.
    private let layoutSeed = UInt64.random(in: 0...UInt64.max / 2)

    /// Spots spread over the whole beach: each pirate gets its own strip across the beach and a random
    /// depth in it (further back = smaller), keeping clear of the campfire. Stable per index and crew size.
    private func slot(for index: Int, total: Int) -> (CGPoint, CGFloat, CGFloat) {
        var rng = SplitMix64(seed: layoutSeed &+ UInt64(total * 1000 + index))
        // Shuffle which strip goes to which pirate, so neighbors in the crew don't stand side by side.
        var strips = Array(0..<max(1, total))
        var stripRng = SplitMix64(seed: layoutSeed &+ UInt64(total))
        strips.shuffle(using: &stripRng)
        let strip = CGFloat(strips[min(index, strips.count - 1)])
        let from: CGFloat = 300, to: CGFloat = 1620
        let w = (to - from) / CGFloat(max(1, total))
        var x = from + w * (strip + 0.5 + 0.6 * (CGFloat(rng.nextDouble()) - 0.5))
        var y = 60 + 280 * CGFloat(rng.nextDouble())
        // Not in the campfire (1350, 200) or on the treasure chest (1640, 40).
        if abs(x - 1350) < 120, abs(y - 200) < 90 { y = y < 200 ? 90 : 320 }
        if x > 1560, y < 120 { x = 1540 }
        let depth = (y - 60) / 280 // 0 front … 1 back
        let crowd = min(1, 10 / CGFloat(max(1, total)))
        let scale = (1.0 - 0.3 * depth) * max(0.45, crowd)
        return (CGPoint(x: x, y: y), scale, 10 + 30 * (1 - depth))
    }

    override func place(_ pirate: PirateNode, index: Int, total: Int) {
        let (pt, scale, z) = slot(for: index, total: total)
        pirate.setScale(scale)
        pirate.zPosition = z
        pirate.position = pt
        content.addChild(pirate)
    }

    private func backToSpot(_ p: PirateNode) {
        guard let i = pirates.firstIndex(where: { $0 === p }) else { return }
        let (pt, scale, z) = slot(for: i, total: pirates.count)
        p.zPosition = z
        if p.isJumping {
            p.run(SKAction.sequence([SKAction.wait(forDuration: 0.7), SKAction.run { [weak p] in
                p?.walkSpeed = 300
                p?.walkTarget = pt
            }]))
        } else {
            p.walkSpeed = 300
            p.walkTarget = pt
        }
        p.run(SKAction.scale(to: scale, duration: 0.8))
    }

    override func rosterDidChange() {
        for (i, p) in pirates.enumerated() where !p.isBusy {
            let (pt, scale, z) = slot(for: i, total: pirates.count)
            p.walkSpeed = 400
            p.walkTarget = pt
            p.zPosition = z
            // Grow/shrink while walking between rows instead of snapping.
            p.run(SKAction.scale(to: scale, duration: 0.8))
        }
    }

    override func tick(dt: CGFloat) {
        animateSun(dt: dt)
        antics?.tick(dt: dt)
    }

    private var free: [PirateNode] { pirates.filter { !$0.isBusy && !$0.isJumping && !$0.isMidAction && $0.parent === content } }

    override func handle(_ event: VisEvent) {
        switch event {
        case .bar(let index):
            if index % 4 == 0 {
                for p in free where Bool.random() { p.randomizeMove() }
            }
            antics?.bar(pool: free.filter { $0.walkTarget == nil }, all: pirates)
            spawnLife(bar: index)
            if music.vibe == .build {
                // Front row hops on every bar during a build, getting the crowd up.
                for (i, p) in pirates.enumerated() where i % 2 == 1 && !p.isJumping && !p.isBusy && !p.isMidAction && p.walkTarget == nil {
                    p.jump(to: p.position, height: 80, duration: 60 / music.bpm)
                }
            }
            if index % 4 == 1, Double.random(in: 0...1) < 0.6, let monkey, let target = free.filter({ $0.position.x > 900 }).randomElement() {
                // The monkey pelts someone with a coconut.
                Critters.throwCoconut(monkey, at: target.position + CGPoint(x: 0, y: target.headTop * target.yScale)) { [weak self, weak target] point in
                    guard let self, let target, target.parent != nil, !target.isJumping else { return }
                    self.pop("BONK!", at: point, in: self.content, scale: 0.7, color: .systemYellow)
                    target.jump(to: target.position, height: 60, duration: 0.4, spin: true)
                }
            }
        case .beat:
            antics?.beat()
        case .vibeChanged(let vibe):
            let moves: [PirateNode.Move] = switch vibe {
            case .chill: [.sway, .headbang, .drink]
            case .build: [.hop, .armsUp, .hiphop]
            case .drop: [.hop, .armsUp, .twist, .salto, .hiphop, .handstand]
            case .breakdown: [.sway, .armsUp, .handstand]
            }
            for p in pirates where !p.isBusy { p.want(moves.randomElement()!) }
        case .drop:
            for p in free where p.walkTarget == nil {
                p.jump(to: p.position, height: 240, duration: 2 * 60 / music.bpm, spin: Bool.random())
            }
            if let seaLion { Critters.seaLionFlip(seaLion) }
        case .kick where music.energy > 0.5 && Double.random(in: 0...1) < 0.12:
            let fish = Critters.jumpingFish(from: CGPoint(x: .random(in: 200...1700), y: 420), distance: .random(in: -200...200), height: 120, scale: 0.55)
            fish.zPosition = -45
            fx.addChild(fish)
        default:
            break
        }
    }

    private func oink(at point: CGPoint, in parent: SKNode) {
        pop(["OINK!", "OINK OINK!", "ORF ORF!"].randomElement()!, at: point, in: parent, scale: 0.7, color: .systemPink)
    }

    private func spawnLife(bar index: Int) {
        if Double.random(in: 0...1) < 0.2 {
            let fromLeft = Bool.random()
            let shark = Critters.jumpingShark(from: CGPoint(x: fromLeft ? .random(in: 200...800) : .random(in: 1100...1700), y: .random(in: 440...520)),
                                              distance: fromLeft ? 260 : -260, height: 150, scale: 0.4)
            shark.zPosition = -45
            fx.addChild(shark)
        }
        if Double.random(in: 0...1) < 0.35 {
            let gull = Critters.flyer(.seagull, y: .random(in: 700...1000), leftToRight: Bool.random(), scale: .random(in: 0.8...1.2), duration: .random(in: 6...9))
            gull.zPosition = -85
            fx.addChild(gull)
        }
        if index % 8 == 5 {
            let fromLeft = Bool.random()
            let dive = Critters.mermaidDive(from: CGPoint(x: fromLeft ? .random(in: 300...800) : .random(in: 1100...1600), y: 420),
                                            distance: fromLeft ? 280 : -280, scale: 0.5, hair: Int.random(in: 0..<3))
            dive.zPosition = -45
            fx.addChild(dive)
        }
        if index % 16 == 11 {
            let serpent = Critters.seaSerpent(y: 470, leftToRight: Bool.random(), scale: 0.45, duration: 12)
            serpent.zPosition = -46
            fx.addChild(serpent)
        }
        if index % 16 == 3 {
            let phoenix = Critters.phoenix(y: .random(in: 780...940), leftToRight: Bool.random(), scale: 0.8, duration: 7)
            phoenix.zPosition = -84
            fx.addChild(phoenix)
        }
    }
}
