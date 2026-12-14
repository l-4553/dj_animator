import DJAnimatorCore
import SpriteKit

/// The whole crew on one big ship, partying on the rocking deck.
/// Shares "ship-main" with the overview, so that ship sails in and grows into this one.
final class ShipPartyScene: ActScene {
    private let shipScale: CGFloat = 1.35
    private var ship = SKNode()
    private var groupMove: PirateNode.Move?
    private let deckY = ComicArt.shipDeckY - 6
    private var antics: Antics?
    private var seaLion: Critter?

    override var capacity: Int { 18 }
    // The ship already rocks; a still camera keeps the whole frame from wobbling.
    override var cameraSway: CGFloat { 0.25 }
    /// Smoothed energy for the rocking, so loud/quiet changes swell in gently.
    private var swell: CGFloat = 0.6

    override var shots: [Shot] {
        [Shot(center: .zero, zoom: 1.6, follow: "ship-main", offset: CGPoint(x: 0, y: 420)),
         Shot(center: .zero, zoom: 2.4, follow: "ship-main", offset: CGPoint(x: 0, y: 780)),
         Shot(center: .zero, zoom: 1.9, follow: "ship-main", offset: CGPoint(x: 330, y: 330)),
         Shot(center: .zero, zoom: 1.9, follow: "ship-main", offset: CGPoint(x: -330, y: 330))]
    }

    override var burstWords: [String] { ["AHOY!", "FIRE!", "KABOOM!", "ALL HANDS!", "YARR!"] }

    override func build() {
        let deep = SIMD4<Float>.rgb(0.1, 0.2, 0.5), light = SIMD4<Float>.rgb(0.5, 0.45, 0.8)
        sky("ship", top: .rgb(0.45, 0.2, 0.6), bottom: .rgb(1, 0.6, 0.3), dot: .rgb(0.9, 0.3, 0.4))
        sun(at: CGPoint(x: 1500, y: 560), scale: 1.6, dip: 330)
        clouds(4, minY: 800, maxY: 1020)
        sea(height: 330, deep: deep, light: light)

        // Islands on the horizon (their feet hide behind the sea's edge).
        for (i, (x, scale)) in [(330.0, 0.6), (1640.0, 0.5)].enumerated() {
            let shore = claim("shore-\(i)") { () -> SKSpriteNode in
                let s = SKSpriteNode(texture: ComicArt.shore(i), size: ComicArt.shoreSize)
                s.anchorPoint = CGPoint(x: 0.5, y: 0)
                return s
            }
            shore.position = CGPoint(x: x, y: 300)
            shore.setScale(scale)
            shore.zPosition = -55
        }

        ship = self.ship("ship-main")
        ship.position = CGPoint(x: 960, y: 40)
        ship.setScale(shipScale)
        ship.zPosition = 0
        // Water in front of the hull so the ship sits *in* the sea.
        sea("sea-front", height: 90, z: 50, deep: deep, light: light)

        // Detail: barrels on deck, a parrot in the crow's nest, sharks and the mermaid nearby.
        let r = rocker(of: ship)
        // The DJ's name on a banner lashed under the topsail's yard (rocks and sails with the ship)
        djSign(on: r, at: CGPoint(x: ComicArt.shipMastX - ComicArt.shipSize.width / 2, y: 536), width: 250, height: 84, style: .cloth, mount: .ropes(12), z: 0.2)
        if r.childNode(withName: "barrel") == nil {
            for (x, z) in [(-345.0, 3.0), (-300.0, 2.5), (335.0, 3.0)] {
                let b = SKSpriteNode(texture: ComicArt.barrel(), size: ComicArt.barrelSize)
                b.name = "barrel"
                b.anchorPoint = CGPoint(x: 0.5, y: 0)
                b.setScale(0.8)
                b.position = CGPoint(x: x, y: deckY - 4)
                b.zPosition = z
                r.addChild(b)
            }
            let parrot = Critters.perchedParrot(scale: 0.55)
            parrot.position = CGPoint(x: 52, y: 588)
            parrot.zPosition = 6
            r.addChild(parrot)
        }
        let fin0 = claim("fin-0") { Critters.sharkFin(from: 80, to: 1840, y: 60, scale: 0.8) }
        fin0.position.y = 60
        fin0.zPosition = 55
        let mermaid = claim("mermaid-rock") { Critters.mermaidOnRock(scale: 0.6, hair: 0) }
        mermaid.position = CGPoint(x: 1730, y: 20)
        mermaid.setScale(0.6)
        mermaid.zPosition = 56
        let lion = claim("sealion") { Critters.seaLion(scale: 0.55) { [weak self] p, parent in self?.oink(at: p, in: parent) } }
        lion.position = CGPoint(x: 170, y: 22)
        lion.setScale(0.55)
        lion.zPosition = 56
        seaLion = lion
        _ = fx

        // Deck antics: fishing over the rail, duels, toasts, shoulder rides.
        let antics = Antics(scene: self, xRange: -290...290, kinds: [.fish, .duel, .toast, .carry, .chase]) { [deckY] _, _ in deckY }
        antics.fishingSpots = [
            Antics.FishingSpot(point: CGPoint(x: -322, y: deckY), facing: -1, depth: 175),
            Antics.FishingSpot(point: CGPoint(x: 318, y: deckY), facing: 1, depth: 175),
        ]
        antics.busyShare = 0.45
        antics.chance = 0.7
        antics.onFinish = { [weak self] p in self?.backToSpot(p) }
        self.antics = antics
    }

