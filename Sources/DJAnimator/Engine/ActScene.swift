import DJAnimatorCore
import SpriteKit

/// An act is a theme (e.g. Pirates) with a set of scenes and a default `act.json`.
protocol VisualAct {
    var id: String { get }
    var defaultManifest: ActManifest { get }
    func makeScene(id: String) -> ActScene?
    /// What a crew member wears in this act (pirates by default).
    func costume(for profile: PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool)
    /// How its sets change: sliding out and in behind big clouds and fog, fading through a dark veil,
    /// or changing unseen behind a curtain of rising bubbles.
    var transition: SceneTransition { get }
    /// Silhouettes that flash up with the Ä strobe (act-typical things).
    var strobeIcons: [(SKTexture, CGSize)] { get }
    /// Something big that flies across in front of everything while the sets change (nil = nothing).
    func transitionFlyer(leftToRight: Bool) -> Critter?
}

enum SceneTransition {
    case slide, fade, bubbles, snow, psy
    /// Changes the set behind a moving curtain (bubbles rising, snow falling, a fractal trip opening up).
    var isCurtain: Bool { self == .bubbles || self == .snow || self == .psy }
}

extension VisualAct {
    func costume(for profile: PirateRoster.Profile) -> (costume: PirateNode.Costume, spooky: Bool) { (.pirate, false) }
    var transition: SceneTransition { .slide }
    func transitionFlyer(leftToRight: Bool) -> Critter? { nil }
    var strobeIcons: [(SKTexture, CGSize)] {
        [(ComicArt.skull(), ComicArt.skullSize), (ComicArt.ship(), ComicArt.shipSize), (ComicArt.parrot(frame: 0), ComicArt.parrotSize),
         (ComicArt.sword(), ComicArt.swordSize), (ComicArt.treasureChest(), ComicArt.chestSize), (ComicArt.barrel(), ComicArt.barrelSize),
         (ComicArt.whale(), ComicArt.whaleSize), (ComicArt.shark(), ComicArt.sharkSize), (ComicArt.flag(), ComicArt.flagSize)]
    }
}

/// A camera framing: `zoom` ≥ 1 into `center`, or following an element (by key) plus `offset`.
struct Shot: Equatable {
    var center: CGPoint
    var zoom: CGFloat
    var follow: String? = nil
    var offset: CGPoint = .zero

    static let wide = Shot(center: CGPoint(x: Stage.canvas.width / 2, y: Stage.canvas.height / 2), zoom: 1)
}

/// One scene of an act, built as a "set" on the shared `Stage` on a 1920×1080 canvas.
///
/// `build()` claims named elements and sets their target position/scale/z; the stage
/// animates the change from whatever was on screen before. Reusing an element key across
/// scenes (e.g. "sun", "sea", "palm-0") keeps that sprite on screen and glides it over.
class ActScene {
    weak var stage: Stage?

    var size: CGSize { Stage.canvas }
    var music: MusicState { stage?.music ?? MusicState() }
    var beat: Double { stage?.beat ?? 0 }
    var pirates: [PirateNode] { stage?.pirates ?? [] }
    /// Default parent for this scene's pirates.
    var content: SKNode { stage!.content }

    // MARK: - Overridables

    /// Claim scenery and set its target layout.
    func build() {}
    /// Give a pirate its spot: add it to a parent and set position/scale/z (and any per-scene state).
    func place(_ pirate: PirateNode, index: Int, total: Int) {
        pirate.position = CGPoint(x: size.width / 2, y: 100)
        content.addChild(pirate)
    }
    /// Close-ups the camera glides between (the wide shot is always included).
    var shots: [Shot] { [] }
    /// Words for this set's comic bursts (scene switch, drops, high-energy bars).
    var burstWords: [String] { ["YARR!", "AHOY!", "BOOM!"] }
    /// Container for this set's one-shot critters (birds, whales, …); leaves with the set.
    var fx: SKNode {
        let node = claim("fx-\(String(describing: type(of: self)))") { SKNode() }
        node.zPosition = 0
        return node
    }

