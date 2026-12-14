import DJAnimatorCore
import SpriteKit

/// What a critter sees each frame.
struct CritterFrame {
    let beat: Double
    let energy: Float
    let kick: Float
    let dt: CGFloat
    let time: TimeInterval
}

/// A side character or animal with its own per-frame, beat-aware behavior.
/// Every live critter is in `registry`; the stage ticks the ones in its scene tree.
/// (Not found by node name: claimed elements get renamed to their element key.)
final class Critter: SKNode {
    static let registry = NSHashTable<Critter>.weakObjects()

    var tick: ((Critter, CritterFrame) -> Void)?
    /// Free-form state for behaviors.
    var t: CGFloat = 0
    var dir: CGFloat = 1
    var flag = false
    var mode = 0
    /// What this is, for stage-wide behaviors (e.g. "mermaid" gets crew faces).
    var kind = ""
    /// Characters that can wear crew faces (mermaids, castle folk): id of the face shown,
    /// "" for the drawn face, nil = not assigned yet.
    var faceID: String?
    /// True while nobody can see the face (ducked, under water, …): only then may it change.
    var faceHidden = false
    /// The stage wants to change this face: the critter should hide for a moment soon.
    var wantsSwap = false
    /// The face it will change to once hidden ("" = its drawn face).
    var pendingFace: String?
    var swapAsked: TimeInterval = 0
    var wearsFaces: Bool { Self.faceKinds.contains(kind) }
    /// Side characters that may wear the face of a pirate who's on stage at the same time (there are seven dwarfs).
    var sharesFaces: Bool { kind == "dwarf" || kind == "treefolk" }
    static let faceKinds: Set<String> = ["mermaid", "watcher", "knight", "witch", "dragon", "skeleton",
                                         "hansel", "redhood", "dwarf", "mirror", "princess", "rapunzel", "frog",
                                         "cabbie", "captain", "treefolk"]

    /// Which depth sort this figure takes part in (lower feet = further in front, see `Stage.sortByDepth`).
    enum DepthLayer { case none, land, sea }
    var depth = DepthLayer.none
    /// Set once the parts' z offsets were turned into drawing order (see `SKNode.flattenParts`).
    var partsFlattened = false

    // Beat accents (applied by `Stage.accent`): every critter gets its own random take on the beat, so the
    // whole picture feels locked to the music without everything pulsing in unison.
    /// How strongly it reacts (0 = not at all).
    var accent = CGFloat.random(in: 0.45...1)
    /// Accent every this many beats, shifted by this many beats (0.5 = on the off-beat).
    let accentEvery: Double = [1, 1, 1, 2, 2].randomElement()!
    let accentOffset: Double = [0, 0, 0, 0.5, 1].randomElement()!
    /// Whether it lights up on the accent (fire, lights, lanterns, …); characters only speed up.
    var glows = false
    /// The sprites that light up on the accent (plain, untinted ones; found once).
    var shineSprites: [SKSpriteNode]?
    /// Where it was last frame and how fast it travels (points per second, smoothed), for the beat accent.
    var lastSpot: CGPoint?
    var pace: CGFloat = 0

    init(tick: ((Critter, CritterFrame) -> Void)? = nil) {
        self.tick = tick
        super.init()
        Self.registry.add(self)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }
}

/// Factories for the critters. Positions are in the parent's coordinates.
enum Critters {
    // MARK: Flyers

    enum FlyerKind { case seagull, bat, parrot }

    /// Crosses the screen from one side to the other, flapping on the beat, then removes itself.
    static func flyer(_ kind: FlyerKind, y: CGFloat, leftToRight: Bool, scale: CGFloat, duration: TimeInterval) -> Critter {
        let frames: [SKTexture]
        let size: CGSize
        switch kind {
        case .seagull: frames = [ComicArt.seagull(frame: 0), ComicArt.seagull(frame: 1)]; size = ComicArt.gullSize
        case .bat: frames = [ComicArt.bat(frame: 0), ComicArt.bat(frame: 1)]; size = ComicArt.batSize
        case .parrot: frames = [ComicArt.parrot(frame: 0), ComicArt.parrot(frame: 1)]; size = ComicArt.parrotSize
        }
        let sprite = SKSpriteNode(texture: frames[0], size: size)
        let phase = Double.random(in: 0...1)
        let c = Critter { c, f in
            sprite.texture = frames[Int((f.beat + phase) * 2) % 2]
            sprite.position.y = 10 * sin(CGFloat(f.beat + phase) * .pi)
        }
        c.addChild(sprite)
        c.xScale = leftToRight ? scale : -scale
        c.yScale = scale
        let fromX: CGFloat = leftToRight ? -150 : Stage.canvas.width + 150
        c.position = CGPoint(x: fromX, y: y)
        c.run(SKAction.sequence([
            SKAction.moveTo(x: Stage.canvas.width + 150 - fromX, duration: duration),
            SKAction.removeFromParent(),
        ]))
        return c
    }