    private func backToSpot(_ p: PirateNode) {
        guard let i = pirates.firstIndex(where: { $0 === p }) else { return }
        let target = spot(i, total: pirates.count).0
        p.run(SKAction.wait(forDuration: p.isJumping ? 0.7 : 0)) { [weak p] in
            p?.jump(to: target, height: 50, duration: 0.45)
        }
    }

    private func oink(at point: CGPoint, in parent: SKNode) {
        pop(["OINK!", "OINK OINK!", "ORF!"].randomElement()!, at: point, in: parent, scale: 0.65, color: .systemPink)
    }

    /// Spot in ship coordinates. One lookout in the crow's nest, everyone else across the deck.
    private func spot(_ index: Int, total: Int) -> (CGPoint, CGFloat) {
        if index == 0 && total > 3 { return (CGPoint(x: 0, y: 568), 0.42) }
        let deckCount = total > 3 ? total - 1 : total
        let i = total > 3 ? index - 1 : index
        let crowd = max(0.35, min(1, 7 / CGFloat(deckCount)))
        return (spots(count: deckCount, from: -300, to: 300, y: deckY)[i], 0.62 * crowd)
    }

    override func place(_ pirate: PirateNode, index: Int, total: Int) {
        let (pt, worldScale) = spot(index, total: total)
        pirate.position = pt
        pirate.setScale(worldScale / shipScale)
        pirate.zPosition = 5 + CGFloat(index % 3)
        rocker(of: ship).addChild(pirate)
    }

    override func rosterDidChange() {
        for (i, p) in pirates.enumerated() where !p.isJumping && !p.isBusy {
            p.jump(to: spot(i, total: pirates.count).0, height: 60, duration: 0.4)
        }
    }

    override func tick(dt: CGFloat) {
        animateSun(dt: dt)
        // The ship sails left and right across the frame (one sweep per 16 bars), turning at the ends.
        if !isMoving(ship) {
            let phase = beat / 64 * 2 * .pi
            let targetX = 960 + 330 * CGFloat(sin(phase))
            ship.position.x += (targetX - ship.position.x) * min(1, dt * 2)
            let heading: CGFloat = cos(phase) >= 0 ? 1 : -1
            ship.xScale += (heading * shipScale - ship.xScale) * min(1, dt * 3)
        }
        // The banner turns with the ship but its letters never read backwards.
        rocker(of: ship).childNode(withName: Self.djSignName)?.xScale = ship.xScale < 0 ? -1 : 1
        antics?.tick(dt: dt)
        let r = rocker(of: ship)
        // Long, smooth swells only (no kick jolts): a roll over four beats, a heave over two, a soft dip per beat.
        swell += (0.5 + CGFloat(music.energy) - swell) * min(1, dt * 0.5)
        let b = CGFloat(beat), e = swell
        let dip = 0.5 + 0.5 * cos(2 * .pi * (b - floor(b)))
        r.zRotation = 0.03 * e * sin(b * .pi * 0.5)
        r.position.y = -4 * e * dip + 7 * e * sin(b * .pi)
        r.position.x = 8 * sin(b * .pi * 0.125)
        if let flag = r.childNode(withName: "flag") {
            flag.yScale = 1 + 0.12 * sin(CGFloat(beat) * .pi * 2)
            flag.zRotation = -0.08 + 0.06 * sin(CGFloat(beat) * .pi)
        }
    }