    /// How many pirates fit this set nicely; extra faces wait offstage and rotate in.
    var capacity: Int { 18 }
    /// How strongly the camera sways with the beat here (sets that already move a lot, like the ship, use less).
    var cameraSway: CGFloat { 1 }
    /// Whether pirates joining mid-scene may run in along the ground (otherwise they leap in).
    var entersByWalking: Bool { true }
    /// How dark the screen edges get (0 = daylight, 1 = deep gloom; lights above z 440 cut through it).
    var gloom: CGFloat { 0 }
    /// A pirate finished jumping to its spot after a scene switch or entrance.
    func pirateSettled(_ pirate: PirateNode) {}
    /// Pirates were added or removed at runtime, e.g. to re-spread the crew.
    func rosterDidChange() {}
    /// Per-frame logic.
    func tick(dt: CGFloat) {}
    /// Music/soundboard events.
    func handle(_ event: VisEvent) {}

    // MARK: - Element helpers

    func claim<T: SKNode>(_ key: String, _ make: () -> T) -> T { stage!.claim(key, make) }

    func isMoving(_ node: SKNode) -> Bool { stage?.isMoving(node) ?? false }

    // MARK: - The DJ's name

    /// Node name of every DJ sign (the stage repaints them all when the name changes).
    static let djSignName = "djSign"

    /// Puts the DJ's name up on `parent` (a stage, booth, deck, hull, …) as its child, so it moves, sways and
    /// pumps with it. `p` is in the parent's own (unscaled) coordinates: the middle of the board's bottom edge
    /// for `.posts`/`.none`, the top of the ropes for `.ropes`. `width`/`height` are the board's size there.
    /// The letters stay readable when the parent is mirrored.
    @discardableResult
    func djSign(on parent: SKNode, at p: CGPoint, width: CGFloat, height: CGFloat, style: ComicArt.SignStyle,
                subtitle: String? = nil, mount: ComicArt.SignMount = .none, z: CGFloat = 0.5) -> SKSpriteNode {
        let sign = parent.childNode(withName: Self.djSignName) as? SKSpriteNode ?? {
            let s = SKSpriteNode()
            s.name = Self.djSignName
            parent.addChild(s)
            return s
        }()
        let rope: CGFloat = { if case .ropes(let l) = mount { return l }; return 0 }()
        let posts: CGFloat = { if case .posts(let l) = mount { return l }; return 0 }()
        sign.userData = ["style": style.rawValue, "w": width, "h": height, "sub": subtitle ?? "", "rope": rope, "posts": posts]
        sign.anchorPoint = CGPoint(x: 0.5, y: rope > 0 ? 1 : 0)
        sign.position = p
        sign.zPosition = z
        sign.xScale = parent.xScale < 0 ? -1 : 1
        Self.repaint(sign, name: stage?.djName ?? "")
        return sign
    }

    /// Draws a DJ sign again for `name` (from the settings it was put up with).
    static func repaint(_ node: SKNode, name: String) {
        guard let s = node as? SKSpriteNode, let d = s.userData, let style = ComicArt.SignStyle(rawValue: d["style"] as? String ?? ""),
              let w = d["w"] as? CGFloat, let h = d["h"] as? CGFloat else { return }
        let rope = d["rope"] as? CGFloat ?? 0, posts = d["posts"] as? CGFloat ?? 0
        let mount: ComicArt.SignMount = rope > 0 ? .ropes(rope) : posts > 0 ? .posts(posts) : .none
        let sub = d["sub"] as? String ?? ""
        let board = CGSize(width: w, height: h)
        let shown = name.trimmingCharacters(in: .whitespaces).isEmpty ? "DJ" : name
        s.texture = ComicArt.djSign(shown, style: style, board: board, subtitle: sub.isEmpty ? nil : sub, mount: mount)
        s.size = ComicArt.djSignSize(board: board, mount: mount)
    }

    /// Each scene has its own sky; skies crossfade instead of moving.
    func sky(_ id: String, top: SIMD4<Float>, bottom: SIMD4<Float>, dot: SIMD4<Float>) {
        let node = claim("sky-\(id)") { () -> SKSpriteNode in
            let s = SKSpriteNode(color: .white, size: size)
            s.anchorPoint = .zero
            s.shader = Shaders.halftoneSky(top: top, bottom: bottom, dot: dot, aspect: Float(size.width / size.height))
            return s
        }
        node.position = .zero
        node.zPosition = -100
        node.alpha = 1
    }

    static let seaHeight: CGFloat = 560

