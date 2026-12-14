import DJAnimatorCore
import SpriteKit

/// Halloween critters. Witches and dragons wear crew faces like the mermaids (see `Stage.updateSideFaces`):
/// their head is an "upper" node with the drawn head ("drawn"), the face sprite ("face") and the hat worn
/// over a crew face ("hat").
extension Critters {
    // MARK: Flyers with faces

    /// Builds the face-wearing head: drawn head, crew face slot (`side` tall) and a hat shown with a crew face.
    static func faceHead(drawn: SKSpriteNode, side: CGFloat, hat: SKSpriteNode?) -> SKNode {
        let upper = SKNode()
        upper.name = "upper"
        drawn.name = "drawn"
        upper.addChild(drawn)
        let face = SKSpriteNode(color: .clear, size: CGSize(width: side, height: side))
        face.name = "face"
        face.isHidden = true
        face.userData = ["side": side]
        upper.addChild(face)
        if let hat {
            hat.name = "hat"
            hat.isHidden = true
            upper.addChild(hat)
        }
        return upper
    }

    /// A witch flying across on her broom, bobbing to the beat and leaving a trail of sparkles.
    /// Wears a crew face when one is free (else her drawn green face).
    static func witchOnBroom(y: CGFloat, leftToRight: Bool, scale: CGFloat, duration: TimeInterval, color: Int) -> Critter {
        let flyer = SKNode()
        let broom = SKSpriteNode(texture: ComicArt.broom(), size: ComicArt.broomSize)
        broom.position = CGPoint(x: 10, y: 0)
        let rider = SKSpriteNode(texture: ComicArt.witchRider(color), size: ComicArt.witchRiderSize)
        rider.anchorPoint = CGPoint(x: 0.5, y: 0.25)
        rider.position = CGPoint(x: 30, y: -4)
        let hat = SKSpriteNode(texture: ComicArt.witchHat(color), size: ComicArt.witchHatSize)
        hat.anchorPoint = CGPoint(x: 0.5, y: 0.14)
        hat.setScale(0.75)
        hat.position = CGPoint(x: 0, y: 40)
        let drawn = SKSpriteNode(texture: ComicArt.witchFace(color), size: ComicArt.witchFaceSize)
        drawn.anchorPoint = CGPoint(x: 0.5, y: 0.3)
        let upper = faceHead(drawn: drawn, side: 110, hat: hat)
        upper.position = CGPoint(x: 26, y: 112)
        flyer.addChild(rider)
        flyer.addChild(broom)
        flyer.addChild(upper)
        let phase = Double.random(in: 0...2)
        let c = Critter { c, f in
            let b = CGFloat(f.beat + phase)
            flyer.position.y = 26 * sin(b * .pi * 0.5) + 8 * sin(b * .pi)
            flyer.zRotation = 0.08 * cos(b * .pi * 0.5)
            upper.zRotation = 0.12 * sin(b * .pi)
            c.t -= f.dt
            guard c.t <= 0, let parent = c.parent else { return }
            c.t = 0.06
            let spark = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 22, height: 22))
            spark.color = [NSColor.systemPurple, .systemGreen, .systemOrange, .white].randomElement()!
            spark.colorBlendFactor = 0.7
            spark.position = c.convert(CGPoint(x: -130, y: flyer.position.y + .random(in: -14...14)), to: parent)
            spark.zPosition = c.zPosition - 0.2
            spark.setScale(abs(c.yScale) * 1.4)
            parent.addChild(spark)
            spark.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: 0, y: -40, duration: 0.8), SKAction.fadeOut(withDuration: 0.8), SKAction.scale(to: 0.1, duration: 0.8)]),
                SKAction.removeFromParent(),
            ]))
        }
        c.kind = "witch"
        c.addChild(flyer)
        c.xScale = leftToRight ? scale : -scale
        c.yScale = scale
        let fromX: CGFloat = leftToRight ? -250 : Stage.canvas.width + 250
        c.position = CGPoint(x: fromX, y: y)
        c.run(SKAction.sequence([SKAction.moveTo(x: Stage.canvas.width + 250 - fromX, duration: duration), SKAction.removeFromParent()]))
        return c
    }

    /// A dragon gliding across with a crew face (wearing horns) on its neck, or its drawn head when no face
    /// is free. `breathe` makes it spit fire mid-flight.
    static func faceDragon(y: CGFloat, leftToRight: Bool, scale: CGFloat, duration: TimeInterval, breathe: Bool,
                           puff: @escaping (CGPoint, SKNode, CGFloat, CGFloat) -> Void) -> Critter {
        let body = SKSpriteNode(texture: ComicArt.dragonBodyHeadless(), size: ComicArt.dragonSize)
        let shoulder = CGPoint(x: 10, y: 24)
        func wing(dark: Bool) -> SKSpriteNode {
            let w = SKSpriteNode(texture: ComicArt.dragonWingSpread(dark: dark), size: ComicArt.dragonWingSize)
            w.anchorPoint = ComicArt.dragonWingRoot
            w.position = shoulder
            w.xScale = -1
            return w
        }
        let far = wing(dark: true), near = wing(dark: false)
        far.position = shoulder + CGPoint(x: 12, y: 4)
        far.zPosition = -0.1
        near.zPosition = 0.1
        let drawn = SKSpriteNode(texture: ComicArt.dragonHead(), size: ComicArt.dragonHeadSize)
        drawn.anchorPoint = CGPoint(x: 0.12, y: 0.4)
        let horns = SKSpriteNode(texture: ComicArt.dragonHorns(), size: ComicArt.hornsSize)
        horns.position = CGPoint(x: 0, y: 64)
        let upper = faceHead(drawn: drawn, side: 130, hat: horns)
        upper.position = CGPoint(x: 140, y: 64)
        let flyer = SKNode()
        flyer.addChild(far)
        flyer.addChild(body)
        flyer.addChild(upper)
        flyer.addChild(near)
        let c = Critter { _, f in
            let flap = cos(CGFloat(f.beat) * .pi)
            near.yScale = 0.25 + 0.75 * flap
            far.yScale = 0.2 + 0.7 * cos(CGFloat(f.beat) * .pi - 0.25)
            near.zRotation = -0.15 * flap
            flyer.position.y = -14 * flap
            upper.zRotation = 0.1 * sin(CGFloat(f.beat) * .pi * 0.5)
        }
        c.kind = "dragon"
        c.addChild(flyer)
        c.xScale = leftToRight ? scale : -scale
        c.yScale = scale
        let fromX: CGFloat = leftToRight ? -320 : Stage.canvas.width + 320
        c.position = CGPoint(x: fromX, y: y)
        var actions: [SKAction] = [SKAction.moveTo(x: Stage.canvas.width + 320 - fromX, duration: duration)]
        if breathe {
            let fire = SKAction.sequence([
                SKAction.wait(forDuration: duration * 0.4),
                SKAction.repeat(SKAction.sequence([
                    SKAction.run { [weak c] in
                        guard let c, let parent = c.parent else { return }
                        let mouth = c.convert(CGPoint(x: 230, y: 50 + flyer.position.y), to: parent)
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

    // MARK: Skeletons

    /// A dancing skeleton (origin at the feet), locked to the beat. `style` picks the dance; now and then
    /// the skull hops off the neck and back. `rise` makes it climb out of the ground first.
    static func skeletonDancer(scale: CGFloat, style: Int, rise: Bool = false) -> Critter {
        let legL = SKSpriteNode(texture: ComicArt.boneLimb(foot: true), size: ComicArt.boneLimbSize)
        let legR = SKSpriteNode(texture: ComicArt.boneLimb(foot: true), size: ComicArt.boneLimbSize)
        let ribs = SKSpriteNode(texture: ComicArt.ribcage(), size: ComicArt.ribcageSize)
        let armL = SKSpriteNode(texture: ComicArt.boneLimb(foot: false), size: ComicArt.boneLimbSize)
        let armR = SKSpriteNode(texture: ComicArt.boneLimb(foot: false), size: ComicArt.boneLimbSize)
        let skull = skeletonHead()
        let body = SKNode()
        for (leg, x) in [(legL, -14.0), (legR, 14.0)] {
            leg.anchorPoint = CGPoint(x: 0.5, y: 0.95)
            leg.position = CGPoint(x: x, y: 72)
            body.addChild(leg)
        }
        ribs.anchorPoint = CGPoint(x: 0.5, y: 0)
        ribs.position = CGPoint(x: 0, y: 58)
        body.addChild(ribs)
        skull.position = CGPoint(x: 0, y: 160)
        body.addChild(skull)
        for (arm, x) in [(armL, -30.0), (armR, 30.0)] {
            arm.anchorPoint = CGPoint(x: 0.5, y: 0.92)
            arm.position = CGPoint(x: x, y: 150)
            body.addChild(arm)
        }
        let phase = Double.random(in: 0...0.2)
        let c = Critter { c, f in
            let b = CGFloat(f.beat + phase)
            let p = b - floor(b)
            let e = 0.5 + 0.5 * CGFloat(f.energy)
            let s = sin(b * .pi)
            switch style % 3 {
            case 0: // jig: kick the legs in turn, arms flail
                let kickL = max(0, s), kickR = max(0, -s)
                legL.zRotation = -0.9 * kickL * e
                legR.zRotation = 0.9 * kickR * e
                armL.zRotation = -0.6 - 1.4 * kickR * e
                armR.zRotation = 0.6 + 1.4 * kickL * e
                body.position.y = 14 * abs(s) * e
                body.zRotation = 0.1 * s
            case 1: // arms up, hips sway
                armL.zRotation = -2.6 + 0.4 * s
                armR.zRotation = 2.6 + 0.4 * s
                legL.zRotation = 0.2 * s; legR.zRotation = 0.2 * s
                body.position.x = 12 * s * e
                body.zRotation = -0.12 * s
                body.position.y = 8 * pow(1 - p, 3) * e
            default: // the chicken: elbows out, bob
                armL.zRotation = -1.2 - 0.6 * abs(s)
                armR.zRotation = 1.2 + 0.6 * abs(s)
                legL.zRotation = -0.3 * abs(s); legR.zRotation = 0.3 * abs(s)
                body.position.y = 18 * pow(1 - p, 2) * e
                skull.zRotation = 0.3 * s
            }
            // Every 16 beats the skull hops off and lands back on the neck.
            let cycle = (f.beat + phase).truncatingRemainder(dividingBy: 16)
            if cycle < 1 {
                let u = CGFloat(cycle)
                skull.position.y = 160 + 120 * 4 * u * (1 - u)
                skull.zRotation = 2 * .pi * u
            } else if style % 3 != 2 {
                skull.position.y = 160
                skull.zRotation = 0.15 * sin(b * .pi * 0.5)
            } else {
                skull.position.y = 160
            }
            if c.flag { // rising out of the ground
                c.t += f.dt
                let u = min(1, c.t / 1.2)
                body.position.y = -220 * (1 - u) * (1 - u)
                if u >= 1 { c.flag = false }
            }
        }
        c.kind = "skeleton"
        c.depth = .land
        c.addChild(body)
        c.setScale(scale)
        if rise {
            c.flag = true
            body.position.y = -220
            let crop = SKCropNode()
            let mask = SKSpriteNode(color: .white, size: CGSize(width: 400, height: 600))
            mask.anchorPoint = CGPoint(x: 0.5, y: 0)
            crop.maskNode = mask
            body.removeFromParent()
            crop.addChild(body)
            c.addChild(crop)
        }
        return c
    }

    /// The skull of a skeleton (origin at the neck), named "upper" so it can wear a crew face instead
    /// (see `Critters.setFace`).
    static func skeletonHead() -> SKNode {
        let head = SKNode()
        head.name = "upper"
        let skull = SKSpriteNode(texture: ComicArt.skull(), size: ComicArt.skullSize)
        skull.name = "drawn"
        skull.anchorPoint = CGPoint(x: 0.5, y: 0.08)
        head.addChild(skull)
        let face = SKSpriteNode(color: .clear, size: CGSize(width: 104, height: 104))
        face.name = "face"
        face.position = CGPoint(x: 0, y: 46)
        face.zPosition = 0.1
        face.isHidden = true
        head.addChild(face)
        return head
    }

    /// A skeleton slumped on the floor of a hanging cage (origin at the cage floor): legs splayed,
    /// arms dangling, the head nodding along with the beat. Wears crew faces like the dancers.
    static func cagedSkeleton() -> Critter {
        let body = SKNode()
        let ribs = SKSpriteNode(texture: ComicArt.ribcage(), size: ComicArt.ribcageSize)
        ribs.anchorPoint = CGPoint(x: 0.5, y: 0)
        ribs.position = CGPoint(x: 0, y: 8)
        ribs.zPosition = 1
        var legs: [SKSpriteNode] = [], arms: [SKSpriteNode] = []
        for (x, a) in [(-14.0, -1.35), (14.0, 1.25)] {
            let leg = SKSpriteNode(texture: ComicArt.boneLimb(foot: true), size: ComicArt.boneLimbSize)
            leg.anchorPoint = CGPoint(x: 0.5, y: 0.95)
            leg.position = CGPoint(x: x, y: 22)
            leg.zRotation = a
            body.addChild(leg)
            legs.append(leg)
        }
        for x in [-30.0, 30.0] {
            let arm = SKSpriteNode(texture: ComicArt.boneLimb(foot: false), size: ComicArt.boneLimbSize)
            arm.anchorPoint = CGPoint(x: 0.5, y: 0.92)
            arm.position = CGPoint(x: x, y: 100)
            arm.zPosition = 2
            body.addChild(arm)
            arms.append(arm)
        }
        body.addChild(ribs)
        let head = skeletonHead()
        head.position = CGPoint(x: 0, y: 108)
        head.zPosition = 3
        body.addChild(head)
        let phase = Double.random(in: 0...1)
        let c = Critter { _, f in
            let b = CGFloat(f.beat + phase)
            let p = b - floor(b)
            let e = 0.4 + 0.6 * CGFloat(f.energy)
            head.zRotation = 0.22 - 0.25 * pow(1 - p, 3) * e
            arms[0].zRotation = -0.25 - 0.2 * sin(b * .pi) * e
            arms[1].zRotation = 0.25 - 0.2 * sin(b * .pi) * e
            legs[0].zRotation = -1.35 + 0.15 * max(0, sin(b * .pi)) * e
            legs[1].zRotation = 1.25 - 0.15 * max(0, -sin(b * .pi)) * e
        }
        c.kind = "skeleton"
        c.addChild(body)
        return c
    }

    // MARK: Spiders

    /// A big spider lowering itself on its thread from `drop` points above, bouncing to the beat,
    /// then climbing back up after `hang` seconds and disappearing.
    static func bigSpider(drop: CGFloat, scale: CGFloat, hang: TimeInterval) -> Critter {
        let spider = SKSpriteNode(texture: ComicArt.spider(frame: 0), size: ComicArt.spiderSize)
        spider.anchorPoint = CGPoint(x: 0.5, y: 96 / ComicArt.spiderSize.height) // top of the body: it hangs (and sways) from there
        let thread = SKShapeNode()
        thread.strokeColor = NSColor(white: 0.95, alpha: 0.85)
        thread.lineWidth = 2.5
        let c = Critter { c, f in
            c.t += f.dt
            let down: CGFloat
            if c.t < 1.5 { let u = c.t / 1.5; down = drop * (1 - (1 - u) * (1 - u)) }
            else if c.t < 1.5 + CGFloat(hang) { down = drop }
            else { let u = min(1, (c.t - 1.5 - CGFloat(hang)) / 1.2); down = drop * (1 - u * u) }
            let bounce = 24 * CGFloat(f.kick) + 10 * sin(CGFloat(f.beat) * .pi)
            spider.position.y = -down - bounce
            spider.texture = ComicArt.spider(frame: Int(f.beat * 2) % 2)
            spider.zRotation = 0.15 * sin(CGFloat(f.beat) * .pi * 0.5)
            let path = CGMutablePath()
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: 0, y: spider.position.y - 10)) // into the body (drawn behind it)
            thread.path = path
            if c.t > 2.7 + CGFloat(hang) { c.removeFromParent() }
        }
        c.addChild(thread)
        c.addChild(spider)
        c.setScale(scale)
        return c
    }

    /// A little spider scuttling from `from` to `to` in dashes: it shoots forward on every beat and almost
    /// stops in between (same average speed), legs flicking with the dash; then it's gone.
    static func crawlingSpider(from: CGPoint, to: CGPoint, scale: CGFloat, speed: CGFloat = 160) -> Critter {
        let spider = SKSpriteNode(texture: ComicArt.spider(frame: 0), size: ComicArt.spiderSize)
        let d = max(1, hypot(to.x - from.x, to.y - from.y))
        spider.zRotation = atan2(to.y - from.y, to.x - from.x) - .pi / 2
        let lag = Double.random(in: 0...0.12) // not all spiders dash at the exact same instant
        var legs: CGFloat = 0
        let c = Critter { c, f in
            let b = f.beat - lag
            let hit = CGFloat(pow(1 - (b - floor(b)), 3))
            let dash = 0.65 + 1.4 * hit * (0.6 + 0.4 * CGFloat(f.energy)) // averages ≈ 1, a short burst
            c.t += f.dt * speed * dash / d
            c.position = CGPoint(x: from.x + (to.x - from.x) * c.t, y: from.y + (to.y - from.y) * c.t)
            legs += f.dt * (4 + 26 * hit)
            spider.texture = ComicArt.spider(frame: Int(legs) % 2)
            spider.setScale(1 + 0.12 * hit)
            if c.t >= 1 { c.removeFromParent() }
        }
        c.accent = 0 // it has its own beat
        c.addChild(spider)
        c.setScale(scale)
        c.position = from
        return c
    }

    // MARK: Ghosts, pumpkins, birds

    /// A ghost drifting between `minX` and `maxX`, wobbling, see-through; now and then it vanishes and reappears.
    /// A ghost that only floats along (the stage moves it), wobbling and flapping its sheet on the beat.
    static func floatingGhost(scale: CGFloat, leftToRight: Bool) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.ghost(frame: 0), size: ComicArt.ghostSize)
        let c = Critter { _, f in
            let time = CGFloat(f.time)
            s.position.y = 30 * sin(time * 2.4)
            s.zRotation = 0.12 * sin(time * 3)
            s.texture = ComicArt.ghost(frame: Int(f.beat) % 2)
        }
        s.alpha = 0.9
        c.addChild(s)
        c.xScale = leftToRight ? scale : -scale
        c.yScale = scale
        return c
    }

    static func ghost(minX: CGFloat, maxX: CGFloat, y: CGFloat, scale: CGFloat) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.ghost(frame: 0), size: ComicArt.ghostSize)
        let phase = CGFloat.random(in: 0...6)
        let c = Critter { c, f in
            let time = CGFloat(f.time)
            c.position.x += c.dir * 50 * f.dt * (0.6 + CGFloat(f.energy))
            if c.position.x > maxX { c.dir = -1 } else if c.position.x < minX { c.dir = 1 }
            c.xScale = c.dir * abs(c.yScale)
            s.position.y = 30 * sin(time * 1.3 + phase) + 12 * CGFloat(f.kick)
            s.zRotation = 0.1 * sin(time * 2 + phase)
            s.texture = ComicArt.ghost(frame: Int(f.beat) % 2)
            c.t -= f.dt
            if c.t <= 0 {
                c.t = .random(in: 8...16)
                s.run(SKAction.sequence([SKAction.fadeAlpha(to: 0, duration: 0.6), SKAction.wait(forDuration: 1.5), SKAction.fadeAlpha(to: 0.85, duration: 0.8)]))
            }
        }
        c.t = .random(in: 4...10)
        s.alpha = 0.85
        c.addChild(s)
        c.setScale(scale)
        c.position = CGPoint(x: .random(in: minX...maxX), y: y)
        c.dir = Bool.random() ? 1 : -1
        c.glows = true
        return c
    }

    /// A glowing jack-o'-lantern: the candle inside flickers and flares with the kick.
    static func jackOLantern(kind: Int, scale: CGFloat) -> Critter {
        let p = SKSpriteNode(texture: ComicArt.pumpkin(kind), size: ComicArt.pumpkinSize)
        p.anchorPoint = CGPoint(x: 0.5, y: 0.03)
        let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 260, height: 260))
        glow.color = .orange
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.position = CGPoint(x: 0, y: 50)
        let seed = CGFloat.random(in: 0...10)
        let c = Critter { _, f in
            let time = CGFloat(f.time)
            glow.alpha = 0.35 + 0.1 * sin(time * 13 + seed) + 0.35 * CGFloat(f.kick)
            p.yScale = 1 + 0.06 * CGFloat(f.kick)
            p.xScale = 1 - 0.03 * CGFloat(f.kick)
        }
        c.depth = .land
        c.addChild(p)
        c.addChild(glow)
        c.setScale(scale)
        c.glows = true
        return c
    }

    /// A crow perched on something, bobbing; `caw` makes it open its beak (the scene shows the word).
    static func crow(scale: CGFloat, facingRight: Bool) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.crow(frame: 0), size: ComicArt.crowSize)
        s.anchorPoint = CGPoint(x: 0.45, y: 0.02)
        let c = Critter { c, f in
            let p = CGFloat(f.beat - floor(f.beat))
            s.yScale = 1 - 0.06 * pow(1 - p, 3)
            if c.t > 0 { c.t -= f.dt; s.texture = ComicArt.crow(frame: 1) } else { s.texture = ComicArt.crow(frame: 0) }
        }
        c.addChild(s)
        c.xScale = facingRight ? scale : -scale
        c.yScale = scale
        return c
    }

    static func caw(_ crow: Critter) { crow.t = 0.5 }

    /// An owl on a branch that blinks now and then and tilts its head with the beat.
    static func owl(scale: CGFloat) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.owl(blink: false), size: ComicArt.owlSize)
        s.anchorPoint = CGPoint(x: 0.5, y: 0.05)
        let c = Critter { c, f in
            s.zRotation = 0.15 * sin(CGFloat(f.beat) * .pi * 0.5)
            c.t -= f.dt
            if c.t <= 0 { c.t = .random(in: 1.5...4) }
            s.texture = ComicArt.owl(blink: c.t < 0.15)
        }
        c.addChild(s)
        c.setScale(scale)
        return c
    }

    // MARK: Magic

    /// A cauldron on logs, bubbling green: bubbles rise and pop on the beat, the brew glows.
    static func cauldron(scale: CGFloat) -> Critter {
        let pot = SKSpriteNode(texture: ComicArt.cauldron(), size: ComicArt.cauldronSize)
        pot.anchorPoint = CGPoint(x: 0.5, y: 0)
        let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 320, height: 220))
        glow.color = ComicArt.Spooky.slime
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.position = CGPoint(x: 0, y: 150)
        let flames = (0..<3).map { i -> SKSpriteNode in
            let fl = SKSpriteNode(texture: ComicArt.flame(), size: ComicArt.flameSize)
            fl.anchorPoint = CGPoint(x: 0.5, y: 0.05)
            fl.position = CGPoint(x: CGFloat(i - 1) * 40, y: 6)
            fl.setScale(0.8)
            return fl
        }
        var lastBeat = -1
        let c = Critter { c, f in
            let time = CGFloat(f.time)
            glow.alpha = 0.3 + 0.3 * CGFloat(f.kick) + 0.05 * sin(time * 9)
            for (i, fl) in flames.enumerated() {
                fl.yScale = 0.7 + 0.15 * sin(time * 15 + CGFloat(i) * 2) + 0.3 * CGFloat(f.kick)
            }
            let beat = Int(f.beat * 2)
            guard beat != lastBeat else { return }
            lastBeat = beat
            let bubble = SKSpriteNode(texture: ComicArt.slimeBubble(), size: ComicArt.slimeBubbleSize)
            bubble.position = CGPoint(x: .random(in: -70...70), y: 128)
            bubble.setScale(0.4)
            c.addChild(bubble)
            bubble.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: .random(in: -20...20), y: .random(in: 40...110), duration: 0.6), SKAction.scale(to: .random(in: 0.8...1.4), duration: 0.6)]),
                SKAction.group([SKAction.scale(to: 1.8, duration: 0.08), SKAction.fadeOut(withDuration: 0.08)]),
                SKAction.removeFromParent(),
            ]))
        }
        c.depth = .land
        for fl in flames { c.addChild(fl) }
        c.addChild(pot)
        c.addChild(glow)
        c.setScale(scale)
        c.glows = true
        return c
    }

    /// Will-o'-the-wisps / fireflies: soft glowing dots drifting around `area`, pulsing on the beat.
    static func wisps(count: Int, area: CGRect, color: NSColor) -> Critter {
        let dots = (0..<count).map { _ -> (SKSpriteNode, CGPoint, CGFloat) in
            let d = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 46, height: 46))
            d.color = color
            d.colorBlendFactor = 1
            d.blendMode = .add
            let home = CGPoint(x: .random(in: area.minX...area.maxX), y: .random(in: area.minY...area.maxY))
            d.position = home
            return (d, home, .random(in: 0...6))
        }
        let c = Critter { _, f in
            let time = CGFloat(f.time)
            let p = CGFloat(f.beat - floor(f.beat))
            for (d, home, ph) in dots {
                d.position = home + CGPoint(x: 40 * sin(time * 0.7 + ph), y: 26 * sin(time * 1.1 + ph * 2))
                d.alpha = 0.35 + 0.4 * (0.5 + 0.5 * sin(time * 3 + ph)) + 0.3 * pow(1 - p, 3)
                d.setScale(0.8 + 0.5 * CGFloat(f.kick))
            }
        }
        for (d, _, _) in dots { c.addChild(d) }
        c.glows = true
        return c
    }

    /// A soft light (torch, candle, lava glow) that flickers and breathes with the kick. Additive, so put it
    /// above the gloom (z ≈ 475) to make the spot light up.
    static func light(color: NSColor, radius: CGFloat, strength: CGFloat = 0.55) -> Critter {
        let g = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: radius * 2, height: radius * 2))
        g.color = color
        g.colorBlendFactor = 1
        g.blendMode = .add
        let seed = CGFloat.random(in: 0...10)
        let c = Critter { _, f in
            let time = CGFloat(f.time)
            g.alpha = strength * (0.8 + 0.1 * sin(time * 11 + seed) + 0.07 * sin(time * 23 + seed)) + 0.25 * strength * CGFloat(f.kick)
        }
        c.addChild(g)
        c.glows = true
        return c
    }

    /// A tall flame (hell's fires), licking up on every beat.
    static func bigFlame(scale: CGFloat) -> Critter {
        let flames = (0..<3).map { i -> SKSpriteNode in
            let fl = SKSpriteNode(texture: ComicArt.flame(), size: ComicArt.flameSize)
            fl.anchorPoint = CGPoint(x: 0.5, y: 0.04)
            fl.position = CGPoint(x: CGFloat(i - 1) * 22, y: 0)
            fl.setScale(i == 1 ? 1.6 : 1.1)
            return fl
        }
        let seed = CGFloat.random(in: 0...10)
        let c = Critter { _, f in
            let time = CGFloat(f.time)
            let b = CGFloat(f.beat), hit = pow(1 - (b - floor(b)), 2)
            for (i, fl) in flames.enumerated() {
                let base: CGFloat = i == 1 ? 1.6 : 1.1
                fl.yScale = base * (0.8 + 0.12 * sin(time * 13 + seed + CGFloat(i)) + 0.45 * hit * (0.5 + CGFloat(f.energy)))
                fl.zRotation = 0.12 * sin(time * 5 + seed + CGFloat(i))
            }
        }
        for fl in flames { c.addChild(fl) }
        c.setScale(scale)
        c.glows = true
        return c
    }

    /// Swings `node` around its anchor like a pendulum, in time with the music (chandeliers, chains, cages).
    static func swinging(_ node: SKNode, amplitude: CGFloat, beatsPerSwing: Double = 2) -> Critter {
        let c = Critter { _, f in
            node.zRotation = amplitude * (0.5 + CGFloat(f.energy)) * sin(CGFloat(f.beat / beatsPerSwing) * .pi)
        }
        c.addChild(node)
        return c
    }
}