    /// A dragon gliding across, wings beating with the music. `breathe` makes it spit fire mid-flight.
    /// Both wings hinge at the same point on the back and flap by folding (vertical scale), so they stay attached.
    static func dragon(y: CGFloat, leftToRight: Bool, scale: CGFloat, duration: TimeInterval, breathe: Bool, puff: @escaping (CGPoint, SKNode, CGFloat, CGFloat) -> Void) -> Critter {
        let body = SKSpriteNode(texture: ComicArt.dragonBody(), size: ComicArt.dragonSize)
        let shoulder = CGPoint(x: 10, y: 24) // on the back, relative to the body's center
        func wing(dark: Bool) -> SKSpriteNode {
            let w = SKSpriteNode(texture: ComicArt.dragonWingSpread(dark: dark), size: ComicArt.dragonWingSize)
            w.anchorPoint = ComicArt.dragonWingRoot
            w.position = shoulder
            w.xScale = -1 // tips sweep back toward the tail
            return w
        }
        let far = wing(dark: true), near = wing(dark: false)
        far.zPosition = -0.1
        far.position = shoulder + CGPoint(x: 12, y: 4)
        near.zPosition = 0.1
        let flyer = SKNode()
        flyer.addChild(far)
        flyer.addChild(body)
        flyer.addChild(near)
        let c = Critter { _, f in
            let flap = cos(CGFloat(f.beat) * .pi)
            near.yScale = 0.25 + 0.75 * flap
            far.yScale = 0.2 + 0.7 * cos(CGFloat(f.beat) * .pi - 0.25)
            near.zRotation = -0.15 * flap
            flyer.position.y = -14 * flap
        }
        c.addChild(flyer)
        c.xScale = leftToRight ? scale : -scale
        c.yScale = scale
        let fromX: CGFloat = leftToRight ? -300 : Stage.canvas.width + 300
        c.position = CGPoint(x: fromX, y: y)
        var actions: [SKAction] = [SKAction.moveTo(x: Stage.canvas.width + 300 - fromX, duration: duration)]
        if breathe {
            let fire = SKAction.sequence([
                SKAction.wait(forDuration: duration * 0.4),
                SKAction.repeat(SKAction.sequence([
                    SKAction.run { [weak c] in
                        guard let c, let parent = c.parent else { return }
                        // Mouth is at the right end of the body texture.
                        let mouth = c.convert(CGPoint(x: 200, y: 50 + flyer.position.y), to: parent)
                        // The fire goes behind the dragon (it flies into it otherwise and covers its head).
                        puff(mouth, parent, leftToRight ? 1 : -1, c.zPosition - 0.5)
                    },
                    SKAction.wait(forDuration: 0.08),
                ]), count: 10),
            ])
            actions = [SKAction.group([actions[0], fire])]
        }
        actions.append(SKAction.removeFromParent())
        c.run(SKAction.sequence(actions))
        return c
    }

    // MARK: Sea