    /// A water strip; `key` lets scenes share the same sea (it just resizes between scenes).
    /// The water sprite is this much taller than the sea, room for the wave crests above the waterline.
    static let seaHeadroom: CGFloat = 1.08

    @discardableResult
    func sea(_ key: String = "sea", y: CGFloat = 0, height: CGFloat, z: CGFloat = -50,
             deep: SIMD4<Float> = .rgb(0.05, 0.3, 0.65), light: SIMD4<Float> = .rgb(0.2, 0.65, 0.95)) -> SKSpriteNode {
        let node = claim(key) { () -> SKSpriteNode in
            let s = SKSpriteNode(color: .white, size: CGSize(width: size.width + 80, height: Self.seaHeight))
            s.anchorPoint = .zero
            s.shader = Shaders.water(deep: deep, light: light)
            return s
        }
        if let shader = node.shader {
            shader.uniformNamed("u_deep")?.vectorFloat4Value = deep
            shader.uniformNamed("u_light")?.vectorFloat4Value = light
        }
        node.position = CGPoint(x: -40, y: y)
        node.xScale = 1
        node.yScale = height * Self.seaHeadroom / Self.seaHeight
        node.zPosition = z
        return node
    }

    /// Sun with rotating rays. Rays/disc sit in an "orbit" child, so the per-frame pulsing and the slow
    /// rise and set never fight the stage's glide. `dip` = how far it sinks at sunset (points).
    @discardableResult
    func sun(at point: CGPoint, scale: CGFloat, dip: CGFloat = 300) -> SKNode {
        let node = claim("sun") { () -> SKNode in
            let n = SKNode()
            let orbit = SKNode()
            orbit.name = "orbit"
            n.addChild(orbit)
            let rays = SKSpriteNode(texture: ComicArt.sunRays(), size: CGSize(width: 420, height: 420))
            rays.name = "rays"
            orbit.addChild(rays)
            let disc = SKSpriteNode(texture: ComicArt.sun(moon: false), size: ComicArt.sunSize)
            disc.name = "disc"
            orbit.addChild(disc)
            return n
        }
        node.position = point
        node.setScale(scale)
        node.zPosition = -95
        node.userData = ["dip": dip / scale]
        return node
    }

    /// Spins the rays and pulses the sun with the kick, and lets it go down and up again over 32 bars; call from `tick`.
    func animateSun(dt: CGFloat) {
        guard let sun = stage?.element("sun"), let orbit = sun.childNode(withName: "orbit") else { return }
        if let rays = orbit.childNode(withName: "rays") {
            rays.zRotation -= dt * (0.2 + CGFloat(music.energy) * 0.8)
            rays.setScale(1 + CGFloat(music.kick) * 0.12)
        }
        orbit.childNode(withName: "disc")?.setScale(1 + CGFloat(music.kick) * 0.06)
        let dip = sun.userData?["dip"] as? CGFloat ?? 300
        let cycle = CGFloat(beat / 128) * 2 * .pi
        let target = -dip * (0.5 - 0.5 * cos(cycle))
        orbit.position.y += (target - orbit.position.y) * min(1, dt * 2)
        orbit.position.x = 60 * sin(cycle) / max(0.5, sun.yScale)
    }

