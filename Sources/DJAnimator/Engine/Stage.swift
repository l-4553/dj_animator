import DJAnimatorCore
import SpriteKit

/// What the stage needs from the app.
struct SceneContext {
    let music: () -> MusicState
    let roster: PirateRoster
}

/// The one persistent SpriteKit scene. Act scenes are "sets" built on it from named
/// elements; switching sets never moves the whole frame:
/// - elements the next set also claims stay and glide to their new spot,
/// - elements it doesn't claim move out toward the nearest edge and fade,
/// - new elements move in from the nearest edge and fade in,
/// - pirates are shared and jump to their new spots.
///
/// Each set has a pirate `capacity`. When the folder has more faces than that, the extras wait on a
/// bench offstage and rotate in every few bars (the longest-on-stage pirates jump out, the longest-waiting jump in).
final class Stage: SKScene {
    enum Style { case instant, smooth, drop }

    static let canvas = CGSize(width: 1920, height: 1080)

    let context: SceneContext
    /// The world (everything the camera films). An effect node so the drop punch can blur it; its effects are
    /// off the rest of the time (then it draws like a plain node). Not the scene's own filter: that breaks
    /// with a camera (black frame).
    let content = SKEffectNode()
    private(set) var current: ActScene?
    /// Pirates on stage, in slot order (what the current set works with).
    private(set) var pirates: [PirateNode] = []
    /// Everyone in the roster, on stage or benched, in roster order.
    private var crew: [PirateNode] = []
    /// Pirates whose face was removed, on their way off screen.
    private var leaving: [PirateNode] = []
    /// Rotate benched pirates in every this many bars.
    private let rotateEveryBars = 4
    private(set) var music = MusicState()
    /// Continuous beat position for this frame.
    private(set) var beat: Double = 0
    /// Off-beat switch (<): every beat-driven effect runs half a beat later.
    var offBeat = true
    private var elements: [String: SKNode] = [:]
    private var claimed: Set<String> = []
    private var lastTime: TimeInterval = 0
    private var rosterToken: UUID?
    private var burstShader: SKShader?
    private var burstAlpha: Float = 0

    /// Slow, eased camera shots plus a gentle beat-synced sway whose strength follows the music
    /// (see `updateCamera`): the current set's `shots`, switched every few bars.
    let cam = SKCameraNode()
    /// Tints the sky in a soundboard pad's color while its sound plays.
    private let skyTint = SKSpriteNode(color: .clear, size: .zero)
    /// Curtain and drop mode, in screen space.
    let show = StageShow(size: Stage.canvas)
    /// The DJ's name (the curtain title), billed on the stages, booths and banners of the sets. Changing it
    /// repaints every sign that is up right now.
    var djName = "" {
        didSet {
            guard djName != oldValue else { return }
            content.enumerateChildNodes(withName: "//\(ActScene.djSignName)") { node, _ in ActScene.repaint(node, name: self.djName) }
        }
    }
    private var shot = Shot.wide
    private var camCenter = CGPoint(x: Stage.canvas.width / 2, y: Stage.canvas.height / 2)
    private var camZoom: CGFloat = 1
    /// Camera jolt from soundboard effects (cannon, screams, …): 0…1+, fades out by itself.
    var jolt: CGFloat = 0
    private let shotEveryBars = 4
    /// Smoothed drive for the camera sway (0 = still, 1 = full), so it never jumps.
    private var shake: CGFloat = 0
    /// The camera never shows the very edge of the canvas, leaving room for the sway.
    private let minZoom: CGFloat = 1.035
    /// What each crew member wears (set by the act; see `redress`).
    /// How sets change (per act).
    var transition = SceneTransition.slide
    var transitionFlyer: (Bool) -> Critter? = { _ in nil }
    var wardrobe: (PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool) = { _ in (.pirate, false) }
    /// Darkens the screen edges in sets with dim lighting (`ActScene.gloom`); lights sit above it.
    private let gloom = SKSpriteNode(texture: ComicArt.vignette(), size: Stage.canvas)
    private var gloomLevel: CGFloat = 0
    /// Scene changes dip through a dark color instead of sliding the scenery around (see `show`).
    private let veil = SKSpriteNode(color: .black, size: Stage.canvas)
    private static let veilColors: [NSColor] = [
        NSColor(srgbRed: 0.12, green: 0.02, blue: 0.2, alpha: 1), NSColor(srgbRed: 0.02, green: 0.05, blue: 0.2, alpha: 1),
        NSColor(srgbRed: 0.18, green: 0.02, blue: 0.06, alpha: 1), NSColor(srgbRed: 0.02, green: 0.12, blue: 0.12, alpha: 1), .black,
    ]