extension Critters {
    /// The devil stomps out of the flames on his goat legs (one step per beat), tail whipping, stops,
    /// thrusts his trident up and laughs (`onLaugh` with his mouth position), then stomps off again.
    static func devil(fromLeft: Bool, groundY: CGFloat, scale: CGFloat, onLaugh: @escaping (CGPoint) -> Void) -> Critter {
        let body = SKSpriteNode(texture: ComicArt.devil(), size: ComicArt.devilSize)
        body.anchorPoint = CGPoint(x: 0.5, y: 0)
        body.position = CGPoint(x: 0, y: 96)
        let legs = [-34.0, 30.0].map { x -> SKSpriteNode in
            let l = SKSpriteNode(texture: ComicArt.devilLeg(), size: ComicArt.devilLegSize)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.95)
            l.position = CGPoint(x: x, y: 118)
            l.zPosition = -0.1
            return l
        }
        let tail = SKSpriteNode(texture: ComicArt.devilTail(), size: ComicArt.devilTailSize)
        tail.anchorPoint = CGPoint(x: 0.97, y: 0.42)
        tail.position = CGPoint(x: -70, y: 130)
        tail.zPosition = -0.2
        let farArm = SKSpriteNode(texture: ComicArt.devilArm(), size: ComicArt.devilArmSize)
        farArm.anchorPoint = CGPoint(x: 0.5, y: 0.9)
        farArm.position = CGPoint(x: -64, y: 300)
        farArm.zPosition = -0.05
        let nearArm = SKSpriteNode(texture: ComicArt.devilArm(), size: ComicArt.devilArmSize)
        nearArm.anchorPoint = CGPoint(x: 0.5, y: 0.9)
        nearArm.position = CGPoint(x: 70, y: 300)
        nearArm.zPosition = 0.1
        let trident = SKSpriteNode(texture: ComicArt.trident(), size: ComicArt.tridentSize)
        trident.anchorPoint = CGPoint(x: 0.5, y: 0.3)
        trident.position = CGPoint(x: 0, y: 14)
        trident.zPosition = -0.01
        nearArm.addChild(trident)
        let walkX: CGFloat = fromLeft ? 420 : Stage.canvas.width - 420
        let offX: CGFloat = fromLeft ? -280 : Stage.canvas.width + 280
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            let p = b - floor(b)
            let stomp = c.t != 1
            let s = sin(b * .pi)
            legs[0].zRotation = stomp ? 0.4 * s : 0
            legs[1].zRotation = stomp ? -0.4 * s : 0
            let lift: CGFloat = stomp ? 12 * abs(s) : 6 * pow(1 - p, 2)
            body.position.y = 96 + lift
            tail.zRotation = 0.35 * sin(b * .pi * 0.5) + 0.2 * CGFloat(f.kick)
            tail.position.y = 130 + lift
            if stomp {
                nearArm.zRotation = -0.2 + 0.35 * s
                farArm.zRotation = 0.1 - 0.35 * s
                body.zRotation = -0.03
            } else {
                // Trident thrust up on every beat, the other arm on the hip, shaking with laughter.
                let shake = 0.05 * sin(CGFloat(f.time) * 34)
                nearArm.zRotation = 2.9 + 0.25 * pow(1 - p, 3)
                farArm.zRotation = -0.6
                body.zRotation = shake
            }
            nearArm.position.y = 300 + lift
            farArm.position.y = 300 + lift
            trident.zRotation = stomp ? 0 : .pi // tines up either way
        }
        c.kind = "devil"
        c.addChild(tail)
        legs.forEach(c.addChild)
        c.addChild(farArm)
        c.addChild(body)
        c.addChild(nearArm)
        c.xScale = fromLeft ? scale : -scale
        c.yScale = scale
        c.position = CGPoint(x: offX, y: groundY)
        c.run(SKAction.sequence([
            SKAction.moveTo(x: walkX, duration: 3),
            SKAction.run { [weak c] in
                c?.t = 1
                if let c { onLaugh(c.position + CGPoint(x: (fromLeft ? 1 : -1) * 20 * scale, y: 360 * scale)) }
            },
            SKAction.wait(forDuration: 3),
            SKAction.run { [weak c] in
                guard let c else { return }
                c.t = 2
                c.xScale = -c.xScale
            },
            SKAction.moveTo(x: offX, duration: 3),
            SKAction.removeFromParent(),
        ]))
        c.depth = .land
        return c
    }
}