    /// The moon: bobs and sways on the beat and glows with the kick.
    @discardableResult
    func moon(at point: CGPoint, scale: CGFloat) -> SKNode {
        let node = claim("moon") { () -> SKNode in
            let n = SKNode()
            let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 560, height: 560))
            glow.name = "glow"
            glow.alpha = 0.25
            n.addChild(glow)
            let disc = SKSpriteNode(texture: ComicArt.sun(moon: true), size: ComicArt.sunSize)
            disc.name = "disc"
            n.addChild(disc)
            return n
        }
        node.position = point
        node.setScale(scale)
        node.zPosition = -95
        return node
    }

    func animateMoon() {
        guard let moon = stage?.element("moon") else { return }
        let b = CGFloat(beat)
        let p = b - floor(b)
        if let disc = moon.childNode(withName: "disc") {
            disc.position = CGPoint(x: 26 * sin(b * .pi * 0.25), y: 14 * sin(.pi * p) + 40 * sin(b * .pi / 32))
            disc.zRotation = 0.12 * sin(b * .pi * 0.5)
            disc.setScale(1 + 0.08 * CGFloat(music.kick))
        }
        if let glow = moon.childNode(withName: "glow") {
            glow.position = moon.childNode(withName: "disc")?.position ?? .zero
            glow.alpha = 0.18 + 0.25 * CGFloat(music.kick)
        }
    }

    /// A shooting star somewhere in the upper sky.
    func shootingStar(minY: CGFloat = 700) {
        let ltr = Bool.random()
        let star = Critters.shootingStar(from: CGPoint(x: .random(in: 200...1720), y: .random(in: minY...1040)), leftToRight: ltr)
        star.zPosition = -94
        fx.addChild(star)
    }

    /// Clouds drift (with a little push on every beat, see `Stage`). `tint` colors them for night skies.
    func clouds(_ count: Int, minY: CGFloat, maxY: CGFloat, tint: NSColor? = nil) {
        for i in 0..<count {
            let c = claim("cloud-\(i)") { () -> SKSpriteNode in
                let s = SKSpriteNode(texture: ComicArt.cloud(), size: ComicArt.cloudSize)
                s.userData = ["speed": CGFloat.random(in: 12...30)]
                s.position = CGPoint(x: CGFloat(i) / CGFloat(count) * (size.width + 300), y: .random(in: minY...maxY))
                s.setScale(.random(in: 0.6...1.2))
                return s
            }
            // Clouds keep drifting; only pull them into this scene's band of sky.
            c.position.y = min(max(c.position.y, minY), maxY)
            c.zPosition = -90
            c.color = tint ?? .white
            c.colorBlendFactor = tint == nil ? 0 : 0.55
        }
    }

    @discardableResult
    func palm(_ index: Int, at point: CGPoint, scale: CGFloat, flipped: Bool = false, z: CGFloat) -> SKSpriteNode {
        let node = claim("palm-\(index)") { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.palm(), size: ComicArt.palmSize)
            s.anchorPoint = CGPoint(x: 0.4, y: 0)
            return s
        }
        node.position = point
        node.yScale = scale
        node.xScale = flipped ? -scale : scale
        node.zPosition = z
        return node
    }

    /// A ship element: root (positioned by the stage) → "rocker" (rocked by the scene) → hull sprite + flag.
    /// Pirates riding the ship are added to the rocker. Coordinates inside are ship-texture points, origin at the keel center.
    func ship(_ key: String) -> SKNode {
        claim(key) { () -> SKNode in
            let root = SKNode()
            let rocker = SKNode()
            rocker.name = "rocker"
            root.addChild(rocker)
            let hull = SKSpriteNode(texture: ComicArt.ship(), size: ComicArt.shipSize)
            hull.anchorPoint = CGPoint(x: 0.5, y: 0)
            rocker.addChild(hull)
            let flag = SKSpriteNode(texture: ComicArt.flag(), size: ComicArt.flagSize)
            flag.name = "flag"
            flag.anchorPoint = CGPoint(x: 0, y: 0.5)
            flag.position = CGPoint(x: 0, y: 625)
            flag.zPosition = -1
            flag.addChild(Critters.waving(flag))
            rocker.addChild(flag)
            return root
        }
    }

    func rocker(of ship: SKNode) -> SKNode { ship.childNode(withName: "rocker")! }

    // MARK: - Effects

    func showBurst(_ word: String) { stage?.showBurst(word) }
    func pop(_ word: String, at point: CGPoint, in parent: SKNode, scale: CGFloat = 1, color: NSColor = .white) {
        stage?.pop(word, at: point, in: parent, scale: scale, color: color)
    }
    func firePuff(at point: CGPoint, in parent: SKNode, direction: CGFloat, z: CGFloat = 400) { stage?.firePuff(at: point, in: parent, direction: direction, z: z) }
    func puff(at point: CGPoint, in parent: SKNode, scale: CGFloat = 1) { stage?.puff(at: point, in: parent, scale: scale) }
    func fireworks(at point: CGPoint, color: NSColor) { stage?.fireworks(at: point, color: color) }

    /// Spots spread evenly across a range.
    func spots(count: Int, from: CGFloat, to: CGFloat, y: CGFloat) -> [CGPoint] {
        guard count > 1 else { return [CGPoint(x: (from + to) / 2, y: y)] }
        return (0..<count).map { CGPoint(x: from + (to - from) * CGFloat($0) / CGFloat(count - 1), y: y) }
    }
}