    init(context: SceneContext) {
        self.context = context
        super.init(size: Self.canvas)
        scaleMode = .aspectFill
        anchorPoint = .zero
        backgroundColor = .black
        content.shouldRasterize = false
        content.filter = zoomBlur
        content.shouldEnableEffects = false
        addChild(content)

        cam.position = camCenter
        addChild(cam)
        camera = cam

        let burst = SKSpriteNode(color: .white, size: size)
        burst.anchorPoint = .zero
        burst.position = CGPoint(x: -size.width / 2, y: -size.height / 2)
        burst.zPosition = -99
        let bs = Shaders.speedBurst(a: .rgb(1, 0.85, 0.2), b: .rgb(1, 0.4, 0.1), aspect: Float(size.width / size.height))
        burst.shader = bs
        burstShader = bs
        cam.addChild(burst)

        skyTint.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        skyTint.size = size
        skyTint.zPosition = -99.7 // above the skies (-100), below the drop burst (-99), sun and clouds
        skyTint.alpha = 0
        cam.addChild(skyTint)
        gloom.zPosition = 440 // over the set, under lights (475), bursts (450+) and the curtain
        gloom.alpha = 0
        cam.addChild(gloom)
        veil.zPosition = 445 // over the set and the gloom, under bursts and the curtain
        veil.alpha = 0
        cam.addChild(veil)
        cam.addChild(show)

        rosterToken = context.roster.observe { [weak self] in self?.syncRoster($0) }
        crew = context.roster.profiles.map(dress)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    deinit {
        if let rosterToken { context.roster.removeObserver(rosterToken) }
    }

    // MARK: - Elements

    /// Returns the element named `key`, creating it with `make` if this is its first appearance.
    /// The calling set then assigns its target position/scale/z directly on the node.
    func claim<T: SKNode>(_ key: String, _ make: () -> T) -> T {
        claimed.insert(key)
        if let existing = elements[key] as? T { return existing }
        let node = make()
        node.name = key
        content.addChild(node)
        elements[key] = node
        return node
    }

    func element(_ key: String) -> SKNode? { elements[key] }

    func elements(withPrefix prefix: String) -> [SKNode] {
        elements.filter { $0.key.hasPrefix(prefix) }.map(\.value)
    }

    /// True while the stage is gliding the node to its spot; sets should not move it meanwhile.
    func isMoving(_ node: SKNode) -> Bool { node.action(forKey: "stage") != nil }

    // MARK: - Switching sets

    func show(_ next: ActScene, style: Style) {
        curtainSwap += 1
        bubbleCurtain?.removeFromParent()
        bubbleCurtain = nil
        // Bubbles only between two sets the audience can see: behind the closed (or just opening) curtain the
        // set simply changes.
        if transition.isCurtain, show.curtain < 0.98 {
            swapSet(next, style: .instant)
            return
        }
        if transition.isCurtain, current != nil, style != .instant {
            // The old set plays on until the bubbles hide it; the new one is simply there when they've passed.
            let duration: TimeInterval = style == .drop ? 1.7 : 2.8, swap = curtainSwap
            let covered: () -> Void = { [weak self] in
                guard let self, self.curtainSwap == swap else { return }
                let began = CACurrentMediaTime()
                self.swapSet(next, style: .instant)
                if Self.logsFPS { NSLog("set built in %.0f ms", (CACurrentMediaTime() - began) * 1000) }
                self.switchEnds = CACurrentMediaTime() + duration * 0.5
            }
            let curtain: any SetCurtain = transition == .psy
                ? PsyCurtain(size: size, duration: duration, onCovered: covered)
                : BubbleCurtain(size: size, duration: duration, snow: transition == .snow, onCovered: covered)
            curtain.zPosition = 479 // over the set and its lights, under strobe and siren
            cam.addChild(curtain)
            bubbleCurtain = curtain
            switchEnds = CACurrentMediaTime() + duration + 0.3
            return
        }
        swapSet(next, style: style)
    }
    private var bubbleCurtain: (any SetCurtain)?
    /// Whether the audience can see the set (the show curtain is open).
    var curtainOpen: Bool { show.curtain >= 0.98 }

    /// Builds each set once, so all its art is drawn before the show instead of during the scene changes.
    func warmUp(_ sets: [ActScene]) {
        for s in sets { swapSet(s, style: .instant) }
        switch transition {
        case .psy: ComicArt.psyWarmUp()
        case .snow: _ = ComicArt.snowMass()
        default: _ = ComicArt.bubbleMass()
        }
        ComicArt.uploadAll()
    }
    /// Counts set changes, so one that was overtaken (the act changed meanwhile) doesn't happen any more.
    private var curtainSwap = 0

    private func swapSet(_ next: ActScene, style: Style) {
        struct Before { var position: CGPoint; var xScale: CGFloat; var yScale: CGFloat; var alpha: CGFloat }
        let animate = current != nil && style != .instant
        let dur: TimeInterval = style == .drop ? 0.6 : 1.4
        if animate {
            switch transition {
            case .fade:
                dipVeil(duration: dur, drop: style == .drop)
                flyAcross(duration: dur)
            case .slide: sweepClouds(duration: dur)
            case .bubbles, .snow, .psy: break // see `show`
            }
        }
        switchEnds = CACurrentMediaTime() + (animate ? dur + 0.3 : 0.3)

        var before: [String: Before] = [:]
        for (key, node) in elements {
            node.removeAction(forKey: "stage")
            before[key] = Before(position: node.position, xScale: node.xScale, yScale: node.yScale, alpha: node.alpha)
        }
        // Who's on stage next: keep the current cast first, then the longest-waiting bench pirates, up to capacity.
        let onStage = pirates
        let cast = Array((onStage + bench()).prefix(next.capacity))
        let dropped = onStage.filter { p in !cast.contains { $0 === p } }
        let pirateBefore: [ObjectIdentifier: (CGPoint, CGFloat)] = Dictionary(uniqueKeysWithValues: onStage.compactMap { p in
            guard let parent = p.parent else { return nil }
            return (ObjectIdentifier(p), (convert(p.position, from: parent), worldScale(of: parent) * abs(p.yScale)))
        })

        current?.stage = nil
        claimed = []
        next.stage = self
        current = next
        next.build()
        shot = .wide

        // Elements: stay + glide, leave, or enter.
        for (key, node) in elements {
            if !claimed.contains(key) {
                elements[key] = nil
                if animate { leave(node, key: key, duration: dur) } else { node.removeFromParent() }
            } else if let b = before[key], animate {
                glide(node, from: b.position, xScale: b.xScale, yScale: b.yScale, alpha: b.alpha, duration: dur)
            } else if animate {
                enter(node, key: key, duration: dur)
            }
        }

        // Pirates: the cast stays and jumps to the new set's spots; extras head to the bench.
        pirates = cast
        for p in dropped {
            if animate { exit(p, forget: false) } else { p.removeFromParent() }
        }
        for (i, p) in pirates.enumerated() {
            reset(p)
            p.removeFromParent()
            next.place(p, index: i, total: pirates.count)
            guard animate, let parent = p.parent else { continue }
            guard let (worldPos, worldS) = pirateBefore[ObjectIdentifier(p)] else {
                // Coming off the bench for this set.
                p.swappedAt = CACurrentMediaTime()
                enter(p, walk: false)
                continue
            }
            let target = p.position, targetScale = p.yScale
            p.position = parent.convert(worldPos, from: self)
            p.setScale(worldS / max(0.001, worldScale(of: parent)))
            let t = dur * 0.8 + Double(i % 6) * 0.07
            p.run(SKAction.scale(to: targetScale, duration: t))
            p.jump(to: target, height: style == .drop ? 120 : 220, duration: t) { [weak self, weak p] in
                guard let p else { return }
                self?.current?.pirateSettled(p)
            }
        }
    }

    private func glide(_ node: SKNode, from pos: CGPoint, xScale xs: CGFloat, yScale ys: CGFloat, alpha a: CGFloat, duration: TimeInterval) {
        let to = (node.position, node.xScale, node.yScale, node.alpha)
        node.position = pos
        node.xScale = xs
        node.yScale = ys
        node.alpha = a
        node.run(tween(node, to: to, duration: duration), withKey: "stage")
    }

    /// New scenery slides in from the nearest edge (fade transition: fades in where it stands, mostly while
    /// the veil is dark). The sky only fades.
    private func enter(_ node: SKNode, key: String, duration: TimeInterval) {
        if transition == .fade {
            let target = node.alpha
            node.alpha = 0
            node.run(SKAction.sequence([
                SKAction.wait(forDuration: duration * 0.3),
                SKAction.fadeAlpha(to: target, duration: duration * 0.5).withTiming(.easeInEaseOut),
            ]), withKey: "stage")
            return
        }
        let to = (node.position, node.xScale, node.yScale, node.alpha)
        if !key.hasPrefix("sky") {
            node.position = node.position + edgeDirection(node) * 1300
        }
        node.alpha = 0
        node.run(tween(node, to: to, duration: duration), withKey: "stage")
    }

    /// Old scenery slides out through the nearest edge (fade transition: fades out where it stands) and goes.
    private func leave(_ node: SKNode, key: String, duration: TimeInterval) {
        node.removeAllActions()
        if key.hasPrefix("sky") { node.zPosition -= 0.5 } // the incoming sky fades in on top
        let out: SKAction
        if transition == .fade {
            out = SKAction.fadeOut(withDuration: duration * 0.55).withTiming(.easeIn)
        } else {
            let target = key.hasPrefix("sky") ? node.position : node.position + edgeDirection(node) * 1300
            out = tween(node, to: (target, node.xScale, node.yScale, 0), duration: duration)
        }
        node.run(SKAction.sequence([out, SKAction.removeFromParent()]), withKey: "stage")
    }

    /// Slide transition: a wall of clouds with fog banks below rolls across the screen, in front of the
    /// sets while they swap. Every piece has its own size, see-through-ness and speed (some race past, some
    /// drift), so the wall tears apart as it goes.
    private func sweepClouds(duration: TimeInterval) {
        let w = size.width, h = size.height
        let dir: CGFloat = Bool.random() ? 1 : -1
        let time = max(0.9, duration) * 1.7
        func roll(_ node: SKSpriteNode, lead: CGFloat, z: CGFloat, pace: Double) {
            let half = abs(node.frame.width) / 2
            node.position.x = -dir * (w / 2 + half + lead)
            node.zPosition = z
            cam.addChild(node)
            let travel = w + 2 * half + lead + 200
            node.run(SKAction.sequence([
                SKAction.moveBy(x: dir * travel, y: .random(in: -60...60), duration: time * pace).withTiming(.easeInEaseOut),
                SKAction.removeFromParent(),
            ]))
        }
        // Fog first (behind), low and wide.
        for i in 0..<Int.random(in: 3...6) {
            let fog = SKSpriteNode(texture: ComicArt.fog(), size: ComicArt.fogSize)
            fog.xScale = .random(in: 1.4...4) * (Bool.random() ? 1 : -1)
            fog.yScale = .random(in: 1...3)
            fog.alpha = .random(in: 0.35...0.95)
            fog.position.y = -h / 2 + .random(in: 0...h * 0.75)
            roll(fog, lead: .random(in: 0...w * 0.5), z: 446 + CGFloat(i) * 0.01, pace: .random(in: 0.7...1.5))
        }
        // Clouds over the whole height: small fast wisps up to huge slow banks, staggered so the front is ragged.
        let rows = 7
        for i in 0..<Int.random(in: 10...16) {
            let cloud = SKSpriteNode(texture: ComicArt.cloud(), size: ComicArt.cloudSize)
            let big = CGFloat.random(in: 0...1)
            cloud.setScale(1.2 + 5 * big * big)
            if Bool.random() { cloud.xScale = -cloud.xScale }
            cloud.alpha = .random(in: 0.45...1)
            cloud.position.y = -h / 2 + h * (CGFloat(i % rows) + .random(in: 0.1...0.9)) / CGFloat(rows)
            // Bigger ones (closer) tend to race past, small ones drift, with plenty of randomness on top.
            let pace = Double(1.25 - 0.55 * big) * .random(in: 0.8...1.3)
            roll(cloud, lead: .random(in: 0...w * 0.6), z: 447 + CGFloat(i) * 0.01, pace: pace)
        }
    }

    /// Fade transition: the act's flyer swoops across the screen in front of everything (over the veil),
    /// passing the middle right when the veil is darkest.
    private func flyAcross(duration: TimeInterval) {
        let ltr = Bool.random()
        guard let c = transitionFlyer(ltr) else { return }
        c.accent = 0 // steady, no beat rush
        let w = size.width, h = size.height
        let half = c.calculateAccumulatedFrame().width / 2 + 40
        let y0 = CGFloat.random(in: -h * 0.15...h * 0.2)
        let dir: CGFloat = ltr ? 1 : -1
        c.position = CGPoint(x: -dir * (w / 2 + half), y: y0 + 120)
        c.zPosition = 447
        cam.addChild(c)
        let time = max(1.1, duration * 1.5)
        // Across in a shallow swoop: down toward the middle and up again.
        let path = CGMutablePath()
        path.move(to: c.position)
        path.addQuadCurve(to: CGPoint(x: dir * (w / 2 + half), y: y0 + 160), control: CGPoint(x: 0, y: y0 - 200))
        c.run(SKAction.sequence([
            SKAction.follow(path, asOffset: false, orientToPath: false, duration: time).withTiming(.easeInEaseOut),
            SKAction.removeFromParent(),
        ]))
    }

    /// The screen dips into a dark color and back while the sets swap; on a drop it's a bright flash first.
    private func dipVeil(duration: TimeInterval, drop: Bool) {
        veil.removeAllActions()
        var steps: [SKAction] = []
        if drop {
            veil.color = [NSColor.systemPink, .cyan, .systemYellow, .systemPurple].randomElement()!
            veil.alpha = 0.85
            steps.append(SKAction.wait(forDuration: 0.06))
            steps.append(SKAction.colorize(with: .black, colorBlendFactor: 1, duration: duration * 0.25))
        } else {
            veil.color = Self.veilColors.randomElement()!
            steps.append(SKAction.fadeAlpha(to: 0.92, duration: duration * 0.4).withTiming(.easeIn))
        }
        steps.append(SKAction.wait(forDuration: duration * 0.15))
        steps.append(SKAction.fadeAlpha(to: 0, duration: duration * 0.6).withTiming(.easeOut))
        veil.run(SKAction.sequence(steps))
    }

    private func tween(_ node: SKNode, to: (CGPoint, CGFloat, CGFloat, CGFloat), duration: TimeInterval) -> SKAction {
        let from = (node.position, node.xScale, node.yScale, node.alpha)
        return SKAction.customAction(withDuration: duration) { n, elapsed in
            let u = CGFloat(elapsed) / CGFloat(duration)
            let e = u * u * (3 - 2 * u) // smoothstep ease in/out
            n.position = from.0 + (to.0 - from.0) * e
            n.xScale = from.1 + (to.1 - from.1) * e
            n.yScale = from.2 + (to.2 - from.2) * e
            n.alpha = from.3 + (to.3 - from.3) * e
        }
    }

    /// Unit vector from the screen center toward the node: the edge it leaves/enters through.
    private func edgeDirection(_ node: SKNode) -> CGPoint {
        let f = node.calculateAccumulatedFrame()
        let d = CGPoint(x: f.midX - size.width / 2, y: f.midY - size.height / 2)
        let len = hypot(d.x, d.y)
        return len < 40 ? CGPoint(x: 0, y: -1) : CGPoint(x: d.x / len, y: d.y / len)
    }

    func worldScale(of node: SKNode) -> CGFloat {
        var s: CGFloat = 1
        var n: SKNode? = node
        while let cur = n, cur !== self {
            s *= abs(cur.yScale)
            n = cur.parent
        }
        return s
    }

    // MARK: - Roster

    /// Faces added/removed while running: departing pirates leave through the nearest side and new ones
    /// come in from it. A new face always gets on stage right away, if need be swapping out whoever
    /// has been on stage longest; a freed slot is filled from the bench.
    private func syncRoster(_ profiles: [PirateRoster.Profile]) {
        let removed = crew.filter { !profiles.contains($0.profile) }
        var added: [PirateNode] = []
        crew = profiles.map { profile in
            if let existing = crew.first(where: { $0.profile == profile }) { return existing }
            let node = dress(profile)
            added.append(node)
            return node
        }
        guard let current else {
            removed.forEach { $0.removeFromParent() }
            return
        }
        let countBefore = pirates.count
        for p in removed where p.parent != nil { exit(p, forget: true) }
        pirates.removeAll { p in removed.contains { $0 === p } }

        for node in added {
            if pirates.count < current.capacity {
                bringOn(node, at: pirates.count)
            } else if let idx = longestOnStage(1).first {
                swap(at: idx, with: node)
            }
        }
        while pirates.count < current.capacity, let next = bench().first {
            bringOn(next, at: pirates.count)
        }
        if pirates.count != countBefore { current.rosterDidChange() }
    }

    private func dress(_ profile: PirateRoster.Profile) -> PirateNode {
        let w = wardrobe(profile)
        return PirateNode(profile: profile, costume: w.costume, spooky: w.spooky)
    }

    /// Rebuilds the whole crew in their (new) costumes, e.g. when the act changes behind the closed curtain.
    /// The next `show` brings them on stage.
    func redress() {
        for p in crew + leaving { p.removeAllActions(); p.removeFromParent() }
        leaving = []
        pirates = []
        crew = context.roster.profiles.map(dress)
    }

    /// Benched pirates, longest-waiting first.
    private func bench() -> [PirateNode] {
        let worn = facesOnSideCharacters()
        return crew.filter { p in p.parent == nil && !pirates.contains { $0 === p } && !worn.contains(p.profile.id) }
            .sorted { $0.swappedAt < $1.swappedAt }
    }

    /// Slot indices of the pirates that have been on stage longest (skipping ones mid-jump).
    private func longestOnStage(_ n: Int) -> [Int] {
        pirates.indices.filter { !pirates[$0].isJumping && !pirates[$0].aloft } // not off a table or tree top
            .sorted { pirates[$0].swappedAt < pirates[$1].swappedAt }
            .prefix(n).map { $0 }
    }

    /// Every few bars, swap up to two on-stage pirates for benched ones.
    private func rotateBench() {
        let waiting = bench()
        guard !waiting.isEmpty else { return }
        for (idx, incoming) in zip(longestOnStage(min(2, waiting.count)), waiting) {
            swap(at: idx, with: incoming)
        }
    }

    private func swap(at idx: Int, with incoming: PirateNode) {
        let outgoing = pirates[idx]
        outgoing.swappedAt = CACurrentMediaTime()
        exit(outgoing, forget: false)
        pirates[idx] = incoming
        place(incoming, at: idx)
    }

    private func bringOn(_ p: PirateNode, at idx: Int) {
        pirates.append(p)
        place(p, at: idx)
    }

    private func place(_ p: PirateNode, at idx: Int) {
        guard let current else { return }
        reset(p)
        p.swappedAt = CACurrentMediaTime()
        current.place(p, index: idx, total: pirates.count)
        enter(p, walk: current.entersByWalking)
    }

    private func reset(_ p: PirateNode) {
        p.clearAntics()
        p.removeAllActions()
        p.walkTarget = nil
        p.onArrive = nil
        p.zRotation = 0
        p.alpha = 1
        p.pose = .dance
    }

    /// Pirates below this height run along the ground; higher up (decks, walls, towers) they leap.
    private let groundLine: CGFloat = 450

    private func offscreenX(nearestTo x: CGFloat) -> CGFloat {
        x < size.width / 2 ? -220 : size.width + 220
    }

    private func enter(_ p: PirateNode, walk: Bool) {
        guard let parent = p.parent else { return }
        let target = p.position
        let worldTarget = convert(target, from: parent)
        let start = CGPoint(x: offscreenX(nearestTo: worldTarget.x), y: worldTarget.y)
        if walk && parent === content && worldTarget.y < groundLine {
            p.position = start
            p.walkSpeed = 420
            p.walkTarget = target
        } else {
            p.position = parent.convert(start, from: self)
            p.jump(to: target, height: 260, duration: 1.3) { [weak self, weak p] in
                guard let p else { return }
                self?.current?.pirateSettled(p)
            }
        }
    }

    /// Sends a pirate off through the nearest side. `forget` = its face was removed (otherwise it's benched).
    private func exit(_ p: PirateNode, forget: Bool) {
        guard let parent = p.parent else { return }
        // Only pirates on solid ground walk off; from ships (or islands in the sea) they leap.
        let onGround = parent === content && (current?.entersByWalking ?? true)
        let world = convert(p.position, from: parent)
        let scale = worldScale(of: parent) * abs(p.yScale)
        p.clearAntics()
        p.removeAllActions()
        p.walkTarget = nil
        p.onArrive = nil
        p.zRotation = 0
        p.removeFromParent()
        content.addChild(p)
        p.position = world
        p.setScale(scale)
        p.zPosition = 300
        if forget { leaving.append(p) }

        let out = CGPoint(x: offscreenX(nearestTo: world.x), y: world.y)
        let finish: () -> Void = { [weak self, weak p] in
            guard let p else { return }
            p.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.25), SKAction.removeFromParent()]))
            self?.leaving.removeAll { $0 === p }
        }
        if onGround && world.y < groundLine {
            p.walkSpeed = 420
            p.walkTarget = out
            p.onArrive = finish
        } else {
            p.jump(to: CGPoint(x: out.x, y: max(80, world.y - 300)), height: 220, duration: 1.3, completion: finish)
        }
    }

    // MARK: - Frame loop & events

    /// Debug recording (see `Recorder`): while set, the recorder steps the stage frame by frame on this clock
    /// (it calls `update` with `time`), the music stays as it was, and the camera holds the wide shot.
    final class RecordClock {
        /// Virtual time, on the music's clock.
        var time: CFTimeInterval
        /// The music as it was when the recording started; the clock carries the beat on from there.
        let music: MusicState
        init(music: MusicState, time: CFTimeInterval) { self.music = music; self.time = time }
    }
    var recordClock: RecordClock? {
        didSet {
            // Start on the wide shot right away (no glide out of a close-up).
            guard recordClock != nil else { return }
            shot = .wide
            camCenter = Shot.wide.center
            camZoom = minZoom
        }
    }

    override func update(_ currentTime: TimeInterval) {
        let dt = CGFloat(lastTime == 0 ? 1.0 / 60 : max(0, min(0.1, currentTime - lastTime)))
        lastTime = currentTime
        if Self.logsFPS { logFPS(dt) }
        if let clock = recordClock {
            // A steady track: the snapshot's levels, with a kick on every beat.
            music = clock.music
            let phase = music.beatPhase(at: clock.time)
            music.kick = Float(exp(-phase * 7)) * max(0.7, clock.music.kick)
        } else {
            music = context.music()
        }
        // Gentle start after the curtain opens: everything reacts less, and no drop-strength vibe yet.
        if show.warmingUp && !show.dropMode {
            let k = Float(show.intensity)
            music.energy *= k; music.kick *= k
            music.low *= k; music.mid *= k; music.high *= k
            if music.vibe == .drop { music.vibe = .build }
        }
        beat = music.beatPosition(at: recordClock?.time ?? CACurrentMediaTime()) + (offBeat ? 0.5 : 0)

        for p in crew + leaving where p.parent != nil {
            p.step(dt: dt)
        }
        sortByDepth()
        // Riders sit on their carrier's shoulders.
        for p in crew where p.parent != nil {
            guard let m = p.mount, m.parent === p.parent else { continue }
            p.position = m.position + CGPoint(x: 0, y: PirateNode.shoulderY * m.yScale)
            p.zPosition = m.zPosition - 0.5 // behind the carrier's head
            p.facing = m.facing
            p.pose = .ride
        }
        for p in crew + leaving where p.parent != nil {
            p.animate(beat: beat, energy: music.energy, kick: music.kick)
        }
        current?.tick(dt: dt)
        if let c = bubbleCurtain {
            c.step(dt: dt)
            if c.parent == nil {
                bubbleCurtain = nil
                if Self.logsFPS { NSLog("curtain: %d frames, worst %.0f ms", c.frames, c.worst * 1000) }
            }
        }
        gloomLevel += ((current?.gloom ?? 0) - gloomLevel) * min(1, dt * 0.8)
        gloom.alpha = gloomLevel * (1 - 0.25 * CGFloat(music.kick))

        // Shared element behaviors: shaders, swaying palms, drifting clouds.
        let pulse = music.kick * 0.6 + music.energy * 0.4
        // Waves: speed and height glide smoothly (no per-kick jolts); on drops they speed up.
        let dropping = music.vibe == .drop || show.dropMode
        let speedTarget = 1 + 0.8 * CGFloat(music.energy) + (dropping ? 1.1 : 0)
        waveSpeed += (speedTarget - waveSpeed) * min(1, dt * 0.7)
        wavePhase += dt * waveSpeed
        waveChop += (CGFloat(music.energy) * 0.8 + (dropping ? 0.25 : 0) - waveChop) * min(1, dt * 0.8)
        let chop = Float(waveChop)
        let sway = CGFloat(sin(beat * .pi)) * (0.02 + 0.05 * CGFloat(music.energy))
        for (key, node) in elements {
            if let shader = (node as? SKSpriteNode)?.shader {
                shader.set("u_pulse", pulse)
                shader.set("u_energy", chop)
                shader.set("u_phase", Float(wavePhase))
            }
            if key.hasPrefix("palm") || key.hasPrefix("tree") {
                node.zRotation = (key.hasSuffix("1") ? -sway : sway) * (node.xScale < 0 ? -1 : 1)
            } else if key.hasPrefix("cloud"), !isMoving(node) {
                // Drift, with a short push on every beat.
                let speed = node.userData?["speed"] as? CGFloat ?? 20
                let push = pow(1 - CGFloat(beat - floor(beat)), 6)
                node.position.x += speed * dt * (1 + CGFloat(music.energy)) * (0.88 + 0.5 * push)
                if node.position.x > size.width + 200 { node.position.x = -200 }
            }
        }
        burstAlpha = max(0, burstAlpha - Float(dt) * 0.5)
        burstShader?.set("u_alpha", burstAlpha)

        for critter in Critter.registry.allObjects where critter.scene === self {
            if !critter.partsFlattened {
                critter.partsFlattened = true
                critter.flattenParts()
            }
            let rush = accent(critter, dt: dt)
            critter.tick?(critter, CritterFrame(beat: beat, energy: music.energy, kick: music.kick, dt: dt * rush, time: currentTime))
        }
        updateSideFaces()
        updateDimmer()
        fitEdgeFade()
        show.update(dt: dt, music: music, beat: beat)
        updateCamera(dt: dt)
    }

    /// The critter's beat accent this frame: it lights up (if it `glows`) and moves faster right on its accent, and a little
    /// slower in between, so on average it keeps its pace (the hit curve (1-p)³ averages ¼ over a beat).
    /// Returns the time factor for its tick; its SKActions (flying across, crawling, walking in) follow `speed`.
    private func accent(_ c: Critter, dt: CGFloat) -> CGFloat {
        if c.shineSprites == nil {
            var sprites: [SKSpriteNode] = []
            func collect(_ n: SKNode) {
                if let s = n as? SKSpriteNode, s.texture != nil, s.shader == nil, s.blendMode == .alpha,
                   s.name != "face", s.name != "visorFace" {
                    s.shader = Self.shine
                    sprites.append(s)
                }
                n.children.forEach(collect)
            }
            if c.glows { c.children.forEach(collect) }
            c.shineSprites = sprites
        }
        let local = (beat - c.accentOffset) / c.accentEvery
        let hit = CGFloat(pow(1 - (local - floor(local)), 3))
        let a = c.accent * (0.3 + 0.7 * CGFloat(music.energy)) * show.intensity
        let glow = SKAttributeValue(float: Float(0.45 * a * hit))
        for s in c.shineSprites ?? [] { s.setValue(glow, forAttribute: "a_glow") }
        // How fast it's travelling (its own pace, without the accent): something crossing the picture only
        // gets a short, small push on the beat (+40 % at most, a sharper curve that averages 1/7), or a
        // flyer would lurch from 0.6× to 2.2× its pace every beat. Dancing on the spot keeps the full accent.
        let spot = c.position
        if let last = c.lastSpot, dt > 0 {
            let pace = hypot(spot.x - last.x, spot.y - last.y) / dt / max(0.3, c.speed)
            c.pace += (pace - c.pace) * min(1, dt * 4)
        }
        c.lastSpot = spot
        let rush: CGFloat
        if c.pace > 60 {
            let push = hit * hit
            rush = 1 + 0.45 * a * (push - 1.0 / 7)
        } else {
            rush = max(0.3, 1 + 1.6 * a * (hit - 0.25))
        }
        c.speed = isMoving(c) ? 1 : rush
        return rush
    }

    /// Brightens a sprite by `a_glow` (0 = as drawn), keeping its alpha and tint.
    private static let shine: SKShader = {
        let s = SKShader(source: """
        void main() {
            vec4 c = SKDefaultShading();
            vec3 lit = c.rgb * (1.0 + a_glow) + vec3(a_glow * 0.3 * c.a);
            gl_FragColor = vec4(min(lit, vec3(c.a)), c.a);
        }
        """)
        s.attributes = [SKAttribute(name: "a_glow", type: .float)]
        return s
    }()

    /// Plain sprites that stand on the ground, by element key prefix (critters say so with `Critter.depth`).
    private static let groundedPrefixes = ["chest", "shell-"]

    /// The "3D" rule: whatever's lowest point is lower on screen is drawn further in front. Land figures
    /// (pirates, horses, campfires, crabs, chests, holes, the forest troll) are sorted among themselves, sea
    /// creatures (Nessie, sea lions, the mermaid, whales, sharks) among themselves, and pirates on a ship's
    /// deck among each other. The z values the scene gave them are kept as slots (so everything stays in its
    /// layer between scenery like fog or the front sea) and handed out again in order of the feet's height.
    /// Each figure is drawn in one piece (see `flattenParts`), so figures never interleave.
    private func sortByDepth() {
        let fxNode = current?.fx
        var groups: [String: [(node: SKNode, y: CGFloat)]] = [:]
        func add(_ node: SKNode, _ layer: String) {
            guard let parent = node.parent else { return }
            // The set's fx layer lies exactly on `content` (same origin, z 0): sorted together with it.
            let space = parent === fxNode ? content : parent
            let y = space === parent ? node.position.y : space.convert(node.position, from: parent).y
            groups["\(ObjectIdentifier(space).hashValue)-\(layer)", default: []].append((node, y))
        }
        for p in crew where p.parent != nil && p.mount == nil && !p.aloft && p.pose != .climb && !p.isJumping && p.zPosition < 200 {
            add(p, "land")
        }
        for c in Critter.registry.allObjects where c.scene === self && c.depth != .none && (c.parent === content || c.parent === fxNode) {
            add(c, c.depth == .land ? "land" : "sea")
        }
        for (key, node) in elements where node.parent === content && claimed.contains(key) && !(node is Critter)
            && Self.groundedPrefixes.contains(where: key.hasPrefix) {
            add(node, "land")
        }
        for node in content.children where node.userData?["ground"] as? Bool == true { add(node, "land") }
        for (_, members) in groups where members.count > 1 {
            var slots = members.map(\.node.zPosition).sorted()
            for i in slots.indices.dropFirst() where slots[i] <= slots[i - 1] { slots[i] = slots[i - 1] + 0.001 }
            let backToFront = members.sorted { $0.y > $1.y }
            for (m, z) in zip(backToFront, slots) where m.node.zPosition != z { m.node.zPosition = z }
        }
    }

    /// Debug: DJANIMATOR_FPSLOG=1 prints the frame rate (average, worst frame, blurred frames) every 2 s.
    private static let logsFPS = ProcessInfo.processInfo.environment["DJANIMATOR_FPSLOG"] != nil
    private var fpsFrames = 0, fpsTime: CGFloat = 0, fpsWorst: CGFloat = 0, fpsBlurred = 0

    private func logFPS(_ dt: CGFloat) {
        fpsFrames += 1
        fpsTime += dt
        fpsWorst = max(fpsWorst, dt)
        if content.shouldEnableEffects { fpsBlurred += 1 }
        guard fpsTime >= 2 else { return }
        NSLog("%@", String(format: "fps %.1f  worst %.1f ms  blurred %d/%d  drop %@", CGFloat(fpsFrames) / fpsTime, fpsWorst * 1000,
                     fpsBlurred, fpsFrames, show.dropMode ? "on" : "off"))
        fpsFrames = 0; fpsTime = 0; fpsWorst = 0; fpsBlurred = 0
    }

    /// Motion blur over the world while the drop-mode bass punch zooms in.
    private let zoomBlur = ZoomBlur()
    /// Settings switch: no blur at all (for slower machines).
    var zoomBlurOn = false

    /// Dims the picture to the tempo: bright on every beat, darker towards the next one (a setting, off by default).
    var beatDim = false
    private lazy var dimmer: SKSpriteNode = {
        let s = SKSpriteNode(color: .black, size: CGSize(width: size.width * 1.2, height: size.height * 1.2))
        s.zPosition = 478 // over the set and its lights, under the curtain
        s.alpha = 0
        cam.addChild(s)
        return s
    }()

    /// A short fade to black at all edges of the picture, slightly rounder in the corners (a setting, off by default).
    /// The UserDefaults key stays `cornerFade`.
    var cornerFade = false {
        didSet { vignette.isHidden = !cornerFade; fitEdgeFade(force: true) }
    }
    /// Which act's ornaments sit in the faded corners.
    var cornerAct = "" {
        didSet { if cornerAct != oldValue { layOutCorners() } }
    }
    private var corners: [SKSpriteNode] = []
    /// The part of the scene the view actually shows (aspect fill crops the canvas on non-16:9 screens).
    private var visibleSize = CGSize.zero

    private func layOutCorners() {
        corners.forEach { $0.removeFromParent() }
        corners = []
        guard cornerFade, let tex = ComicArt.cornerOrnament(act: cornerAct) else { return }
        let side: CGFloat = size.height * 0.24
        let view = visibleSize == .zero ? size : visibleSize
        for (sx, sy) in [(-1, -1), (1, -1), (-1, 1), (1, 1)] as [(CGFloat, CGFloat)] {
            let s = SKSpriteNode(texture: tex, size: CGSize(width: side, height: side))
            s.anchorPoint = .zero
            s.xScale = -sx; s.yScale = -sy // the picture's corner is its bottom left: mirror it outwards
            s.position = CGPoint(x: sx * view.width / 2, y: sy * view.height / 2)
            s.zPosition = 478.6
            cam.addChild(s)
            corners.append(s)
        }
    }
    private let edgeShader = ComicArt.edgeFade()
    private lazy var vignette: SKSpriteNode = {
        let s = SKSpriteNode(color: .black, size: size)
        s.shader = edgeShader
        s.zPosition = 478.5 // over the set and the beat dimmer, under the curtain
        s.isHidden = true
        cam.addChild(s)
        return s
    }()

    /// Sizes the edge fade to the visible picture (black exactly at its border) and moves the corner ornaments along.
    private func fitEdgeFade(force: Bool = false) {
        guard cornerFade else { if force { layOutCorners() }; return }
        var view = size
        if let v = self.view, v.bounds.width > 0, v.bounds.height > 0 {
            let k = max(v.bounds.width / size.width, v.bounds.height / size.height)
            view = CGSize(width: min(size.width, v.bounds.width / k), height: min(size.height, v.bounds.height / k))
        }
        guard force || abs(view.width - visibleSize.width) > 0.5 || abs(view.height - visibleSize.height) > 0.5 else { return }
        visibleSize = view
        let pad: CGFloat = 16 // a little oversize: solid black past the border, never a gap
        let sprite = CGSize(width: view.width + 2 * pad, height: view.height + 2 * pad)
        vignette.size = sprite
        edgeShader.uniformNamed("u_size")?.vectorFloat2Value = SIMD2(Float(sprite.width), Float(sprite.height))
        edgeShader.uniformNamed("u_view")?.vectorFloat2Value = SIMD2(Float(view.width), Float(view.height))
        edgeShader.set("u_band", Float(view.height * 0.05))
        edgeShader.set("u_radius", Float(view.height * 0.15))
        layOutCorners()
    }

    private func updateDimmer() {
        guard beatDim || dimmer.alpha > 0 else { return }
        let p = CGFloat(beat - floor(beat))
        dimmer.alpha = beatDim ? 0.42 * pow(p, 0.8) : 0
    }

    private func updateZoomBlur(punch: CGFloat, center: CGPoint) {
        // Peaks right on the kick and fades within about half a beat (the punch's own curve).
        let amount = 2.5 * punch
        let on = zoomBlurOn && amount > 0.3
        if on {
            zoomBlur.amount = amount
            // The streaks start at the middle of the view (the filter sees the world's whole frame).
            let f = content.calculateAccumulatedFrame()
            zoomBlur.center = CGPoint(x: (center.x - f.minX) / max(1, f.width), y: (center.y - f.minY) / max(1, f.height))
        }
        if content.shouldEnableEffects != on { content.shouldEnableEffects = on }
    }

    private func updateCamera(dt: CGFloat) {
        var center = shot.center
        if let key = shot.follow, let node = elements[key], let parent = node.parent {
            center = convert(node.position, from: parent) + shot.offset
        }
        let zoom = max(minZoom, shot.zoom)
        let k = min(1, dt * 0.9)
        camZoom += (zoom - camZoom) * k
        camCenter = camCenter + (center - camCenter) * k

        // Beat sway: a soft dip on every beat and a slow side-to-side over two beats. Only smooth sine curves,
        // small (≤ 12 pt), and its strength glides with the energy and vibe, so it never jerks.
        let vibeGain: CGFloat = switch music.vibe {
        case .drop: 1
        case .build: 0.7
        case .chill: 0.35
        case .breakdown: 0.25
        }
        let target = max(pow(CGFloat(min(1, max(0, music.energy))), 1.4) * vibeGain * (current?.cameraSway ?? 1), show.dropLevel)
        shake += (target - shake) * min(1, dt * 0.8)
        let phase = CGFloat(beat - floor(beat))
        let dip = 0.5 + 0.5 * cos(2 * .pi * phase) // 1 on the beat, 0 in between
        // Drop mode: a hard bass punch on every kick on top (zoom in and knock down).
        let punch = show.punch
        let sway = CGPoint(x: 9 * shake * sin(.pi * CGFloat(beat) * 0.5), y: -11 * shake * dip + 5 * shake - 18 * punch)
        jolt = max(0, jolt - dt * 2.2)
        // A jolt zooms in a touch, so the shaking stays inside the canvas.
        let zoomNow = camZoom * (1 + 0.012 * shake * dip + 0.06 * punch + 0.04 * min(1.5, jolt))
        let joltOffset = CGPoint(x: .random(in: -1...1) * 26 * jolt, y: .random(in: -1...1) * 20 * jolt)

        // Keep the view inside the canvas.
        var pos = camCenter + sway + joltOffset
        let halfW = size.width / 2 / zoomNow, halfH = size.height / 2 / zoomNow
        pos.x = min(max(pos.x, halfW), size.width - halfW)
        pos.y = min(max(pos.y, halfH), size.height - halfH)
        cam.setScale(1 / zoomNow)
        cam.position = pos
        updateZoomBlur(punch: punch, center: pos)
    }

    /// Whether any part of `node` is on screen right now.
    func isOnCamera(_ node: SKNode) -> Bool {
        guard let parent = node.parent, node.scene === self else { return false }
        let f = node.calculateAccumulatedFrame()
        let a = convert(CGPoint(x: f.minX, y: f.minY), from: parent), b = convert(CGPoint(x: f.maxX, y: f.maxY), from: parent)
        let world = CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(b.x - a.x), height: abs(b.y - a.y))
        let halfW = size.width / 2 / camZoom, halfH = size.height / 2 / camZoom
        let view = CGRect(x: cam.position.x - halfW, y: cam.position.y - halfH, width: halfW * 2, height: halfH * 2)
        return view.intersects(world)
    }

    private func nextShot() {
        guard let current, !current.shots.isEmpty, recordClock == nil else { shot = .wide; return }
        if shot != .wide && Double.random(in: 0...1) < 0.5 {
            shot = .wide
        } else {
            shot = current.shots.filter { $0 != shot }.randomElement() ?? .wide
        }
    }

    func handle(_ event: VisEvent) {
        guard let current else { return }
        switch event {
        case .drop where show.warmingUp && !show.dropMode:
            return // too early for a drop: the show is still warming up
        case .drop:
            burstAlpha = 1
            shot = .wide
            // One comic burst; a whole volley only in drop mode.
            let words = current.burstWords.shuffled()
            for (i, word) in words.prefix(show.dropMode ? 3 : 1).enumerated() {
                run(SKAction.sequence([SKAction.wait(forDuration: Double(i) * 0.35), SKAction.run { [weak self] in self?.showBurst(word) }]))
            }
        case .bar(let index):
            if index % rotateEveryBars == 0 { rotateBench() }
            if index % faceRotateBars == 0 { planSideFaces() }
            if index % shotEveryBars == 2 { nextShot() }
            pickBeatJumpers()
        case .beat:
            beatJumps()
        default:
            break
        }
        current.handle(event)
    }

    // MARK: - Beat jumps

    /// A few of the crew hopping exactly on the beat for a couple of beats, now and then (more often when it's loud).
    private var beatJumpers: [(pirate: PirateNode, beats: Int)] = []

    private func pickBeatJumpers() {
        beatJumpers.removeAll { $0.beats <= 0 }
        guard Double.random(in: 0...1) < 0.25 + 0.35 * Double(music.energy) else { return }
        let free = pirates.filter { $0.parent != nil && !$0.isJumping && !$0.isBusy && !$0.isMidAction && $0.mount == nil && !$0.aloft
            && $0.pose != .climb && $0.walkTarget == nil && !beatJumpers.map(\.pirate).contains($0) }
        for p in free.shuffled().prefix(.random(in: 2...4)) {
            beatJumpers.append((p, [2, 4, 4, 8].randomElement()!))
        }
    }

    private func beatJumps() {
        let beatLen = 60 / max(60, music.bpm)
        for i in beatJumpers.indices where beatJumpers[i].beats > 0 {
            let p = beatJumpers[i].pirate
            beatJumpers[i].beats -= 1
            guard p.parent != nil, !p.isJumping, !p.isBusy, p.mount == nil, p.walkTarget == nil else { beatJumpers[i].beats = 0; continue }
            p.jump(to: p.position, height: (100 + 80 * CGFloat(music.energy)) * abs(p.yScale), duration: beatLen * 0.7)
        }
    }

    // MARK: - Drop mode

    /// Drop mode on (lightning, a burst volley, the set's drop reaction) or off (fades out).
    func setDropMode(_ on: Bool, announce: Bool = true) {
        guard on != show.dropMode else { return }
        show.setDropMode(on)
        if on, announce { handle(.drop) }
    }

    // MARK: - Faces on side characters

    /// Mermaids and castle folk can wear crew faces too, but every face appears only once on screen:
    /// a side character only wears a face whose pirate is off stage. With few faces, some pirates step
    /// off now and then so their face can go to a side character (at most half of the faces at a time).
    /// A side character only changes face while nobody can see it (ducked, under water or out of the shot).
    private let faceRotateBars = 8

    private var sideCharacters: [Critter] {
        Critter.registry.allObjects.filter { $0.wearsFaces && $0.scene === self }
    }

    private func facesOnSideCharacters() -> Set<String> {
        var ids = Set<String>()
        for c in sideCharacters {
            if let id = c.faceID, !id.isEmpty { ids.insert(id) }
            if let id = c.pendingFace, !id.isEmpty { ids.insert(id) }
        }
        return ids
    }

    /// Real faces whose pirate is off stage and that no side character wears or is about to wear.
    private func spareFaces(except: Critter? = nil) -> [PirateRoster.Profile] {
        let onStage = Set(pirates.map(\.profile.id))
        var taken = Set<String>()
        for c in sideCharacters where c !== except {
            if let id = c.faceID { taken.insert(id) }
            if let id = c.pendingFace { taken.insert(id) }
        }
        let real = context.roster.profiles.filter { !$0.isPlaceholder }
        // The seven dwarfs may wear the face of someone who's on stage, and repeat faces when there are too few.
        if except?.sharesFaces == true {
            let unused = real.filter { !taken.contains($0.id) }
            return unused.isEmpty ? real : unused
        }
        return real.filter { !onStage.contains($0.id) && !taken.contains($0.id) }
    }

    /// Every few bars: each side character picks its next face (changed once it's hidden).
    private func planSideFaces() {
        let real = context.roster.profiles.filter { !$0.isPlaceholder }
        let quota = real.count / 2
        for c in sideCharacters.shuffled() where c.faceID != nil && !c.wantsSwap {
            // Big groups (dwarfs, tree folk) change a few faces at a time, not all at once.
            if c.sharesFaces, Int.random(in: 0..<4) > 0 { continue }
            var options = spareFaces(except: c).filter { $0.id != c.faceID }
            let wornByOthers = sideCharacters.filter { $0 !== c && !($0.faceID ?? "").isEmpty }.count
            if options.isEmpty, wornByOthers < quota, let p = pirates.filter({ !$0.profile.isPlaceholder && !$0.isJumping && !$0.isBusy && $0.mount == nil })
                .min(by: { $0.swappedAt < $1.swappedAt }), Int.random(in: 0..<3) > 0 {
                // Borrow a face from the stage: that pirate takes a break.
                benchOut(p)
                options = [p.profile]
            }
            guard let pick = options.randomElement() else { continue }
            c.pendingFace = pick.id
            c.wantsSwap = true
            c.swapAsked = CACurrentMediaTime()
        }
    }

    /// Applies planned face changes once the character is hidden, gives brand-new side characters
    /// a spare face right away (they appear from off screen or under water), and drops faces whose
    /// file was removed.
    private func updateSideFaces() {
        let profiles = Dictionary(context.roster.profiles.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })
        let now = CACurrentMediaTime()
        var released = false
        for c in sideCharacters {
            // Characters that share faces never stay with the drawn face once photos are there (they loaded late).
            if c.faceID == nil || (c.faceID == "" && c.sharesFaces && !c.wantsSwap && profiles.values.contains { !$0.isPlaceholder }) {
                let pick = spareFaces(except: c).randomElement()
                Critters.setFace(c, pick?.face)
                c.faceID = pick?.id ?? ""
                continue
            }
            if let id = c.faceID, !id.isEmpty, profiles[id] == nil, !c.wantsSwap {
                c.pendingFace = ""
                c.wantsSwap = true
                c.swapAsked = now
            }
            guard c.wantsSwap else { continue }
            if now - c.swapAsked > 12 { c.wantsSwap = false; c.pendingFace = nil; continue }
            let hidden = c.faceHidden || !isOnCamera(c)
            guard hidden, let next = c.pendingFace else { continue }
            // Wait until the face's pirate has left the stage.
            if !next.isEmpty, !c.sharesFaces, crew.contains(where: { $0.profile.id == next && $0.parent != nil }) { continue }
            if let old = c.faceID, !old.isEmpty, old != next { released = true }
            let profile = next.isEmpty ? nil : profiles[next]
            Critters.setFace(c, profile?.face)
            c.faceID = profile == nil ? "" : next
            c.pendingFace = nil
            c.wantsSwap = false
        }
        if released { fillStage() }
    }

    /// Sends a pirate off stage for a while (its slot stays free until someone comes back).
    private func benchOut(_ p: PirateNode) {
        guard let idx = pirates.firstIndex(where: { $0 === p }) else { return }
        pirates.remove(at: idx)
        p.swappedAt = CACurrentMediaTime()
        exit(p, forget: false)
        current?.rosterDidChange()
    }

    /// Brings benched pirates on while there's room.
    private func fillStage() {
        guard let current else { return }
        let before = pirates.count
        while pirates.count < current.capacity, let next = bench().first {
            bringOn(next, at: pirates.count)
        }
        if pirates.count != before { current.rosterDidChange() }
    }

    /// A soundboard pad was played: the sky flashes in the pad's color, and the title shows up
    /// as a pirate's speech bubble, a comic burst or a banner towed across the sky (randomly mixed).
    /// Some keywords add effects of their own.
    func soundboardPlayed(_ title: String, color: NSColor, duration: TimeInterval) {
        skyTint.removeAllActions()
        skyTint.color = color
        skyTint.run(SKAction.sequence([
            // A quick flash: the sky is back to normal within about half a second.
            SKAction.fadeAlpha(to: 0.6, duration: 0.06),
            SKAction.wait(forDuration: min(0.15, duration * 0.2)),
            SKAction.fadeAlpha(to: 0, duration: 0.3).withTiming(.easeOut),
        ]))
        // Sounds with a picture of their own (by name, see Stage+SoundFX) skip the text.
        if playSoundEffect(title, duration: duration) { return }
        let t = title.lowercased()
        if t.contains("dragon"), let fx = current?.fx {
            let dragon = Critters.dragon(y: .random(in: 650...850), leftToRight: Bool.random(), scale: 0.7, duration: 4.5, breathe: true) { [weak self] p, parent, dir, z in
                self?.firePuff(at: p, in: parent, direction: dir, z: z)
            }
            dragon.zPosition = 60
            fx.addChild(dragon)
        }
        if ["boom", "bomb", "explo"].contains(where: t.contains) {
            burstAlpha = 1
            for _ in 0..<3 {
                puff(at: CGPoint(x: .random(in: 200...1720), y: .random(in: 150...700)), in: content, scale: .random(in: 0.8...1.4))
            }
        }
        // Mix it up so it isn't always a speech bubble.
        let roll = Double.random(in: 0...1)
        if roll < 0.35, title.count <= 18, shout(title) { return }
        if roll < 0.7 || current == nil {
            showBurst(title.uppercased())
        } else {
            towBanner(title)
        }
    }

    /// A parrot flies a banner with `text` across the top of the screen.
    private func towBanner(_ text: String) {
        // Screen space (on the camera) so camera shots never push it out of view.
        let half = size.width / 2 + 500
        let ltr = Bool.random()
        let banner = Critters.bannerTow(text: text, y: .random(in: 280...420), fromX: ltr ? -half : half, toX: ltr ? half : -half, duration: 5.5)
        banner.zPosition = 450
        cam.addChild(banner)
    }

    /// A random on-stage pirate shouts `text` in a speech bubble. Returns false if nobody's around.
    @discardableResult
    func shout(_ text: String) -> Bool {
        guard let p = pirates.filter({ $0.parent != nil && !$0.isJumping }).randomElement() else { return false }
        let bubble = SKSpriteNode(texture: ComicArt.speechBubble(text), size: ComicArt.bubbleSize)
        bubble.anchorPoint = CGPoint(x: 0.03, y: 0.04)
        bubble.position = CGPoint(x: 40, y: 300)
        bubble.zPosition = 50
        // Readable regardless of the pirate's size on screen.
        let target = 0.6 / max(0.2, worldScale(of: p))
        // Pirates inside a turned-around ship are mirrored; keep the text readable.
        let flip = p.mirrorSign
        bubble.xScale = 0.1 * flip
        bubble.yScale = 0.1
        p.addChild(bubble)
        bubble.run(SKAction.sequence([
            SKAction.group([SKAction.scaleX(to: target * flip, duration: 0.15), SKAction.scaleY(to: target, duration: 0.15)]),
            SKAction.wait(forDuration: 1.8),
            SKAction.fadeOut(withDuration: 0.2),
            SKAction.removeFromParent(),
        ]))
        return true
    }

    // MARK: - Effects

    /// A small comic sound word ("OINK!", "CLANG!") that pops up at `point` and floats away.
    func pop(_ word: String, at point: CGPoint, in parent: SKNode, scale: CGFloat = 1, color: NSColor = .white) {
        let t = SKSpriteNode(texture: ComicArt.popText(word, color: color), size: ComicArt.popTextSize)
        t.setScale(0.2 * scale)
        t.zRotation = .random(in: -0.25...0.25)
        // Text is never mirrored, even inside a turned-around ship.
        let holder = SKNode()
        holder.position = point
        holder.zPosition = 450
        holder.xScale = parent.mirrorSign
        holder.addChild(t)
        parent.addChild(holder)
        holder.run(SKAction.sequence([SKAction.wait(forDuration: 1.2), SKAction.removeFromParent()]))
        t.run(SKAction.sequence([
            SKAction.scale(to: 1.15 * scale, duration: 0.12),
            SKAction.scale(to: scale, duration: 0.08),
            SKAction.group([SKAction.moveBy(x: 0, y: 50 * scale, duration: 0.9), SKAction.sequence([SKAction.wait(forDuration: 0.6), SKAction.fadeOut(withDuration: 0.3)])]),
            SKAction.removeFromParent(),
        ]))
    }

    /// Comic text burst in screen space (unaffected by camera zoom), random shape, color and tilt.
    func showBurst(_ word: String) {
        let style = ComicArt.BurstStyle.allCases.randomElement()!
        let color = Int.random(in: 0..<ComicArt.burstColors.count)
        let b = SKSpriteNode(texture: ComicArt.burst(word, style: style, color: color), size: ComicArt.burstSize)
        b.position = CGPoint(x: .random(in: -520...520), y: .random(in: 40...300))
        b.zPosition = 500
        let tilt = CGFloat.random(in: -0.3...0.3)
        b.zRotation = tilt - 0.5
        b.setScale(0.1)
        cam.addChild(b)
        let big = CGFloat.random(in: 0.85...1.15)
        b.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: big * 1.2, duration: 0.14), SKAction.rotate(toAngle: tilt, duration: 0.14)]),
            SKAction.scale(to: big, duration: 0.08),
            SKAction.group([SKAction.scale(to: big * 1.06, duration: 0.9), SKAction.moveBy(x: 0, y: 20, duration: 0.9)]),
            SKAction.group([SKAction.scale(to: big * 1.5, duration: 0.25), SKAction.fadeOut(withDuration: 0.25)]),
            SKAction.removeFromParent(),
        ]))
    }

    /// Orange fire puff (dragon breath), blown away in `direction` (+1 right, -1 left).
    func firePuff(at point: CGPoint, in parent: SKNode, direction: CGFloat, z: CGFloat = 400) {
        let p = SKSpriteNode(texture: ComicArt.puff(), size: ComicArt.puffSize)
        p.color = [NSColor.systemOrange, NSColor.systemRed, NSColor.systemYellow].randomElement()!
        p.colorBlendFactor = 0.85
        p.position = point
        p.zPosition = z
        p.setScale(0.3)
        parent.addChild(p)
        p.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: 1.1, duration: 0.4), SKAction.moveBy(x: .random(in: 160...280) * direction, y: .random(in: -70 ... -20), duration: 0.5)]),
            SKAction.fadeOut(withDuration: 0.2),
            SKAction.removeFromParent(),
        ]))
    }

    func puff(at point: CGPoint, in parent: SKNode, scale: CGFloat = 1) {
        let p = SKSpriteNode(texture: ComicArt.puff(), size: ComicArt.puffSize)
        p.position = point
        p.zPosition = 400
        p.setScale(0.2 * scale)
        parent.addChild(p)
        p.run(SKAction.sequence([
            SKAction.group([SKAction.scale(to: scale, duration: 0.25), SKAction.moveBy(x: 0, y: 30, duration: 0.5)]),
            SKAction.fadeOut(withDuration: 0.3),
            SKAction.removeFromParent(),
        ]))
    }

    /// Seconds until the running scene switch is finished (0 = none running).
    var switchingFor: TimeInterval { max(0, switchEnds - CACurrentMediaTime()) }
    private var switchEnds: TimeInterval = 0
    /// The sea's wave clock, speed and height (see `update`).
    private var wavePhase: CGFloat = 0, waveSpeed: CGFloat = 1, waveChop: CGFloat = 0

    /// Ü key: every pirate on stage does a quick bass jump, all together (walkers keep walking afterwards).
    func everybodyJump() {
        for p in pirates where p.parent != nil && !p.isJumping && p.mount == nil && !p.aloft && p.pose != .climb {
            let target = p.walkTarget, arrive = p.onArrive
            let s = abs(p.yScale)
            p.jump(to: p.position, height: 120 * s, duration: 0.26) { [weak p] in
                guard let p, p.walkTarget == nil, let target else { return }
                p.walkTarget = target
                p.onArrive = arrive
            }
        }
    }

    /// + key: one firework somewhere in the part of the sky that's on screen (tap it to the beat; holding
    /// the key fires a stream).
    func firework() {
        let halfW = size.width / 2 / camZoom, halfH = size.height / 2 / camZoom
        let point = CGPoint(x: cam.position.x + halfW * .random(in: -0.8...0.8), y: cam.position.y + halfH * .random(in: 0.25...0.85))
        let colors: [NSColor] = [.systemYellow, .systemPink, .cyan, .systemGreen, .white, .systemOrange, .systemPurple]
        fireworks(at: point, color: colors.randomElement()!)
    }

    /// # key: lightning flash with bolts.
    func lightning() { show.lightning() }

    func fireworks(at point: CGPoint, color: NSColor) {
        let e = SKEmitterNode()
        e.particleTexture = ComicArt.spark()
        e.particleBirthRate = 3000
        e.numParticlesToEmit = 90
        e.particleLifetime = 1.3
        e.particleLifetimeRange = 0.4
        e.particleSpeed = 380
        e.particleSpeedRange = 120
        e.emissionAngleRange = .pi * 2
        e.yAcceleration = -260
        e.particleAlphaSpeed = -0.7
        e.particleScale = 0.7
        e.particleScaleSpeed = -0.4
        e.particleColor = color
        e.particleColorBlendFactor = 1
        e.particleBlendMode = .add
        e.position = point
        e.zPosition = -80
        addChild(e)
        e.run(SKAction.sequence([SKAction.wait(forDuration: 2.5), SKAction.removeFromParent()]))
    }
}