    override func handle(_ event: VisEvent) {
        switch event {
        case .beat:
            antics?.beat()
        case .bar(let index):
            if music.energy > 0.55 { fireCannon() }
            let deck = pirates.enumerated().filter { $0.offset > 0 || pirates.count <= 3 }.map(\.element)
                .filter { $0.parent != nil && !$0.isJumping && !$0.isBusy && !$0.isMidAction }
            antics?.bar(pool: deck, all: pirates)
            spawnLife(bar: index)
            if music.vibe == .drop, index % 2 == 0 {
                // Group choreography during drops: the whole crew does the same move.
                var next = PirateNode.Move.classic.filter { $0 != groupMove }
                next.shuffle()
                groupMove = next[0]
                for p in pirates where !p.isBusy { p.want(next[0]) }
            } else if music.vibe != .drop, index % 4 == 0 {
                groupMove = nil
                for p in pirates where !p.isBusy { p.randomizeMove() }
            }
        case .drop:
            // The kraken says hello.
            for (dx, flip) in [(-640.0, false), (-460.0, true), (520.0, false), (700.0, true)] {
                let t = Critters.tentacle(at: CGPoint(x: ship.position.x + dx, y: 70), scale: .random(in: 0.6...0.85), flipped: flip)
                t.zPosition = 52
                fx.addChild(t)
            }
            for p in pirates where !p.isJumping && !p.isBusy {
                p.jump(to: p.position, height: 150, duration: 2 * 60 / music.bpm, spin: true)
            }
            if let seaLion { Critters.seaLionFlip(seaLion) }
            jumpShark()
        default:
            break
        }
    }

    /// A shark leaps out of the water in front of the ship.
    private func jumpShark() {
        let fromLeft = Bool.random()
        let shark = Critters.jumpingShark(from: CGPoint(x: fromLeft ? .random(in: 100...700) : .random(in: 1220...1820), y: 60),
                                          distance: fromLeft ? 420 : -420, height: 300, scale: 0.75)
        shark.zPosition = 53
        fx.addChild(shark)
    }

    private func spawnLife(bar index: Int) {
        if Double.random(in: 0...1) < 0.25 { jumpShark() }
        if Double.random(in: 0...1) < 0.35 {
            let gull = Critters.flyer(.seagull, y: .random(in: 800...1020), leftToRight: Bool.random(), scale: .random(in: 0.6...1), duration: .random(in: 7...10))
            gull.zPosition = -85
            fx.addChild(gull)
        }
        if index % 16 == 7 {
            let serpent = Critters.seaSerpent(y: 230, leftToRight: Bool.random(), scale: 0.5, duration: 13)
            serpent.zPosition = -45
            fx.addChild(serpent)
        }
        if index % 16 == 12 {
            let phoenix = Critters.phoenix(y: .random(in: 820...960), leftToRight: Bool.random(), scale: 0.7, duration: 8)
            phoenix.zPosition = -84
            fx.addChild(phoenix)
        }
        if Double.random(in: 0...1) < 0.2 { shootingStar(minY: 800) }
        if index % 8 == 1 {
            let whale = Critters.whale(at: CGPoint(x: Bool.random() ? 260 : 1660, y: 210), scale: 0.45, facingRight: Bool.random())
            whale.zPosition = -45
            fx.addChild(whale)
        }
    }

    private func fireCannon() {
        let port = [200.0, 320, 440, 560].randomElement()!
        puff(at: CGPoint(x: port - ComicArt.shipSize.width / 2, y: 120), in: rocker(of: ship), scale: 1.4 / shipScale)
    }
}