    /// Hides everything of `content` below the local waterline (y < 0), so it looks like it's in the
    /// water, and puts a foam crest of `foamWidth` on the line in front (0 = no foam).
    static func inWater(_ content: SKNode, foamWidth: CGFloat) -> (crop: SKCropNode, foam: SKSpriteNode?) {
        let crop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: CGSize(width: 8000, height: 8000))
        mask.anchorPoint = CGPoint(x: 0.5, y: 0)
        mask.position.y = -8
        crop.maskNode = mask
        crop.addChild(content)
        guard foamWidth > 0 else { return (crop, nil) }
        let foam = SKSpriteNode(texture: ComicArt.foam(), size: ComicArt.foamSize)
        foam.xScale = foamWidth / ComicArt.foamSize.width
        foam.yScale = min(1, foam.xScale * 1.6)
        foam.position.y = -4
        foam.zPosition = 1
        // The foam churns a little: breathing wider and narrower while it sways from side to side.
        let t = Double.random(in: 0.5...0.75)
        let sway = SKAction.sequence([
            SKAction.group([SKAction.moveBy(x: 5, y: 1.5, duration: t), SKAction.scaleX(by: 1.07, y: 1.12, duration: t)]),
            SKAction.group([SKAction.moveBy(x: -5, y: -1.5, duration: t), SKAction.scaleX(by: 1 / 1.07, y: 1 / 1.12, duration: t)]),
        ])
        sway.timingMode = .easeInEaseOut
        foam.run(SKAction.repeatForever(sway))
        return (crop, foam)
    }

    /// Surfaces, spouts on every beat for a couple of bars, then dives and removes itself.
    /// `point` is on the waterline; the part below it stays hidden in the water.
    static func whale(at point: CGPoint, scale: CGFloat, facingRight: Bool) -> Critter {
        let swim = SKNode()
        let body = SKSpriteNode(texture: ComicArt.whale(), size: ComicArt.whaleSize)
        body.anchorPoint = CGPoint(x: 0.5, y: 0.3)
        let spout = SKSpriteNode(texture: ComicArt.spout(), size: ComicArt.spoutSize)
        spout.anchorPoint = CGPoint(x: 0.5, y: 0)
        spout.position = CGPoint(x: 90, y: 80)
        spout.zPosition = -0.1
        spout.yScale = 0
        swim.addChild(spout)
        swim.addChild(body)
        swim.position.y = -260
        let (crop, foam) = inWater(swim, foamWidth: 380)
        let c = Critter { c, f in
            guard c.flag else { return }
            let p = CGFloat(f.beat - floor(f.beat))
            spout.yScale = max(0, 1 - p * 1.4) * (0.6 + CGFloat(f.energy) * 0.6)
            spout.xScale = 0.8 + 0.3 * (1 - p)
        }
        c.addChild(crop)
        if let foam {
            foam.alpha = 0
            c.addChild(foam)
            foam.run(SKAction.sequence([SKAction.fadeIn(withDuration: 0.6), SKAction.wait(forDuration: 5), SKAction.fadeOut(withDuration: 1)]))
        }
        c.xScale = facingRight ? scale : -scale
        c.yScale = scale
        c.position = point
        swim.run(SKAction.sequence([
            SKAction.moveTo(y: -10, duration: 1.3),
            SKAction.run { c.flag = true },
            SKAction.wait(forDuration: 4),
            SKAction.run { c.flag = false; spout.yScale = 0 },
            SKAction.moveTo(y: -280, duration: 1.4),
        ]))
        c.run(SKAction.sequence([
            SKAction.wait(forDuration: 1.3),
            SKAction.moveBy(x: (facingRight ? 1 : -1) * 120, y: 0, duration: 4),
            SKAction.wait(forDuration: 1.4),
            SKAction.removeFromParent(),
        ]))
        c.depth = .sea
        return c
    }

    /// Something leaping out of the water at `from` (waterline) in an arc and diving back in after
    /// `distance` points, with splashes. The parts under water stay hidden.
    static func leap(_ node: SKNode, from: CGPoint, distance: CGFloat, height: CGFloat, scale: CGFloat,
                     depth: CGFloat, duration: TimeInterval, splash: CGFloat, kind: String = "",
                     tick: ((Critter, CritterFrame) -> Void)? = nil) -> Critter {
        let dir: CGFloat = distance >= 0 ? 1 : -1
        let dist = abs(distance) / scale, h = height / scale
        let (crop, _) = inWater(node, foamWidth: 0)
        let c = Critter(tick: tick)
        c.kind = kind
        c.addChild(crop)
        c.xScale = dir * scale
        c.yScale = scale
        c.position = from
        node.position = CGPoint(x: 0, y: -depth)
        for (x, delay) in [(CGFloat(0), 0.0), (dist, duration * 0.85)] {
            let foam = SKSpriteNode(texture: ComicArt.foam(), size: ComicArt.foamSize)
            foam.xScale = splash / ComicArt.foamSize.width
            foam.yScale = foam.xScale * 1.6
            foam.position = CGPoint(x: x, y: -4)
            foam.zPosition = 1
            foam.alpha = 0
            c.addChild(foam)
            foam.run(SKAction.sequence([
                SKAction.wait(forDuration: delay),
                SKAction.fadeIn(withDuration: 0.05),
                SKAction.group([SKAction.scaleY(to: foam.yScale * 1.8, duration: 0.35), SKAction.fadeOut(withDuration: 0.6)]),
            ]))
        }
        c.run(SKAction.sequence([
            SKAction.customAction(withDuration: duration) { _, t in
                let u = CGFloat(t) / CGFloat(duration)
                node.position = CGPoint(x: dist * u, y: -depth + (h + depth) * 4 * u * (1 - u) * 1.0)
                node.zRotation = 0.9 - 1.8 * u
            },
            SKAction.wait(forDuration: 0.4),
            SKAction.removeFromParent(),
        ]))
        return c
    }

    /// A fish leaping out of the water in an arc.
    static func jumpingFish(from: CGPoint, distance: CGFloat, height: CGFloat, scale: CGFloat) -> Critter {
        let fish = SKSpriteNode(texture: ComicArt.fish(Int.random(in: 0..<4)), size: ComicArt.fishSize)
        return leap(fish, from: from, distance: distance, height: height, scale: scale, depth: 60, duration: 0.9, splash: 90)
    }

    /// A shark bursting out of the water, snapping at the beat, and diving back in.
    static func jumpingShark(from: CGPoint, distance: CGFloat, height: CGFloat, scale: CGFloat) -> Critter {
        let shark = SKSpriteNode(texture: ComicArt.shark(), size: ComicArt.sharkSize)
        return leap(shark, from: from, distance: distance, height: height, scale: scale, depth: 140, duration: 1.3, splash: 260) { _, f in
            shark.yScale = 1 + 0.06 * CGFloat(f.kick)
        }
    }

    /// A shark fin patrolling back and forth along a line, in the water.
    static func sharkFin(from x0: CGFloat, to x1: CGFloat, y: CGFloat, scale: CGFloat) -> Critter {
        let fin = SKSpriteNode(texture: ComicArt.sharkFin(), size: ComicArt.finSize)
        fin.anchorPoint = CGPoint(x: 0.5, y: 0.15)
        let (crop, foam) = inWater(fin, foamWidth: 120)
        let c = Critter { c, f in
            c.position.x += c.dir * f.dt * (70 + 90 * CGFloat(f.energy))
            if c.position.x > x1 { c.dir = -1 } else if c.position.x < x0 { c.dir = 1 }
            c.xScale = -c.dir * abs(c.yScale) // mirrored, so the fin slopes back as it swims
            fin.position.y = -6 + 6 * sin(CGFloat(f.time) * 3)
        }
        c.addChild(crop)
        if let foam { c.addChild(foam) }
        c.setScale(scale)
        c.position = CGPoint(x: .random(in: x0...x1), y: y)
        c.depth = .sea
        return c
    }

    /// Mermaid upper body anchored at the waist: the drawn version, plus a faceless one with a slot
    /// for a crew face (see `setFace`).
    private static func mermaidUpper(hair: Int) -> SKNode {
        let upper = SKNode()
        upper.name = "upper"
        let drawn = SKSpriteNode(texture: ComicArt.mermaidTop(hair: hair), size: ComicArt.mermaidSize)
        drawn.name = "drawn"
        drawn.anchorPoint = CGPoint(x: 0.5, y: 0.02)
        upper.addChild(drawn)
        let faceless = SKSpriteNode(texture: ComicArt.mermaidTop(hair: hair, faceless: true), size: ComicArt.mermaidSize)
        faceless.name = "faceless"
        faceless.anchorPoint = CGPoint(x: 0.5, y: 0.02)
        faceless.isHidden = true
        upper.addChild(faceless)
        let face = SKSpriteNode(color: .clear, size: CGSize(width: mermaidFaceSide, height: mermaidFaceSide))
        face.name = "face"
        face.position = CGPoint(x: 0, y: 122)
        face.zPosition = 0.1
        face.isHidden = true
        upper.addChild(face)
        return upper
    }

    static let mermaidFaceSide: CGFloat = 110
    /// Where the mermaid's jump onto her rock peaks (see `mermaidOnRock`).
    private static let mermaidApex: CGFloat = 0.5 + 330 / (8 * 420)

    /// Shows a crew face on a face-wearing critter (nil = its drawn face). The face's height is fixed;
    /// its width follows the photo. A "hat" sprite, if the critter has one, is shown with crew faces.
    static func setFace(_ critter: Critter, _ texture: SKTexture?) {
        if critter.kind == "knight" {
            // Only the eyes show, through the visor slit: the face is sized so its eyes span the slit.
            guard let eyes = critter.childNode(withName: ".//visorFace") as? SKSpriteNode else { return }
            eyes.texture = texture
            if let texture {
                let ts = texture.size()
                let w = ComicArt.knightVisor.width / ComicArt.cutoutEyeSpan
                eyes.size = CGSize(width: w, height: ts.width > 0 ? w * ts.height / ts.width : w)
            }
            return
        }
        guard let upper = critter.childNode(withName: ".//upper"),
              let face = upper.childNode(withName: "face") as? SKSpriteNode else { return }
        upper.childNode(withName: "drawn")?.isHidden = texture != nil
        upper.childNode(withName: "faceless")?.isHidden = texture == nil
        upper.childNode(withName: "hat")?.isHidden = texture == nil
        face.isHidden = texture == nil
        guard let texture else { return }
        let side = face.userData?["side"] as? CGFloat ?? face.size.height
        face.userData = ["side": side]
        let ts = texture.size()
        face.texture = texture
        face.color = .white
        face.size = CGSize(width: side * (ts.height > 0 ? ts.width / ts.height : 1), height: side)
        face.setScale(1)
    }

    /// A mermaid sitting on a rock, waving her tail and arm with the music. Now and then (and whenever the
    /// stage wants to give her another face) she slips behind the rock into the water and climbs back up.
    static func mermaidOnRock(scale: CGFloat, hair: Int) -> Critter {
        let rock = SKSpriteNode(texture: ComicArt.rock(), size: ComicArt.rockSize)
        rock.anchorPoint = CGPoint(x: 0.5, y: 0)
        rock.zPosition = 1
        let her = SKNode()
        let tail = SKSpriteNode(texture: ComicArt.mermaidTail(), size: ComicArt.mermaidTailSize)
        tail.anchorPoint = CGPoint(x: 0.5, y: 0.95)
        tail.position = CGPoint(x: 40, y: 112)
        tail.zRotation = 1.2
        let top = mermaidUpper(hair: hair)
        top.position = CGPoint(x: 0, y: 108)
        her.addChild(tail)
        her.addChild(top)
        // Above the water she's in front of the rock; diving she drops behind it and below the waterline.
        let crop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: CGSize(width: 2000, height: 2000))
        mask.anchorPoint = CGPoint(x: 0.5, y: 0)
        mask.position.y = 20
        crop.maskNode = mask
        crop.addChild(her)
        crop.zPosition = 2
        var depth: CGFloat = 1
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            tail.zRotation = 1.2 + 0.25 * sin(b * .pi)
            top.zRotation = 0.08 * sin(b * .pi)
            top.position.y = 108 + 6 * abs(sin(b * .pi))
            // c.t: time until the next dive; c.flag: under water.
            c.t -= f.dt
            if !c.flag, c.t <= 0 || c.wantsSwap { c.flag = true; c.t = 1.8 }
            if c.flag, c.t <= 0, !c.wantsSwap { c.flag = false; c.t = .random(in: 14...30) }
            // A jump in an arc, from under water behind the rock up over it and down onto her seat (diving runs it
            // backwards). She only comes in front of the rock once she's past the top of the arc.
            depth = c.flag ? max(0, depth - f.dt / 0.9) : min(1, depth + f.dt / 0.9) // here: 1 = sitting
            let u = depth
            her.position.y = -330 * (1 - u) + 420 * 4 * u * (1 - u)
            her.position.x = 50 * (1 - u)
            her.zRotation = 0.5 * sin(.pi * u) * (u < Self.mermaidApex ? 1 : -1)
            // Behind or in front of the rock by drawing order (parts don't use z, see `flattenParts`).
            if let ci = c.children.firstIndex(of: crop), let ri = c.children.firstIndex(of: rock), (ci > ri) != (u >= Self.mermaidApex) {
                crop.removeFromParent()
                if u >= Self.mermaidApex, let r = c.children.firstIndex(of: rock) {
                    c.insertChild(crop, at: r + 1) // right in front of the rock, still behind the foam
                } else {
                    c.insertChild(crop, at: 0)
                }
            }
            c.faceHidden = u < 0.03
        }
        c.kind = "mermaid"
        c.t = .random(in: 8...20)
        let foam = SKSpriteNode(texture: ComicArt.foam(), size: ComicArt.foamSize)
        foam.position = CGPoint(x: 0, y: 14)
        foam.zPosition = 3
        c.addChild(rock)
        c.addChild(foam)
        c.addChild(crop)
        c.setScale(scale)
        c.depth = .sea
        return c
    }

    /// A mermaid diving out of the water in an arc (one-shot).
    static func mermaidDive(from: CGPoint, distance: CGFloat, scale: CGFloat, hair: Int) -> Critter {
        let body = SKNode()
        let tail = SKSpriteNode(texture: ComicArt.mermaidTail(), size: ComicArt.mermaidTailSize)
        tail.anchorPoint = CGPoint(x: 0.5, y: 0.95)
        tail.zRotation = .pi / 2
        let top = mermaidUpper(hair: hair)
        top.zRotation = -.pi / 2
        body.addChild(tail)
        body.addChild(top)
        return leap(body, from: from, distance: distance, height: 220 * scale, scale: scale, depth: 160, duration: 1.4,
                    splash: 200, kind: "mermaid") { c, f in
            c.faceHidden = c.faceID == nil // gets her face while still under water, then keeps it
            tail.zRotation = .pi / 2 + 0.3 * sin(CGFloat(f.beat) * .pi * 2)
        }
    }

    /// A kraken tentacle rising out of the sea at `point` (waterline), waving, and sinking back (one-shot).
    static func tentacle(at point: CGPoint, scale: CGFloat, flipped: Bool) -> Critter {
        let t = SKSpriteNode(texture: ComicArt.tentacle(), size: ComicArt.tentacleSize)
        t.anchorPoint = CGPoint(x: 0.4, y: 0)
        t.position.y = -460
        let (crop, foam) = inWater(t, foamWidth: 200)
        let c = Critter { _, f in t.zRotation = 0.18 * sin(CGFloat(f.beat) * .pi) }
        c.addChild(crop)
        if let foam { c.addChild(foam) }
        c.xScale = flipped ? -scale : scale
        c.yScale = scale
        c.position = point
        t.run(SKAction.sequence([
            SKAction.moveTo(y: -40, duration: 0.6),
            SKAction.wait(forDuration: 3),
            SKAction.moveTo(y: -470, duration: 0.9),
        ]))
        c.run(SKAction.sequence([SKAction.wait(forDuration: 4.6), SKAction.removeFromParent()]))
        c.depth = .sea
        return c
    }

    /// A parrot towing a waving banner with `text` from `fromX` to `toX` (then removes itself).
    static func bannerTow(text: String, y: CGFloat, fromX: CGFloat, toX: CGFloat, duration: TimeInterval) -> Critter {
        let ltr = toX > fromX
        let frames = [ComicArt.parrot(frame: 0), ComicArt.parrot(frame: 1)]
        let bird = SKSpriteNode(texture: frames[0], size: ComicArt.parrotSize)
        bird.xScale = ltr ? 1.3 : -1.3
        bird.yScale = 1.3
        let (tex, size) = ComicArt.banner(text)
        let banner = SKSpriteNode(texture: tex, size: size)
        let rope: CGFloat = 70
        banner.anchorPoint = CGPoint(x: ltr ? 1 : 0, y: 0.5)
        banner.position = CGPoint(x: ltr ? -60 - rope : 60 + rope, y: -30)
        let line = SKShapeNode()
        let path = CGMutablePath()
        path.move(to: CGPoint(x: ltr ? -30 : 30, y: -10))
        path.addLine(to: CGPoint(x: banner.position.x + (ltr ? -30 : 30), y: banner.position.y)) // into the cloth (texture has a margin)
        line.path = path
        line.strokeColor = .black
        line.lineWidth = 4
        let c = Critter { _, f in
            bird.texture = frames[Int(f.beat * 2) % 2]
        }
        c.addChild(line)
        c.addChild(banner)
        banner.addChild(waving(banner, amplitude: 0.12, speed: 6, fixedRight: ltr))
        c.addChild(bird)
        c.position = CGPoint(x: fromX, y: y)
        c.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveTo(x: toX, duration: duration),
                SKAction.repeatForever(SKAction.sequence([
                    SKAction.moveBy(x: 0, y: 18, duration: 0.6), SKAction.moveBy(x: 0, y: -18, duration: 0.6),
                ])),
            ]),
        ]))
        c.run(SKAction.sequence([SKAction.wait(forDuration: duration), SKAction.removeFromParent()]))
        return c
    }

    /// Someone in a castle window (`window` = window size in local points, origin at its bottom center).
    /// They pop up and look around now and then; `strike` makes them swing a frying pan out of the window.
    static func windowWatcher(kind: Int, window: CGSize) -> Critter {
        let mask = SKShapeNode(path: CGPath(roundedRect: CGRect(x: -window.width / 2, y: 0, width: window.width, height: window.height),
                                            cornerWidth: window.width / 2, cornerHeight: window.width / 2, transform: nil))
        mask.fillColor = .white
        mask.strokeColor = .clear
        let crop = SKCropNode()
        crop.maskNode = mask
        // The person: drawn head, or shoulders + crew face + their own hat (see `setFace`).
        let person = SKNode()
        let upper = SKNode()
        upper.name = "upper"
        person.addChild(upper)
        let drawn = SKSpriteNode(texture: ComicArt.villager(kind), size: ComicArt.villagerSize)
        drawn.name = "drawn"
        drawn.anchorPoint = CGPoint(x: 0.5, y: 0)
        upper.addChild(drawn)
        // A longer body: the lowest pixel rows of the clothes stretched downward.
        let torso = SKSpriteNode(texture: SKTexture(rect: CGRect(x: 0, y: 0, width: 1, height: 0.012), in: ComicArt.villager(kind)),
                                 size: CGSize(width: ComicArt.villagerSize.width, height: 110))
        torso.anchorPoint = CGPoint(x: 0.5, y: 1)
        torso.position.y = 1
        torso.zPosition = -0.05
        upper.addChild(torso)
        let faceless = SKSpriteNode(texture: ComicArt.villagerBody(kind), size: ComicArt.villagerSize)
        faceless.name = "faceless"
        faceless.anchorPoint = CGPoint(x: 0.5, y: 0)
        faceless.isHidden = true
        upper.addChild(faceless)
        let face = SKSpriteNode(color: .clear, size: CGSize(width: 74, height: 74))
        face.name = "face"
        face.position = CGPoint(x: 0, y: 62)
        face.zPosition = 0.1
        face.isHidden = true
        upper.addChild(face)
        let hat = SKSpriteNode(texture: ComicArt.villagerHat(kind), size: ComicArt.villagerHatSize)
        hat.name = "hat"
        hat.anchorPoint = CGPoint(x: 0.5, y: 0.1)
        hat.position = CGPoint(x: 0, y: kind % 4 == 2 ? 78 : 88)
        hat.zPosition = 0.2
        hat.setScale(kind % 4 == 2 ? 0.95 : 0.8)
        hat.isHidden = true
        upper.addChild(hat)
        let personScale = window.width / ComicArt.villagerSize.width * 0.95
        person.setScale(personScale)
        let personH = (ComicArt.villagerSize.height + 20) * personScale
        let hidden = -personH - 4, shown = window.height - personH * 0.82 // the face sits high in the window
        person.position.y = hidden
        crop.addChild(person)
        let pan = SKSpriteNode(texture: ComicArt.fryingPan(), size: ComicArt.panSize)
        pan.name = "pan"
        pan.anchorPoint = CGPoint(x: 0.05, y: 0.5)
        pan.position = CGPoint(x: 0, y: window.height * 0.55)
        pan.zPosition = 1
        pan.isHidden = true
        let c = Critter { c, f in
            // c.flag = watching; c.t counts down to the next change of mind.
            c.t -= f.dt
            if c.t <= 0 || (c.wantsSwap && c.flag && c.t > 0.6) {
                c.flag.toggle()
                c.t = c.flag ? .random(in: 3...7) : .random(in: 1.5...5)
            }
            let target = c.flag ? shown + 4 * abs(sin(CGFloat(f.beat) * .pi)) : hidden
            person.position.y += (target - person.position.y) * min(1, f.dt * 7)
            c.faceHidden = person.position.y < hidden + 6
            // Look the other way every two beats.
            person.xScale = abs(person.xScale) * (Int(f.beat / 2) % 2 == 0 ? 1 : -1)
        }
        c.kind = "watcher"
        c.flag = Bool.random()
        c.t = .random(in: 0.5...4)
        c.addChild(crop)
        c.addChild(pan)
        return c
    }

    /// The watcher pops up and swings the frying pan out toward `side` (+1 right, -1 left).
    static func strike(_ watcher: Critter, side: CGFloat) {
        watcher.flag = true
        watcher.t = max(watcher.t, 1.5)
        guard let pan = watcher.childNode(withName: "pan") else { return }
        pan.removeAllActions()
        pan.isHidden = false
        pan.xScale = side
        pan.zRotation = side * 1.4
        pan.run(SKAction.sequence([
            SKAction.wait(forDuration: 0.12),
            SKAction.rotate(toAngle: -side * 0.3, duration: 0.12),
            SKAction.wait(forDuration: 0.5),
            SKAction.hide(),
        ]))
    }

    // MARK: Ground

    /// A crab scuttling sideways, one step per beat, snapping its claws on kicks.
    static func crab(minX: CGFloat, maxX: CGFloat, y: CGFloat, scale: CGFloat) -> Critter {
        let frames = [ComicArt.crab(claws: 0), ComicArt.crab(claws: 1)]
        let sprite = SKSpriteNode(texture: frames[1], size: ComicArt.crabSize)
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        let c = Critter { c, f in
            let p = CGFloat(f.beat - floor(f.beat))
            // Quick step at the start of each beat, then a pause.
            let stepping = p < 0.35
            if stepping { c.position.x += c.dir * f.dt * 260 * scale }
            if c.position.x > maxX { c.dir = -1 } else if c.position.x < minX { c.dir = 1 }
            if Int.random(in: 0..<600) == 0 { c.dir *= -1 }
            sprite.position.y = stepping ? 6 * sin(p / 0.35 * .pi) : 0
            sprite.texture = frames[f.kick > 0.5 ? 0 : 1]
        }
        c.addChild(sprite)
        c.setScale(scale)
        c.position = CGPoint(x: .random(in: minX...maxX), y: y)
        c.dir = Bool.random() ? 1 : -1
        c.depth = .land
        return c
    }

    /// A marching knight patrolling between two x positions. Set `flag` to knock him over (drop).
    static func knight(minX: CGFloat, maxX: CGFloat, y: CGFloat, scale: CGFloat, plume: Int) -> Critter {
        let body = SKNode()
        let legs = [SKSpriteNode(texture: ComicArt.knightLeg(), size: ComicArt.knightLegSize),
                    SKSpriteNode(texture: ComicArt.knightLeg(), size: ComicArt.knightLegSize)]
        for (i, leg) in legs.enumerated() {
            leg.anchorPoint = CGPoint(x: 0.5, y: 0.95)
            leg.position = CGPoint(x: i == 0 ? -10 : 12, y: 48)
            body.addChild(leg)
        }
        let torso = SKSpriteNode(texture: ComicArt.knight(plume: plume), size: ComicArt.knightSize)
        torso.anchorPoint = CGPoint(x: 0.5, y: 0)
        torso.position = CGPoint(x: 0, y: 40)
        torso.zPosition = 0.1
        body.addChild(torso)
        let sword = SKSpriteNode(texture: ComicArt.sword(), size: ComicArt.swordSize)
        sword.anchorPoint = CGPoint(x: 0.5, y: 0.1)
        sword.position = CGPoint(x: -20, y: 90)
        sword.zPosition = 0.2
        body.addChild(sword)
        // A crew member inside: their eyes look out through the visor slit (see `setFace`).
        let slit = ComicArt.knightVisor
        let mask = SKSpriteNode(color: .white, size: CGSize(width: slit.width - 4, height: slit.height - 2))
        let visor = SKCropNode()
        visor.maskNode = mask
        visor.position = CGPoint(x: slit.midX - ComicArt.knightSize.width / 2, y: 40 + slit.midY)
        visor.zPosition = 0.15 // over the helmet, under the sword
        visor.isHidden = true
        let eyes = SKSpriteNode(color: .clear, size: .zero)
        eyes.name = "visorFace"
        eyes.anchorPoint = CGPoint(x: 0.5, y: ComicArt.cutoutEyeLine)
        visor.addChild(eyes)
        body.addChild(visor)
        let c = Critter { c, f in
            // Changing who's inside: the visor goes dark for that moment.
            c.faceHidden = c.wantsSwap
            visor.isHidden = c.wantsSwap || eyes.texture == nil
            if c.flag { return } // knocked over; an action handles it
            let b = CGFloat(f.beat)
            c.position.x += c.dir * f.dt * 130 * scale * (0.6 + CGFloat(f.energy))
            if c.position.x > maxX { c.dir = -1 } else if c.position.x < minX { c.dir = 1 }
            c.xScale = c.dir * abs(c.yScale)
            let s = sin(b * .pi)
            legs[0].zRotation = 0.45 * s
            legs[1].zRotation = -0.45 * s
            body.position.y = abs(s) * 6
            sword.zRotation = 0.5 + 0.4 * sin(b * .pi * 2)
        }
        c.addChild(body)
        c.setScale(scale)
        c.position = CGPoint(x: .random(in: minX...maxX), y: y)
        c.dir = Bool.random() ? 1 : -1
        c.kind = "knight"
        return c
    }

    static func knockOver(_ knight: Critter) {
        guard !knight.flag else { return }
        knight.flag = true
        let side: CGFloat = knight.dir
        knight.run(SKAction.sequence([
            SKAction.rotate(toAngle: -side * .pi / 2, duration: 0.25),
            SKAction.wait(forDuration: 1.6),
            SKAction.rotate(toAngle: 0, duration: 0.3),
            SKAction.run { knight.flag = false },
        ]))
    }

    // MARK: Props

    /// A torch with a flickering, swaying flame that grows with the energy and throws embers.
    static func torch(scale: CGFloat) -> Critter {
        let stick = SKSpriteNode(texture: ComicArt.torch(), size: ComicArt.torchSize)
        stick.anchorPoint = CGPoint(x: 0.5, y: 0)
        let flame = SKSpriteNode(texture: ComicArt.flame(), size: ComicArt.flameSize)
        flame.anchorPoint = CGPoint(x: 0.5, y: 0.05)
        flame.position = CGPoint(x: 0, y: 60)
        flame.zPosition = 0.1
        let seed = CGFloat.random(in: 0...10)
        let c = Critter { c, f in
            let time = CGFloat(f.time)
            let flick = 0.85 + 0.1 * sin(time * 17 + seed) + 0.06 * sin(time * 29 + seed)
            // Flares up on every beat and leans from side to side over two beats.
            let b = CGFloat(f.beat), hit = pow(1 - (b - floor(b)), 2.5)
            let e = CGFloat(f.energy)
            flame.yScale = flick * (0.75 + 0.45 * e) + (0.25 + 0.35 * e) * hit + 0.2 * CGFloat(f.kick)
            flame.xScale = 0.9 + 0.08 * sin(time * 11 + seed) + 0.15 * hit
            flame.zRotation = (0.12 + 0.12 * e) * sin(b * .pi) + 0.04 * sin(time * 13 + seed)
            // Embers drift up, more of them when the music is loud.
            c.t -= f.dt
            guard c.t <= 0 else { return }
            c.t = .random(in: 0.12...0.45) / (0.5 + CGFloat(f.energy))
            let ember = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 16, height: 16))
            ember.color = [NSColor.systemOrange, NSColor.systemYellow, NSColor.systemRed].randomElement()!
            ember.colorBlendFactor = 0.8
            ember.position = CGPoint(x: .random(in: -8...8), y: 100)
            c.addChild(ember)
            ember.run(SKAction.sequence([
                SKAction.group([
                    SKAction.moveBy(x: .random(in: -30...30), y: .random(in: 60...120), duration: 0.9),
                    SKAction.scale(to: 0.2, duration: 0.9),
                    SKAction.fadeOut(withDuration: 0.9),
                ]),
                SKAction.removeFromParent(),
            ]))
        }
        c.addChild(stick)
        c.addChild(flame)
        c.setScale(scale)
        c.glows = true
        return c
    }

    /// Makes a flag sprite (anchored at its pole edge) wave like cloth; returns the driver to add to the scene.
    /// Waves harder with the energy.
    static func waving(_ sprite: SKSpriteNode, amplitude: Float = 0.16, speed: Float = 7, fixedRight: Bool = false) -> Critter {
        let cols = 8
        let src: [SIMD2<Float>] = (0...1).flatMap { r in (0...cols).map { SIMD2(Float($0) / Float(cols), Float(r)) } }
        let seed = Float.random(in: 0...10)
        let c = Critter { _, f in
            let time = Float(f.time)
            let amp = amplitude * (0.6 + 0.8 * f.energy)
            let dst: [SIMD2<Float>] = (0...1).flatMap { r in
                (0...cols).map { col -> SIMD2<Float> in
                    let u = Float(col) / Float(cols)
                    let free = fixedRight ? 1 - u : u // distance from the fixed edge
                    let wave = amp * free * sin(time * speed + seed - free * 6)
                    let squeeze = 0.05 * abs(sin(time * speed * 0.5 + seed))
                    return SIMD2(fixedRight ? u + (1 - u) * squeeze : u * (1 - squeeze), Float(r) + wave)
                }
            }
            sprite.warpGeometry = SKWarpGeometryGrid(columns: cols, rows: 1, sourcePositions: src, destinationPositions: dst)
        }
        return c
    }

    static func twinklingStar(scale: CGFloat) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 32, height: 32))
        let speed = CGFloat.random(in: 1.5...4), phase = CGFloat.random(in: 0...6)
        let c = Critter { _, f in
            s.alpha = 0.45 + 0.55 * (0.5 + 0.5 * sin(CGFloat(f.time) * speed + phase))
            s.setScale(0.8 + 0.4 * CGFloat(f.kick))
        }
        c.addChild(s)
        c.setScale(scale)
        c.glows = true
        return c
    }

    /// Treasure chest whose gold glints now and then.
    static func treasure(scale: CGFloat) -> Critter {
        let chest = SKSpriteNode(texture: ComicArt.treasureChest(), size: ComicArt.chestSize)
        chest.anchorPoint = CGPoint(x: 0.5, y: 0)
        let c = Critter { c, f in
            c.t -= f.dt
            guard c.t <= 0 else { return }
            c.t = .random(in: 0.3...1.2)
            let glint = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 32, height: 32))
            glint.position = CGPoint(x: .random(in: -40...40), y: .random(in: 60...90))
            glint.setScale(0.1)
            glint.zPosition = 1
            c.addChild(glint)
            glint.run(SKAction.sequence([
                SKAction.group([SKAction.scale(to: 1.2, duration: 0.15), SKAction.rotate(byAngle: 1, duration: 0.4)]),
                SKAction.group([SKAction.scale(to: 0.1, duration: 0.25), SKAction.fadeOut(withDuration: 0.25)]),
                SKAction.removeFromParent(),
            ]))
        }
        c.addChild(chest)
        c.setScale(scale)
        c.depth = .land
        c.glows = true
        return c
    }

    /// A parrot perched somewhere, bobbing to the beat and flapping on kicks.
    static func perchedParrot(scale: CGFloat) -> Critter {
        let frames = [ComicArt.parrot(frame: 0), ComicArt.parrot(frame: 1)]
        let sprite = SKSpriteNode(texture: frames[1], size: ComicArt.parrotSize)
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        let c = Critter { _, f in
            sprite.texture = frames[f.kick > 0.6 ? 0 : 1]
            sprite.yScale = 1 - 0.08 * CGFloat(max(0, 1 - (f.beat - floor(f.beat)) * 4))
        }
        c.addChild(sprite)
        c.setScale(scale)
        return c
    }
}
