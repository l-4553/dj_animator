import DJAnimatorCore
import SpriteKit

/// More critters: campfires, horses, sea lions, a sea serpent, a phoenix, a pirate monkey, the forest troll, sky stuff.
extension Critters {
    // MARK: Campfire

    /// Logs with layered flickering flames, sparks and smoke. `flag` = burning; starts unlit when `lit` is false.
    /// `light(_:)` sets it burning, it goes out by itself after a while.
    static func campfire(scale: CGFloat, lit: Bool) -> Critter {
        let logs = SKSpriteNode(texture: ComicArt.logs(), size: ComicArt.logsSize)
        logs.anchorPoint = CGPoint(x: 0.5, y: 0)
        let flames = SKNode()
        flames.position = CGPoint(x: 0, y: 20)
        flames.zPosition = 0.1
        let parts: [(CGFloat, CGFloat, CGFloat)] = [(-26, 1.1, 0.0), (24, 1.15, 1.7), (0, 1.8, 3.1)] // x, size, phase
        let sprites = parts.map { x, k, _ -> SKSpriteNode in
            let f = SKSpriteNode(texture: ComicArt.flame(), size: ComicArt.flameSize)
            f.anchorPoint = CGPoint(x: 0.5, y: 0.05)
            f.position.x = x
            f.setScale(k)
            flames.addChild(f)
            return f
        }
        var size: CGFloat = lit ? 1 : 0
        let c = Critter { c, f in
            let time = CGFloat(f.time)
            if c.flag { c.t -= f.dt; if c.t <= 0 { c.flag = false } }
            size += ((c.flag ? 1 : 0) - size) * min(1, f.dt * (c.flag ? 1.2 : 0.6))
            flames.isHidden = size < 0.03
            for (i, s) in sprites.enumerated() {
                let (_, k, ph) = parts[i]
                let flick = 0.85 + 0.15 * sin(time * 15 + ph) + 0.08 * sin(time * 27 + ph)
                s.yScale = k * size * (flick * (0.8 + 0.5 * CGFloat(f.energy)) + 0.3 * CGFloat(f.kick))
                s.xScale = k * size * (0.9 + 0.1 * sin(time * 9 + ph))
                s.zRotation = 0.12 * sin(time * 4 + ph)
            }
            guard size > 0.5, Double.random(in: 0...1) < Double(f.dt) * (4 + 6 * Double(f.energy)) else { return }
            // Sparks and a puff of smoke now and then.
            let spark = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 18, height: 18))
            spark.color = [NSColor.systemOrange, NSColor.systemYellow].randomElement()!
            spark.colorBlendFactor = 0.8
            spark.position = CGPoint(x: .random(in: -20...20), y: 80)
            spark.zPosition = 0.2
            c.addChild(spark)
            spark.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: .random(in: -50...50), y: .random(in: 90...170), duration: 1),
                                SKAction.scale(to: 0.2, duration: 1), SKAction.fadeOut(withDuration: 1)]),
                SKAction.removeFromParent(),
            ]))
            if Bool.random() {
                let smoke = SKSpriteNode(texture: ComicArt.puff(), size: ComicArt.puffSize)
                smoke.color = NSColor(white: 0.45, alpha: 1)
                smoke.colorBlendFactor = 0.7
                smoke.alpha = 0.5
                smoke.setScale(0.25)
                smoke.position = CGPoint(x: 0, y: 140)
                smoke.zPosition = -0.1
                c.addChild(smoke)
                smoke.run(SKAction.sequence([
                    SKAction.group([SKAction.moveBy(x: .random(in: -30...60), y: 160, duration: 2.2),
                                    SKAction.scale(to: 0.7, duration: 2.2), SKAction.fadeOut(withDuration: 2.2)]),
                    SKAction.removeFromParent(),
                ]))
            }
        }
        c.kind = "campfire"
        c.flag = lit
        c.t = lit ? .random(in: 30...60) : 0
        c.addChild(logs)
        c.addChild(flames)
        c.setScale(scale)
        c.depth = .land
        c.glows = true
        return c
    }

    static func light(_ fire: Critter) {
        fire.flag = true
        fire.t = .random(in: 25...50)
    }

    // MARK: Castle grounds

    /// A horse trotting back and forth on the meadow, bobbing with the beat; rears up when `flag` is set.
    static func horse(kind: Int, minX: CGFloat, maxX: CGFloat, y: CGFloat, scale: CGFloat) -> Critter {
        let body = SKNode()
        let legs = (0..<4).map { i -> SKSpriteNode in
            let l = SKSpriteNode(texture: ComicArt.horseLeg(kind), size: ComicArt.horseLegSize)
            l.anchorPoint = CGPoint(x: 0.5, y: 0.92)
            l.position = CGPoint(x: [-80.0, -60, 40, 60][i], y: 74)
            l.zPosition = i % 2 == 0 ? -0.1 : 0.1
            body.addChild(l)
            return l
        }
        let horse = SKSpriteNode(texture: ComicArt.horse(kind), size: ComicArt.horseSize)
        horse.anchorPoint = CGPoint(x: 0.5, y: 0)
        horse.position = CGPoint(x: 0, y: 4)
        body.addChild(horse)
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            if c.flag { return } // rearing (action)
            // Walks most of the time, grazes now and then.
            c.t -= f.dt
            if c.t <= 0 { c.t = .random(in: 3...9); c.mode = c.mode == 0 ? 1 : 0 }
            let moving = c.mode == 0
            if moving {
                c.position.x += c.dir * f.dt * 70 * scale * (0.7 + CGFloat(f.energy))
                if c.position.x > maxX { c.dir = -1 } else if c.position.x < minX { c.dir = 1 }
            }
            c.xScale = c.dir * abs(c.yScale)
            let s = sin(b * .pi * 2)
            for (i, l) in legs.enumerated() { l.zRotation = moving ? 0.4 * s * (i % 2 == 0 ? 1 : -1) * (i < 2 ? 1 : -1) : 0 }
            body.position.y = moving ? abs(s) * 8 : 0
            horse.zRotation = moving ? 0.02 * s : -0.12 + 0.04 * sin(b * .pi) // graze: head down, nibbling
        }
        c.addChild(body)
        c.setScale(scale)
        c.position = CGPoint(x: .random(in: minX...maxX), y: y)
        c.dir = Bool.random() ? 1 : -1
        c.t = .random(in: 1...5)
        c.depth = .land
        return c
    }

    /// Horse rears up and neighs.
    static func rear(_ horse: Critter, say: (CGPoint) -> Void) {
        guard !horse.flag else { return }
        horse.flag = true
        say(horse.position + CGPoint(x: 0, y: 200 * abs(horse.yScale)))
        horse.run(SKAction.sequence([
            SKAction.rotate(toAngle: 0.5 * (horse.xScale > 0 ? 1 : -1), duration: 0.25),
            SKAction.wait(forDuration: 0.9),
            SKAction.rotate(toAngle: 0, duration: 0.3),
            SKAction.run { horse.flag = false },
        ]))
    }

    /// The forest troll stomps out of the forest on the beat, roars, and stomps back. `onRoar` is called once.
    static func troll(fromLeft: Bool, groundY: CGFloat, scale: CGFloat, onRoar: @escaping (CGPoint) -> Void) -> Critter {
        let body = SKSpriteNode(texture: ComicArt.troll(), size: ComicArt.trollSize)
        body.anchorPoint = CGPoint(x: 0.5, y: 0)
        body.position = CGPoint(x: 0, y: 80)
        let legs = [-44.0, 40.0].map { x -> SKSpriteNode in
            let l = SKSpriteNode(texture: ComicArt.trollLeg(), size: ComicArt.trollLegSize)
            l.anchorPoint = CGPoint(x: 0.4, y: 0.95)
            l.position = CGPoint(x: x, y: 104)
            l.zPosition = -0.1
            return l
        }
        // Long arms hanging from the shoulders: the far one behind the body, the near one in front.
        let arms = [(false, CGPoint(x: -8, y: 272), CGFloat(0.1)), (true, CGPoint(x: -62, y: 288), -0.2)].map { back, at, z -> SKSpriteNode in
            let a = SKSpriteNode(texture: ComicArt.trollArm(back: back), size: ComicArt.trollArmSize)
            a.anchorPoint = ComicArt.trollArmRoot
            a.position = at
            a.zPosition = z
            return a
        }
        let near = arms[0], far = arms[1]
        let walkX: CGFloat = fromLeft ? 380 : Stage.canvas.width - 380
        let offX: CGFloat = fromLeft ? -260 : Stage.canvas.width + 260
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            let p = b - floor(b)
            // Phase (c.t): 0 walk in, 1 roar, 2 walk out.
            let stomp = c.t != 1
            let s = sin(b * .pi)
            legs[0].zRotation = stomp ? 0.35 * s : 0
            legs[1].zRotation = stomp ? -0.35 * s : 0
            let lift: CGFloat = stomp ? 10 * abs(s) : 0
            body.position.y = 80 + lift
            body.yScale = 1 - 0.05 * CGFloat(f.kick)
            if stomp {
                // Arms swing against the legs, a little forward (he's hunched).
                near.zRotation = 0.15 - 0.4 * s
                far.zRotation = 0.15 + 0.4 * s
                body.zRotation = -0.04
            } else {
                // Roar: both arms thrown up behind the head (so the face stays visible), claws out, shaking.
                let shake = 0.08 * sin(CGFloat(f.time) * 30) * max(0, 1 - p)
                near.zRotation = 3.5 + shake
                far.zRotation = 3.15 - shake
                body.zRotation = 0.06 * sin(CGFloat(f.time) * 30) * max(0, 1 - p)
            }
            for (a, base) in [(near, CGPoint(x: -8, y: 272)), (far, CGPoint(x: -62, y: 288))] {
                a.position = CGPoint(x: base.x, y: base.y + lift)
            }
        }
        c.kind = "troll"
        legs.forEach(c.addChild)
        c.addChild(far)
        c.addChild(body)
        c.addChild(near)
        c.xScale = fromLeft ? scale : -scale
        c.yScale = scale
        c.position = CGPoint(x: offX, y: groundY)
        c.run(SKAction.sequence([
            SKAction.moveTo(x: walkX, duration: 3),
            SKAction.run { [weak c] in
                c?.t = 1
                if let c { onRoar(c.position + CGPoint(x: 0, y: 360 * scale)) }
            },
            SKAction.wait(forDuration: 2.5),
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

    // MARK: Sea

    /// A sea lion sitting on a rock, balancing a beach ball on its nose to the beat. `flag` triggers a flip.
    /// It barks ("OINK!") every couple of bars via `bark`.
    static func seaLion(scale: CGFloat, bark: @escaping (CGPoint, SKNode) -> Void) -> Critter {
        let rock = SKSpriteNode(texture: ComicArt.rock(), size: ComicArt.rockSize)
        rock.anchorPoint = CGPoint(x: 0.5, y: 0)
        rock.setScale(0.8)
        let lion = SKNode()
        lion.position = CGPoint(x: 0, y: 84)
        let sprite = SKSpriteNode(texture: ComicArt.seaLion(), size: ComicArt.seaLionSize)
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        lion.addChild(sprite)
        let flipper = SKSpriteNode(texture: ComicArt.flipper(), size: ComicArt.flipperSize)
        flipper.anchorPoint = CGPoint(x: 0.08, y: 0.5)
        flipper.position = CGPoint(x: 20, y: 90)
        flipper.zPosition = 0.1
        lion.addChild(flipper)
        let ball = SKSpriteNode(texture: ComicArt.beachBall(), size: ComicArt.ballSize)
        ball.zPosition = 0.2
        lion.addChild(ball)
        let nose = CGPoint(x: 78, y: 186)
        var lastBar = -1
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            let p = b - floor(b)
            // Ball bounces off the nose on every beat, spinning; the head nods into it.
            let trick = Int(f.beat / 8) % 3
            switch trick {
            case 0: // bounce on the nose
                ball.position = nose + CGPoint(x: 0, y: 26 + 70 * sin(.pi * p))
                ball.zRotation -= f.dt * 6
                sprite.zRotation = -0.06 * (1 - p)
            case 1: // juggle between nose and flipper
                let side = Int(f.beat) % 2 == 0
                let from = side ? nose : CGPoint(x: 90, y: 110), to = side ? CGPoint(x: 90, y: 110) : nose
                ball.position = from + (to - from) * p + CGPoint(x: 0, y: 26 + 90 * sin(.pi * p))
                ball.zRotation += f.dt * 5
                sprite.zRotation = 0.05 * sin(.pi * b)
            default: // balance perfectly still, clapping
                ball.position = nose + CGPoint(x: 0, y: 26)
                ball.zRotation += f.dt * 12
                sprite.zRotation = 0.03 * sin(.pi * b * 2)
            }
            flipper.zRotation = trick == 2 ? 0.9 * abs(sin(.pi * b * 2)) - 0.2 : 0.3 * sin(.pi * b) - 0.2
            if !c.flag { lion.position.y = 84 + 4 * abs(sin(.pi * b)) }
            let bar = Int(f.beat / 4)
            if bar != lastBar {
                lastBar = bar
                if bar % 2 == 0, let parent = c.parent { bark(c.convert(CGPoint(x: 80, y: 330), to: parent), parent) }
            }
        }
        c.kind = "sealion"
        c.addChild(rock)
        c.addChild(lion)
        let foam = SKSpriteNode(texture: ComicArt.foam(), size: ComicArt.foamSize)
        foam.position = CGPoint(x: 0, y: 12)
        foam.zPosition = 1
        c.addChild(foam)
        c.setScale(scale)
        c.depth = .sea
        return c
    }

    /// The sea lion does a backflip off its rock and lands back on it.
    static func seaLionFlip(_ c: Critter) {
        guard !c.flag, let lion = c.children.first(where: { $0.position.y > 50 }) else { return }
        c.flag = true
        lion.run(SKAction.sequence([
            SKAction.group([
                SKAction.sequence([SKAction.moveBy(x: 0, y: 160, duration: 0.35), SKAction.moveBy(x: 0, y: -160, duration: 0.35)]),
                SKAction.rotate(byAngle: .pi * 2, duration: 0.7),
            ]),
            SKAction.run { lion.zRotation = 0; c.flag = false },
        ]))
    }

    /// A sea serpent swimming across: humps rolling through the water and the head rising and dipping.
    static func seaSerpent(y: CGFloat, leftToRight: Bool, scale: CGFloat, duration: TimeInterval) -> Critter {
        let swim = SKNode()
        let head = SKSpriteNode(texture: ComicArt.serpentHead(), size: ComicArt.serpentHeadSize)
        head.anchorPoint = CGPoint(x: 0.25, y: 0)
        swim.addChild(head)
        let humps = (1...3).map { i -> SKSpriteNode in
            let h = SKSpriteNode(texture: ComicArt.serpentHump(), size: ComicArt.humpSize)
            h.anchorPoint = CGPoint(x: 0.5, y: 0)
            h.position.x = -CGFloat(i) * 170
            swim.addChild(h)
            return h
        }
        let (crop, _) = inWater(swim, foamWidth: 0)
        let foams = ([0.0, -170, -340, -510] as [CGFloat]).map { x -> SKSpriteNode in
            let f = SKSpriteNode(texture: ComicArt.foam(), size: ComicArt.foamSize)
            f.xScale = 0.6
            f.yScale = 0.8
            f.position = CGPoint(x: x, y: -2)
            f.zPosition = 1
            return f
        }
        let c = Critter { _, f in
            let b = CGFloat(f.beat)
            head.position.y = -40 + 30 * sin(b * .pi * 0.5)
            head.zRotation = 0.08 * sin(b * .pi)
            for (i, h) in humps.enumerated() {
                let s = sin(b * .pi * 0.5 - CGFloat(i + 1) * 0.9)
                h.position.y = -60 + 60 * max(0, s)
                foams[i + 1].alpha = max(0, s)
            }
        }
        c.addChild(crop)
        foams.forEach(c.addChild)
        c.xScale = leftToRight ? scale : -scale
        c.yScale = scale
        let fromX: CGFloat = leftToRight ? -200 : Stage.canvas.width + 200
        c.position = CGPoint(x: fromX, y: y)
        c.run(SKAction.sequence([
            SKAction.moveTo(x: leftToRight ? Stage.canvas.width + 800 : -800, duration: duration),
            SKAction.removeFromParent(),
        ]))
        c.depth = .sea
        return c
    }

    // MARK: Sky

    /// A phoenix flying across with a trail of embers.
    static func phoenix(y: CGFloat, leftToRight: Bool, scale: CGFloat, duration: TimeInterval) -> Critter {
        let frames = [ComicArt.phoenix(frame: 0), ComicArt.phoenix(frame: 1)]
        let bird = SKSpriteNode(texture: frames[0], size: ComicArt.phoenixSize)
        let c = Critter { c, f in
            bird.texture = frames[Int(f.beat * 2) % 2]
            bird.position.y = 16 * sin(CGFloat(f.beat) * .pi)
            c.t -= f.dt
            guard c.t <= 0, let parent = c.parent else { return }
            c.t = 0.05
            let ember = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 22, height: 22))
            ember.color = [NSColor.systemOrange, NSColor.systemYellow, NSColor.systemRed].randomElement()!
            ember.colorBlendFactor = 0.8
            ember.position = c.convert(CGPoint(x: -60, y: bird.position.y + .random(in: -20...20)), to: parent)
            ember.zPosition = c.zPosition - 0.1
            parent.addChild(ember)
            ember.run(SKAction.sequence([
                SKAction.group([SKAction.moveBy(x: 0, y: -60, duration: 0.8), SKAction.fadeOut(withDuration: 0.8), SKAction.scale(to: 0.2, duration: 0.8)]),
                SKAction.removeFromParent(),
            ]))
        }
        c.addChild(bird)
        c.xScale = leftToRight ? scale : -scale
        c.yScale = scale
        let fromX: CGFloat = leftToRight ? -200 : Stage.canvas.width + 200
        c.position = CGPoint(x: fromX, y: y)
        c.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveTo(x: Stage.canvas.width + 200 - fromX, duration: duration),
                SKAction.sequence([SKAction.moveBy(x: 0, y: 80, duration: duration / 2), SKAction.moveBy(x: 0, y: -80, duration: duration / 2)]),
            ]),
            SKAction.removeFromParent(),
        ]))
        c.glows = true
        return c
    }

    /// A shooting star streaking down across the sky.
    static func shootingStar(from: CGPoint, leftToRight: Bool) -> SKNode {
        let s = SKSpriteNode(texture: ComicArt.shootingStar(), size: ComicArt.shootingStarSize)
        s.anchorPoint = CGPoint(x: 0.92, y: 0.5)
        let dir: CGFloat = leftToRight ? 1 : -1
        let angle: CGFloat = -0.45
        s.xScale = dir
        s.zRotation = angle * dir
        s.position = from
        s.alpha = 0
        let d = CGFloat.random(in: 500...800)
        s.run(SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: dir * d * cos(angle), y: d * sin(angle), duration: 0.9),
                SKAction.sequence([SKAction.fadeIn(withDuration: 0.1), SKAction.wait(forDuration: 0.5), SKAction.fadeOut(withDuration: 0.3)]),
            ]),
            SKAction.removeFromParent(),
        ]))
        return s
    }

    /// A drifting bank of fog that breathes with the music.
    static func fogBank(minX: CGFloat, maxX: CGFloat, alpha: CGFloat, speed: CGFloat) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.fog(), size: ComicArt.fogSize)
        s.alpha = alpha
        let phase = CGFloat.random(in: 0...6)
        let c = Critter { c, f in
            c.position.x += c.dir * speed * f.dt * (1 + CGFloat(f.energy))
            if c.position.x > maxX + 400 { c.position.x = minX - 400 } else if c.position.x < minX - 400 { c.position.x = maxX + 400 }
            s.alpha = alpha * (0.75 + 0.25 * sin(CGFloat(f.time) * 0.6 + phase))
            s.yScale = 1 + 0.08 * sin(CGFloat(f.beat) * .pi * 0.5 + phase)
        }
        c.dir = Bool.random() ? 1 : -1
        c.addChild(s)
        return c
    }

    // MARK: Island

    /// A pirate monkey sitting in a palm, bobbing to the beat; `throwCoconut` makes it toss one.
    static func monkey(scale: CGFloat) -> Critter {
        let frames = [ComicArt.monkey(frame: 0), ComicArt.monkey(frame: 1)]
        let sprite = SKSpriteNode(texture: frames[0], size: ComicArt.monkeySize)
        sprite.anchorPoint = CGPoint(x: 0.5, y: 0)
        let c = Critter { c, f in
            let p = CGFloat(f.beat - floor(f.beat))
            sprite.texture = frames[(f.kick > 0.5 || c.flag) ? 1 : 0]
            sprite.position.y = 8 * sin(.pi * p)
            sprite.zRotation = 0.1 * sin(CGFloat(f.beat) * .pi)
        }
        c.kind = "monkey"
        c.addChild(sprite)
        c.setScale(scale)
        return c
    }

    /// The monkey throws a coconut at `target` (in the monkey's parent's coordinates).
    static func throwCoconut(_ monkey: Critter, at target: CGPoint, hit: @escaping (CGPoint) -> Void) {
        guard let parent = monkey.parent else { return }
        monkey.flag = true
        monkey.run(SKAction.sequence([SKAction.wait(forDuration: 0.4), SKAction.run { monkey.flag = false }]))
        let nut = SKSpriteNode(texture: ComicArt.coconut(), size: ComicArt.coconutSize)
        let start = monkey.convert(CGPoint(x: 0, y: 110), to: parent)
        nut.position = start
        nut.zPosition = monkey.zPosition + 50
        nut.setScale(abs(monkey.yScale) * 1.4)
        parent.addChild(nut)
        let dur: TimeInterval = 0.8
        nut.run(SKAction.sequence([
            SKAction.group([
                SKAction.customAction(withDuration: dur) { n, t in
                    let u = CGFloat(t) / CGFloat(dur)
                    n.position = CGPoint(x: start.x + (target.x - start.x) * u, y: start.y + (target.y - start.y) * u + 160 * 4 * u * (1 - u))
                },
                SKAction.rotate(byAngle: -8, duration: dur),
            ]),
            SKAction.run { hit(target) },
            SKAction.removeFromParent(),
        ]))
    }
}
