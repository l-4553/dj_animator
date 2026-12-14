import DJAnimatorCore
import SpriteKit

/// Night at the fortress: pirates climb the walls (and ladders) on the beat, party on top and jump off.
/// Now and then the gate swings open on a heap of gold and everyone rushes for it, until one of them
/// slams it shut again. The forest around has fog, campfires, horses, and sometimes the forest troll.
final class CastleScene: ActScene {
    private let castleOrigin = CGPoint(x: 960, y: 80)
    private let castleScale: CGFloat = 0.95
    private let groundY: CGFloat = 80

    private enum Task: Int { case toWall, climbing, partying, falling, rushing, closing }

    private func world(_ tx: CGFloat, _ ty: CGFloat) -> CGPoint {
        CGPoint(x: castleOrigin.x + (tx - ComicArt.castleSize.width / 2) * castleScale,
                y: castleOrigin.y + ty * castleScale)
    }

    override var capacity: Int { 26 }

    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 330, y: 600), zoom: 1.9),
         Shot(center: CGPoint(x: 1590, y: 600), zoom: 1.9),
         Shot(center: CGPoint(x: 960, y: 300), zoom: 1.7),
         Shot(center: CGPoint(x: 960, y: 560), zoom: 1.5),
         Shot(center: CGPoint(x: 1500, y: 860), zoom: 1.8),
         Shot(center: CGPoint(x: 300, y: 250), zoom: 1.9)]
    }

    override var burstWords: [String] { ["POW!", "CHARGE!", "ZAP!", "CLANG!", "FIRE!"] }

    private var knights: [Critter] = []
    private var watchers: [Critter] = []
    private var horses: [Critter] = []
    private var doors: [SKSpriteNode] = []
    private var antics: Antics?
    /// Gate state: nil = shut; otherwise when it opened.
    private var gateOpenedAt: TimeInterval?
    private var trollOut = false
    /// Debug: DJANIMATOR_TROLL=1 sends the forest troll out every four bars.
    private static let debugTroll = ProcessInfo.processInfo.environment["DJANIMATOR_TROLL"] != nil

    override func build() {
        sky("castle", top: .rgb(0.12, 0.05, 0.3), bottom: .rgb(0.65, 0.2, 0.55), dot: .rgb(0.05, 0.02, 0.15))
        moon(at: CGPoint(x: 1660, y: 900), scale: 1)
        clouds(4, minY: 820, maxY: 1020, tint: NSColor(srgbRed: 0.45, green: 0.35, blue: 0.7, alpha: 1))

        let ground = claim("ground") { () -> SKShapeNode in
            let g = SKShapeNode(rect: CGRect(x: -50, y: -50, width: Stage.canvas.width + 100, height: 190))
            g.fillColor = NSColor(srgbRed: 0.2, green: 0.45, blue: 0.25, alpha: 1)
            g.strokeColor = .black
            g.lineWidth = 8
            return g
        }
        ground.position = .zero
        ground.zPosition = -20

        let castle = claim("castle") { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.castle(), size: ComicArt.castleSize)
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            return s
        }
        castle.position = castleOrigin
        castle.setScale(castleScale)
        castle.zPosition = -10

        // The gate: gold behind two door wings.
        let gate = ComicArt.castleGate
        let hoard = claim("hoard") { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.gateHoard(), size: gate.size)
            s.anchorPoint = .zero
            return s
        }
        hoard.position = world(gate.minX, gate.minY)
        hoard.setScale(castleScale)
        hoard.zPosition = -9.9
        doors = [(0, gate.minX, 1.0), (1, gate.maxX, -1.0)].map { i, x, side in
            let d = claim("door-\(i)") { () -> SKSpriteNode in
                let s = SKSpriteNode(texture: ComicArt.door(), size: ComicArt.doorSize)
                s.anchorPoint = .zero
                return s
            }
            d.position = world(x, gate.minY - 1)
            d.yScale = castleScale
            d.xScale = side * castleScale
            d.zPosition = -9.8
            d.userData = ["side": side]
            return d
        }

        // Detail: stars, torches on the walls, ladders, knights on patrol.
        var rng = SplitMix64(seed: 42)
        for i in 0..<34 {
            let star = claim("star-\(i)") { Critters.twinklingStar(scale: 0.5 + CGFloat(rng.next() % 60) / 100) }
            star.position = CGPoint(x: CGFloat(rng.next() % 1920), y: 640 + CGFloat(rng.next() % 420))
            star.zPosition = -96
        }
        for (i, (tx, ty)) in [(60.0, 520.0), (160.0, 520.0), (940.0, 520.0), (1040.0, 520.0), (515.0, 300.0), (585.0, 300.0)].enumerated() {
            let torch = claim("torch-\(i)") { Critters.torch(scale: 0.9) }
            torch.position = world(tx, ty)
            torch.zPosition = -9
        }
        for (i, col) in ComicArt.castleLadders.enumerated() {
            let ladder = claim("ladder-\(i)") { () -> SKSpriteNode in
                let s = SKSpriteNode(texture: ComicArt.ladder(), size: ComicArt.ladderSize)
                s.anchorPoint = CGPoint(x: 0.5, y: 0)
                return s
            }
            let x = ComicArt.castleClimbXs[col]
            ladder.position = CGPoint(x: world(x, 0).x, y: groundY - 4)
            ladder.yScale = (world(0, ComicArt.castleTopY[col]).y + 30 - groundY) / ComicArt.ladderSize.height
            ladder.xScale = 0.95
            ladder.zRotation = i % 2 == 0 ? -0.04 : 0.04
            ladder.zPosition = -9.6
        }
        // Folks watching out of the windows (they may wear crew faces too, see Stage).
        watchers = ComicArt.castleWindows.enumerated().map { i, w in
            let watcher = claim("watcher-\(i)") { Critters.windowWatcher(kind: i, window: ComicArt.castleWindowSize) }
            watcher.position = world(w.x, w.y)
            watcher.setScale(castleScale)
            watcher.zPosition = -9.7
            return watcher
        }
        // Forest: a back row beside the castle, a couple of big ones up front at the edges.
        let trees: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [ // x, scale, baseY, z
            (110, 0.7, 128, -12), (290, 0.6, 132, -12.5), (420, 0.55, 136, -11), (1500, 0.55, 136, -11),
            (1640, 0.65, 130, -12.5), (1800, 0.72, 126, -12), (40, 1.05, 30, 46), (1890, 1.1, 30, 46),
        ]
        for (i, t) in trees.enumerated() {
            let tree = claim("tree-\(i)") { () -> SKSpriteNode in
                let s = SKSpriteNode(texture: ComicArt.tree(i % 3 == 1 ? 1 : 0), size: ComicArt.treeSize)
                s.anchorPoint = CGPoint(x: 0.5, y: 0)
                return s
            }
            tree.position = CGPoint(x: t.0, y: t.2)
            tree.xScale = (i % 2 == 0 ? 1 : -1) * t.1
            tree.yScale = t.1
            tree.zPosition = t.3
        }
        // Fog drifting through the forest: a band behind the castle's feet and a thin one up front.
        for (i, (y, z, alpha, scale)) in [(150.0, -10.9, 0.7, 1.4), (110.0, -10.9, 0.6, 1.1), (30.0, 47.0, 0.4, 1.3), (70.0, 9.0, 0.35, 1.1)].enumerated() {
            let fog = claim("fog-\(i)") { Critters.fogBank(minX: 0, maxX: Stage.canvas.width, alpha: alpha, speed: .random(in: 14...30)) }
            if fog.userData == nil {
                fog.userData = ["init": true]
                fog.position.x = CGFloat(i) * 520 + 200
            }
            fog.position.y = y
            fog.setScale(scale)
            fog.zPosition = z
        }
        // Campfires at the forest edge.
        let fires = [(240.0, true), (1690.0, false)].enumerated().map { i, f in
            let fire = claim("campfire-forest-\(i)") { Critters.campfire(scale: 0.6, lit: f.1) }
            fire.position = CGPoint(x: f.0, y: 66)
            fire.setScale(0.6)
            fire.zPosition = 30
            return fire
        }
        // Horses grazing and trotting on the meadow.
        horses = [(60.0, 430.0, 0), (1480.0, 1860.0, 1)].enumerated().map { i, h in
            let horse = claim("horse-\(i)") { Critters.horse(kind: h.2, minX: h.0, maxX: h.1, y: 40, scale: 0.55) }
            horse.position.y = 40
            horse.zPosition = 42
            return horse
        }

        // Pennants waving on the towers.
        for (i, x) in ComicArt.castleFlagXs.enumerated() {
            let pennant = claim("pennant-\(i)") { () -> SKSpriteNode in
                let p = SKSpriteNode(texture: ComicArt.pennant(), size: ComicArt.pennantSize)
                p.anchorPoint = CGPoint(x: 0.02, y: 0.9)
                p.addChild(Critters.waving(p, amplitude: 0.22, speed: 8))
                return p
            }
            pennant.position = world(x, ComicArt.castleFlagTopY)
            pennant.setScale(castleScale * 1.1)
            pennant.zPosition = -9.5
        }
        // Knights patrol *behind* the battlements: only helmets, shields and swords peek over.
        let wallFeet = world(0, 455).y, towerFeet = world(0, 618).y
        let patrols: [(CGFloat, CGFloat, CGFloat)] = [
            (world(230, 0).x, world(560, 0).x, wallFeet),
            (world(540, 0).x, world(870, 0).x, wallFeet),
            (world(40, 0).x, world(180, 0).x, towerFeet),
            (world(920, 0).x, world(1060, 0).x, towerFeet),
        ]
        knights = patrols.enumerated().map { i, patrol in
            let k = claim("knight-\(i)") { Critters.knight(minX: patrol.0, maxX: patrol.1, y: patrol.2, scale: 0.55, plume: i) }
            k.position.y = patrol.2
            k.zPosition = -10.5
            return k
        }
        _ = fx

        let antics = Antics(scene: self, xRange: 90...1830, kinds: [.chase, .carry, .duel, .toast, .climb, .lightFire, .dig]) { [groundY] _, _ in groundY }
        antics.trees = [
            Antics.Tree(x: 110, baseY: 112, topY: 300, z: -12), Antics.Tree(x: 1640, baseY: 112, topY: 290, z: -12.5),
            Antics.Tree(x: 1800, baseY: 110, topY: 310, z: -12),
        ]
        antics.fires = fires
        antics.busyShare = 0.35
        antics.chance = 0.5
        antics.onFinish = { [weak self] p in self?.sendToWall(p) }
        self.antics = antics
    }

    override func place(_ pirate: PirateNode, index: Int, total: Int) {
        pirate.setScale(0.42)
        pirate.zPosition = 10 + CGFloat(index)
        pirate.userData = nil
        content.addChild(pirate)
        // Start everyone at different stages so the scene is busy right away.
        let col = index % ComicArt.castleClimbXs.count
        let base = world(ComicArt.castleClimbXs[col], 0)
        let top = world(ComicArt.castleClimbXs[col], ComicArt.castleTopY[col])
        pirate.taskValue = CGFloat(col)
        switch index % 3 {
        case 0:
            pirate.position = CGPoint(x: base.x, y: groundY + (top.y - groundY) * .random(in: 0.1...0.8))
            pirate.task = Task.climbing.rawValue
        case 1:
            pirate.position = CGPoint(x: freeTopX(col: col, for: pirate), y: top.y)
            pirate.task = Task.partying.rawValue
        default:
            pirate.position = CGPoint(x: .random(in: 100...1820), y: groundY)
            pirate.task = Task.toWall.rawValue
        }
    }

    /// Picks the climbing column with the fewest climbers, so nobody climbs on top of someone else.
    private func sendToWall(_ p: PirateNode) {
        let counts = ComicArt.castleClimbXs.indices.map { col in
            pirates.filter { $0 !== p && Int($0.taskValue) == col && ($0.task == Task.toWall.rawValue || $0.task == Task.climbing.rawValue) }.count
        }
        let least = counts.min() ?? 0
        let col = counts.indices.filter { counts[$0] == least }.randomElement() ?? 0
        p.taskValue = CGFloat(col)
        p.task = Task.toWall.rawValue
        p.walkSpeed = 140 + 100 * CGFloat(music.energy)
        p.walkTarget = CGPoint(x: world(ComicArt.castleClimbXs[col], 0).x + .random(in: -12...12), y: groundY)
        p.onArrive = { [weak p] in p?.task = Task.climbing.rawValue }
        p.userData = nil
    }

    /// A spot on the platform above `col` where nobody stands yet.
    private func freeTopX(col: Int, for p: PirateNode) -> CGFloat {
        let x = ComicArt.castleClimbXs[col]
        let range = ComicArt.castlePlatforms.first { $0.0.contains(x) }?.0 ?? (x - 40)...(x + 40)
        let lo = world(range.lowerBound, 0).x, hi = world(range.upperBound, 0).x
        let others = pirates.filter { $0 !== p && $0.task == Task.partying.rawValue }.map { $0.walkTarget?.x ?? $0.position.x }
        let candidates = (0..<10).map { _ in CGFloat.random(in: lo...hi) }
        return candidates.max { a, b in
            (others.map { abs($0 - a) }.min() ?? .infinity) < (others.map { abs($0 - b) }.min() ?? .infinity)
        } ?? x
    }

    /// Climbers passing a window usually get a frying pan from whoever lives there and fall off.
    private func checkWindows(_ p: PirateNode) {
        guard p.userData?["window"] == nil else { return }
        let col = Int(p.taskValue)
        let x = ComicArt.castleClimbXs[col]
        guard let i = ComicArt.castleWindows.firstIndex(where: { abs($0.x - x) < 30 }), i < watchers.count else { return }
        let bottom = world(0, ComicArt.castleWindows[i].y).y
        guard p.position.y + 70 >= bottom else { return }
        p.userData = ["window": true]
        guard Double.random(in: 0...1) < 0.75 else { return }
        let side: CGFloat = p.position.x < world(ComicArt.castleWindows[i].x, 0).x ? -1 : 1
        Critters.strike(watchers[i], side: side)
        p.task = Task.falling.rawValue
        let landing = CGPoint(x: min(1850, max(70, p.position.x + side * .random(in: 140...260))), y: groundY)
        p.run(SKAction.wait(forDuration: 0.2)) { [weak self, weak p] in
            guard let self, let p else { return }
            p.jump(to: landing, height: 60, duration: 0.9, spin: true) { [weak self, weak p] in
                guard let self, let p, let parent = p.parent else { return }
                self.puff(at: p.position, in: parent, scale: 0.6)
                self.sendToWall(p)
            }
        }
    }

    private func jumpOff(_ p: PirateNode, spin: Bool, to x: CGFloat? = nil, then: ((PirateNode) -> Void)? = nil) {
        p.task = Task.falling.rawValue
        let dir: CGFloat = p.position.x < 960 ? -1 : 1
        let landing = CGPoint(x: x ?? min(1850, max(70, p.position.x + dir * .random(in: 180...380))), y: groundY)
        p.jump(to: landing, height: 160, duration: 1.1, spin: spin) { [weak self, weak p] in
            guard let self, let p, p.parent != nil else { return }
            self.puff(at: p.position, in: p.parent!, scale: 0.6)
            if let then { then(p) } else { self.sendToWall(p) }
        }
    }

    // MARK: - The gate

    private var gateX: CGFloat { world(ComicArt.castleGate.midX, 0).x }

    /// The doors swing open on the gold: everyone on the ground (and the partiers up top) rush for it.
    private func openGate() {
        guard gateOpenedAt == nil else { return }
        gateOpenedAt = CACurrentMediaTime()
        for d in doors {
            let side = d.userData?["side"] as? CGFloat ?? 1
            d.run(SKAction.scaleX(to: side * castleScale * 0.12, duration: 0.5))
        }
        pop("GOLD!", at: CGPoint(x: gateX, y: world(0, 260).y), in: content, scale: 1.2, color: Palette.gold)
        for p in pirates where p.parent === content && !p.isBusy {
            switch Task(rawValue: p.task) {
            case .toWall, .rushing:
                rush(p)
            case .partying where !p.isJumping:
                jumpOff(p, spin: false, to: gateX + .random(in: -260...260)) { [weak self] p in self?.rush(p) }
            default:
                break
            }
        }
    }

    private typealias Palette = ComicArt.Palette

    private func rush(_ p: PirateNode) {
        guard gateOpenedAt != nil else { sendToWall(p); return }
        p.task = Task.rushing.rawValue
        p.walkSpeed = 300 + 120 * CGFloat(music.energy)
        p.walkTarget = CGPoint(x: gateX + .random(in: -50...50), y: groundY)
        p.onArrive = { [weak self, weak p] in
            guard let self, let p else { return }
            if self.gateOpenedAt != nil { self.closeGate(by: p) } else { self.sendToWall(p) }
        }
    }

    /// The first one there slams the doors shut (keeping the gold for later); the rest are left grumbling.
    private func closeGate(by closer: PirateNode) {
        guard gateOpenedAt != nil else { return }
        gateOpenedAt = nil
        closer.task = Task.closing.rawValue
        closer.pose = .push
        closer.facing = 1
        for d in doors {
            let side = d.userData?["side"] as? CGFloat ?? 1
            d.run(SKAction.sequence([SKAction.wait(forDuration: 0.15), SKAction.scaleX(to: side * castleScale, duration: 0.25)]))
        }
        run(after: 0.42) { [weak self] in
            guard let self else { return }
            self.pop("SLAM!", at: CGPoint(x: self.gateX, y: self.world(0, 200).y), in: self.content, scale: 1, color: .systemOrange)
            self.puff(at: CGPoint(x: self.gateX, y: self.groundY + 20), in: self.content, scale: 0.8)
        }
        for p in pirates where p !== closer && p.task == Task.rushing.rawValue {
            p.walkTarget = nil
            p.onArrive = nil
            p.task = Task.falling.rawValue
            let back = p.position.x + (p.position.x < gateX ? -1 : 1) * .random(in: 60...160)
            p.jump(to: CGPoint(x: min(1850, max(70, back)), y: groundY), height: 50, duration: 0.5) { [weak self, weak p] in
                guard let p else { return }
                self?.sendToWall(p)
            }
        }
        run(after: Double(4 * 60 / max(60, music.bpm))) { [weak self, weak closer] in
            guard let self, let closer, closer.task == Task.closing.rawValue else { return }
            closer.pose = .dance
            closer.move = .armsUp
            self.sendToWall(closer)
        }
    }

    private func run(after delay: TimeInterval, _ block: @escaping () -> Void) {
        content.run(SKAction.sequence([SKAction.wait(forDuration: delay), SKAction.run(block)]))
    }

    // MARK: - Life

    /// The forest troll stomps out of the forest; pirates near him run for it.
    private func troll() {
        guard !trollOut else { return }
        trollOut = true
        let fromLeft = Bool.random()
        let g = Critters.troll(fromLeft: fromLeft, groundY: 24, scale: 0.85) { [weak self] mouth in
            guard let self else { return }
            self.pop("ROAAAR!", at: mouth, in: self.fx, scale: 1.3, color: .systemOrange)
            for p in self.pirates where p.parent === self.content && !p.isBusy && !p.isJumping
                && (p.task == Task.toWall.rawValue || p.task == Task.rushing.rawValue)
                && abs(p.position.x - mouth.x) < 700 {
                p.walkSpeed = 460
                p.walkTarget = CGPoint(x: fromLeft ? .random(in: 1200...1800) : .random(in: 120...700), y: self.groundY)
                p.onArrive = { [weak self, weak p] in if let p { self?.sendToWall(p) } }
                p.jump(to: p.position, height: 50, duration: 0.3)
            }
            self.horses.forEach { Critters.rear($0) { [weak self] pt in self?.neigh(at: pt) } }
        }
        g.zPosition = 45.5
        fx.addChild(g)
        run(after: 9) { [weak self] in self?.trollOut = false }
    }

    private func neigh(at point: CGPoint) {
        pop("NEIGH!", at: point, in: content, scale: 0.6, color: .white)
    }

    private func spawnLife(bar index: Int) {
        if Double.random(in: 0...1) < 0.45 {
            let bat = Critters.flyer(.bat, y: .random(in: 600...980), leftToRight: Bool.random(), scale: .random(in: 0.5...0.9), duration: .random(in: 5...8))
            bat.zPosition = -85
            fx.addChild(bat)
        }
        if Double.random(in: 0...1) < 0.35 { shootingStar(minY: 720) }
        if index % 8 == 6 {
            let dragon = Critters.dragon(y: .random(in: 820...940), leftToRight: Bool.random(), scale: 0.5, duration: 9, breathe: Bool.random()) { [weak self] p, parent, dir, z in
                self?.firePuff(at: p, in: parent, direction: dir, z: z)
            }
            dragon.zPosition = -85
            fx.addChild(dragon)
        }
        if index % 16 == 10 {
            let phoenix = Critters.phoenix(y: .random(in: 760...900), leftToRight: Bool.random(), scale: 0.6, duration: 8)
            phoenix.zPosition = -84
            fx.addChild(phoenix)
        }
        if index % 16 == 4 { openGate() }
        if index % 16 == 12 || (Self.debugTroll && index % 4 == 1) { troll() }
        if index % 8 == 1, Bool.random(), let horse = horses.randomElement() {
            Critters.rear(horse) { [weak self] pt in self?.neigh(at: pt) }
        }
    }

    override func tick(dt: CGFloat) {
        animateMoon()
        antics?.tick(dt: dt)
        // Climbing speed follows the tempo: one "step" per beat (quicker on a ladder).
        let speed = 28 * CGFloat(music.bpm / 60) * (0.5 + CGFloat(music.energy))
        for p in pirates where !p.isJumping && p.parent === content && !p.isBusy {
            switch Task(rawValue: p.task) {
            case .toWall where p.walkTarget == nil:
                if gateOpenedAt != nil { rush(p) } else { sendToWall(p) }
            case .climbing:
                p.pose = .climb
                let col = Int(p.taskValue)
                let topY = world(0, ComicArt.castleTopY[col]).y
                p.position.y += speed * dt * (ComicArt.castleLadders.contains(col) ? 1.5 : 1)
                checkWindows(p)
                if p.task != Task.climbing.rawValue { continue }
                if p.position.y >= topY {
                    p.position.y = topY
                    p.pose = .dance
                    p.task = Task.partying.rawValue
                    p.randomizeMove()
                    // Spread out along the top instead of piling up where the column ends.
                    p.walkSpeed = 140
                    p.walkTarget = CGPoint(x: freeTopX(col: col, for: p), y: topY)
                }
            case .closing:
                p.pose = .push
            default:
                break
            }
        }
        // Don't keep the gate open forever if nobody makes it.
        if let opened = gateOpenedAt, CACurrentMediaTime() - opened > 10,
           let p = pirates.first(where: { $0.task == Task.rushing.rawValue }) {
            closeGate(by: p)
        }
    }

    override func handle(_ event: VisEvent) {
        switch event {
        case .beat:
            antics?.beat()
        case .bar(let index):
            spawnLife(bar: index)
            let walkers = pirates.filter { $0.task == Task.toWall.rawValue && $0.parent === content && !$0.isJumping && $0.walkTarget != nil }
            if gateOpenedAt == nil { antics?.bar(pool: walkers, all: pirates) }
            // Some partiers leap off each bar; more when the energy is high.
            for p in pirates where p.task == Task.partying.rawValue && !p.isJumping && !p.isBusy && !p.isMidAction {
                if Double.random(in: 0...1) < 0.15 + Double(music.energy) * 0.3 { jumpOff(p, spin: Bool.random()) }
            }
        case .drop:
            for p in pirates where p.task == Task.partying.rawValue && !p.isJumping && !p.isBusy && !p.isMidAction { jumpOff(p, spin: true) }
            knights.forEach(Critters.knockOver)
            horses.forEach { Critters.rear($0) { [weak self] pt in self?.neigh(at: pt) } }
            for _ in 0..<3 { shootingStar(minY: 760) }
            // A dragon swoops past the walls breathing fire.
            let dragon = Critters.dragon(y: 640, leftToRight: Bool.random(), scale: 0.75, duration: 4.5, breathe: true) { [weak self] p, parent, dir, z in
                self?.firePuff(at: p, in: parent, direction: dir, z: z)
            }
            dragon.zPosition = 60
            fx.addChild(dragon)
        default:
            break
        }
    }
}