extension CGPoint {
    static func + (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x + b.x, y: a.y + b.y) }
    static func - (a: CGPoint, b: CGPoint) -> CGPoint { CGPoint(x: a.x - b.x, y: a.y - b.y) }
    static func * (a: CGPoint, s: CGFloat) -> CGPoint { CGPoint(x: a.x * s, y: a.y * s) }
}

extension SKNode {
    /// -1 if this node is drawn mirrored (an odd number of negative x scales up the tree), else 1.
    var mirrorSign: CGFloat {
        var sign: CGFloat = 1
        var n: SKNode? = self
        while let node = n { if node.xScale < 0 { sign = -sign }; n = node.parent }
        return sign
    }
}

extension SKNode {
    /// Turns the z offsets of all parts below this node into drawing order (back to front, ties keep their
    /// order) and sets them to 0. SpriteKit sorts every node by its total z, so parts with their own offsets
    /// could end up between the parts of another figure standing close by; with all parts at the figure's
    /// own z it is drawn in one piece.
    func flattenParts() {
        let kids = children
        if kids.contains(where: { $0.zPosition != 0 }) {
            let ordered = kids.enumerated().sorted {
                $0.element.zPosition != $1.element.zPosition ? $0.element.zPosition < $1.element.zPosition : $0.offset < $1.offset
            }.map(\.element)
            for k in ordered {
                k.zPosition = 0
                k.removeFromParent()
                addChild(k)
            }
        }
        for k in children { k.flattenParts() }
    }
}
