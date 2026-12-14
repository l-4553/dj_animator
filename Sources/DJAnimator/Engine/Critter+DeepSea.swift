import DJAnimatorCore
import SpriteKit

/// The people and animals of the Tiefsee act. The taxi driver and the submarine's captain wear crew faces.
extension Critters {
    private static func part(_ t: SKTexture, _ size: CGSize, anchor: CGPoint = CGPoint(x: 0.5, y: 0), at p: CGPoint = .zero, z: CGFloat = 0) -> SKSpriteNode {
        let s = SKSpriteNode(texture: t, size: size)
        s.anchorPoint = anchor
        s.position = p
        s.zPosition = z
        return s
    }

    /// 1 right on the beat, falling to 0 before the next one.
    private static func hit(_ beat: Double, _ power: CGFloat = 2) -> CGFloat { pow(1 - CGFloat(beat - floor(beat)), power) }

    // MARK: People

    /// An everyday resident: random species, color, clothes and hat, each with its own way of dancing.
    /// `flag` = walking (the scene moves it); `mode` 0 = dancing, 1 = cheering, 2 = eating, 3 = playing music, 4 = panicking.
    static func resident(scale: CGFloat, look: Int = .random(in: 0..<100_000), holding: SKSpriteNode? = nil) -> Critter {
        // Scrambled, so neighbouring numbers give very different people.
        let look = Int((UInt64(look) &* 0x9E37_79B9_7F4A_7C15) >> 40)
        let species = look % 6, skin = look / 6 % 8, outfit = look / 48 % 6, hat = look / 288 % 6
        let faces = [false, true].map { ComicArt.folk(species: species, skin: skin, outfit: outfit, hat: hat, singing: $0) }
        let figure = SKNode()
        let legs = [-16.0, 16.0].map { x in
            part(ComicArt.folkLeg(skin), ComicArt.folkLegSize, anchor: CGPoint(x: 0.4, y: 0.95), at: CGPoint(x: x, y: 42), z: -0.2)
        }
        legs[0].xScale = -1
        let body = part(faces[0], ComicArt.folkSize, at: CGPoint(x: 0, y: 34))
        let shoulder = ComicArt.folkShoulder
        let arms = [-1.0, 1.0].map { s in
            part(ComicArt.folkArm(skin), ComicArt.folkArmSize, anchor: CGPoint(x: 0.47, y: 0.81), at: CGPoint(x: s * (shoulder.x + 10), y: 34 + shoulder.y - 8), z: 0.4)
        }
        legs.forEach(figure.addChild); figure.addChild(body); arms.forEach(figure.addChild)
        if let holding { holding.zPosition = 0.3; figure.addChild(holding) }
        let style = look / 7 % 5, phase = Double(look % 10) / 60
        let c = Critter { c, f in
            let beat = f.beat + phase, b = CGFloat(beat), p = CGFloat(beat - floor(beat)), e = 0.4 + 0.6 * CGFloat(f.energy)
            let s = sin(.pi * b)
            var left: CGFloat = 0.3, right: CGFloat = -0.3, y: CGFloat = 0, rot: CGFloat = 0, squash: CGFloat = 0, leg: CGFloat = 0, sing = false
            if c.flag {
                leg = 0.6 * sin(2 * .pi * b); left = 0.5 * sin(2 * .pi * b); right = left; y = 7 * abs(sin(2 * .pi * b)); rot = 0.04 * s
            } else {
                switch c.mode {
                case 1: // both arms up, hopping and shouting
                    left = -2.6 + 0.3 * s; right = 2.6 + 0.3 * s; y = 44 * e * sin(.pi * p); sing = true; squash = 0.1 * max(0, 1 - p * 5)
                case 2: // a burger in both hands, a bite every other beat
                    let bite = pow(max(0, s), 2)
                    left = 0.9 + 0.85 * bite; right = -left; rot = 0.05 * s; sing = bite > 0.05 && bite < 0.7
                    holding?.position = CGPoint(x: 0, y: 92 - 56 * cos(left))
                case 3: // both hands on the instrument
                    left = -(-0.9 + 0.25 * hit(beat * 2)); right = -0.9 + 0.35 * sin(.pi * b * 2); rot = 0.09 * s; y = 8 * abs(s); sing = hit(beat) > 0.5
                case 4:
                    left = -2.4 + 0.6 * sin(b * 13); right = 2.4 + 0.6 * sin(b * 11); rot = 0.12 * sin(b * 12); leg = 0.5 * sin(b * 12); sing = true
                default:
                    switch style {
                    case 0: y = 30 * e * sin(.pi * p); left = -1.2 * sin(.pi * p); right = -left; squash = 0.1 * max(0, 1 - p * 4)
                    case 1: rot = 0.16 * s * e; left = 0.5 - 0.7 * s; right = -0.5 - 0.7 * s; y = 8 * abs(s)
                    case 2: left = -2 + 0.5 * sin(2 * .pi * b); right = 2 + 0.5 * sin(2 * .pi * b); y = 12 * abs(s); sing = Int(beat / 2) % 2 == 0
                    case 3: leg = 0.45 * s; left = -1.4 + 0.5 * s; right = 1.4 + 0.5 * s; squash = 0.07 * hit(beat * 2)
                    default: rot = 0.1 * sin(.pi * b / 2); left = -1.5 + 0.9 * s; right = 1.5 + 0.9 * sin(.pi * b - 1)
                    }
                }
            }
            figure.position.y = y
            figure.zRotation = rot
            figure.yScale = 1 - squash + 0.03 * CGFloat(f.kick); figure.xScale = 1 + squash
            arms[0].zRotation = left; arms[1].zRotation = right
            legs[0].zRotation = leg; legs[1].zRotation = -leg
            body.texture = faces[sing ? 1 : 0]
        }
        c.addChild(figure)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// A resident with an instrument in the fish orchestra.
    static func musician(_ seat: Int, scale: CGFloat) -> Critter {
        let inst: SKSpriteNode = switch seat % 6 {
        case 0: part(ComicArt.guitar(), ComicArt.guitarSize, anchor: CGPoint(x: 0.5, y: 0.35), at: CGPoint(x: 4, y: 84))
        case 1: part(ComicArt.conchHorn(), ComicArt.conchHornSize, anchor: CGPoint(x: 0.1, y: 0.2), at: CGPoint(x: 6, y: 112))
        case 2: part(ComicArt.shellDrum(), ComicArt.drumSize, at: CGPoint(x: 0, y: -10))
        case 3: part(ComicArt.accordion(), ComicArt.accordionSize, anchor: CGPoint(x: 0.5, y: 0.5), at: CGPoint(x: 0, y: 84))
        case 4: part(ComicArt.violin(cello: true), ComicArt.celloSize, at: CGPoint(x: 12, y: -6))
        default: part(ComicArt.conchHorn(), ComicArt.conchHornSize, anchor: CGPoint(x: 0.1, y: 0.2), at: CGPoint(x: 6, y: 112))
        }
        if seat % 6 == 0 { inst.zRotation = -0.9; inst.setScale(0.95) }
        if seat % 6 == 4 { inst.setScale(0.75) }
        let c = resident(scale: scale, look: 1 + seat * 3571, holding: inst)
        c.mode = 3
        let play = c.tick
        c.tick = { c, f in
            play?(c, f)
            if seat % 6 == 1 || seat % 6 == 5 { inst.setScale(1 + 0.18 * hit(f.beat + Double(seat % 2) * 0.5)) }
            // Notes float up
            c.t -= f.dt
            if c.t <= 0 {
                c.t = .random(in: 0.8...2.2)
                note(from: CGPoint(x: .random(in: -30...60), y: 190), in: c)
            }
        }
        return c
    }

    static func note(from p: CGPoint, in parent: SKNode) {
        let n = part(ComicArt.note(.random(in: 0..<4)), ComicArt.noteSize, anchor: CGPoint(x: 0.5, y: 0.5), at: p, z: 6)
        n.color = ComicArt.noteColors.randomElement()!
        n.colorBlendFactor = 1
        n.setScale(0.3)
        parent.addChild(n)
        n.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: .random(in: -70...70), y: 170, duration: 1.5), SKAction.scale(to: 1, duration: 0.3),
                                                 SKAction.rotate(byAngle: .random(in: -0.6...0.6), duration: 1.5),
                                                 SKAction.sequence([SKAction.wait(forDuration: 1), SKAction.fadeOut(withDuration: 0.5)])]), SKAction.removeFromParent()]))
    }

    /// A crew-face head: the drawn face of a resident-like stand-in when no photo is free.
    private static func crewHead(side: CGFloat, at p: CGPoint, hat: SKSpriteNode? = nil, seed: UInt64) -> SKNode {
        let d = SKSpriteNode(texture: ComicArt.placeholderFace(seed: seed), size: CGSize(width: side, height: side))
        let h = faceHead(drawn: d, side: side * 1.1, hat: nil)
        h.position = p
        if let hat { hat.zPosition = 1; h.addChild(hat) }
        return h
    }

    /// The snail taxi with its driver, gliding right (mirror it to go left).
    static func snailTaxi(scale: CGFloat) -> Critter {
        let snail = part(ComicArt.snailTaxi(), ComicArt.snailSize, z: 0.1)
        let seat = CGPoint(x: ComicArt.snailSeat.x - ComicArt.snailSize.width / 2, y: ComicArt.snailSeat.y)
        let cap = part(ComicArt.sailorCapTexture(), ComicArt.sailorCapSize, at: CGPoint(x: 0, y: 30))
        cap.setScale(0.8)
        let driver = crewHead(side: 104, at: seat + CGPoint(x: 0, y: 46), hat: cap, seed: 4711)
        let sign = SKSpriteNode(texture: ComicArt.taxiSign(), size: ComicArt.taxiSignSize)
        sign.position = CGPoint(x: 51 - ComicArt.snailSize.width / 2, y: 146)
        sign.zPosition = 0.2
        var poofT: CGFloat = 0
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            sign.xScale = c.xScale < 0 ? -1 : 1
            snail.xScale = 1 + 0.07 * sin(.pi * b); snail.yScale = 1 - 0.05 * sin(.pi * b)
            driver.position.y = seat.y + 46 + 8 * abs(sin(.pi * b))
            driver.zRotation = 0.14 * sin(.pi * b)
            c.faceHidden = poof(c, f, at: driver.position, size: 0.8, timer: &poofT)
        }
        c.kind = "cabbie"
        c.addChild(driver); c.addChild(snail); c.addChild(sign)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// The captain looking out of the submarine's hatch: pops up on the first bar of every four and waves.
    static func captain(scale: CGFloat) -> Critter {
        let cap = part(ComicArt.sailorCapTexture(), ComicArt.sailorCapSize, at: CGPoint(x: 0, y: 36))
        let head = crewHead(side: 130, at: CGPoint(x: 0, y: -80), hat: cap, seed: 815)
        let c = Critter { c, f in
            let up = Int(f.beat / 4) % 4 < 3 && !c.wantsSwap
            head.position.y += ((up ? 66 : -90) - head.position.y) * min(1, f.dt * 7)
            head.zRotation = 0.15 * sin(.pi * CGFloat(f.beat))
            c.faceHidden = head.position.y < -60
            head.isHidden = c.faceHidden
        }
        c.kind = "captain"
        c.addChild(head)
        c.setScale(scale)
        return c
    }

    // MARK: Water

    /// Bubbles rising everywhere, quicker when the music is loud.
    static func bubbles(_ count: Int) -> Critter {
        let all = (0..<count).map { _ -> (SKSpriteNode, CGFloat, CGFloat) in
            let s = SKSpriteNode(texture: ComicArt.airBubble(), size: ComicArt.airSize)
            s.setScale(.random(in: 0.2...0.95))
            s.position = CGPoint(x: .random(in: 0...1920), y: .random(in: 0...1080))
            return (s, .random(in: 40...120), .random(in: 0...6))
        }
        let c = Critter { _, f in
            for (s, v, ph) in all {
                s.position.y += v * f.dt * (0.8 + 1.6 * CGFloat(f.energy))
                s.position.x += 18 * cos(CGFloat(f.time) * 1.6 + ph) * f.dt
                if s.position.y > 1130 { s.position = CGPoint(x: .random(in: 0...1920), y: -40) }
            }
        }
        for (s, _, _) in all { c.addChild(s) }
        return c
    }

    /// Kelp bending in the current (bent along its length with a warp, rooted at the bottom).
    static func kelp(_ kind: Int, scale: CGFloat) -> Critter {
        let s = part(ComicArt.kelp(kind), ComicArt.kelpSize)
        let rows = 7, seed = Float.random(in: 0...6)
        let src: [SIMD2<Float>] = (0...rows).flatMap { r in [SIMD2(0, Float(r) / Float(rows)), SIMD2(1, Float(r) / Float(rows))] }
        let c = Critter { _, f in
            let amp = 0.35 + 0.5 * f.energy, b = Float(f.beat)
            let dst = src.map { p -> SIMD2<Float> in
                SIMD2(p.x + amp * p.y * p.y * (sin(b * .pi / 2 - p.y * 2.4 + seed) + 0.3 * sin(b * .pi - p.y * 5)), p.y)
            }
            s.warpGeometry = SKWarpGeometryGrid(columns: 1, rows: rows, sourcePositions: src, destinationPositions: dst)
        }
        c.addChild(s)
        c.setScale(scale)
        return c
    }

    /// Squashes a ground sprite on the beat (houses, corals, anemones, clam cars).
    static func bouncy(_ texture: SKTexture, _ size: CGSize, amount: CGFloat = 0.06, sway: CGFloat = 0.03, every: Double = 1, shift: Double = 0) -> Critter {
        let s = part(texture, size)
        let c = Critter { c, f in
            let h = hit(f.beat / every + shift) * (0.5 + CGFloat(f.energy))
            // `t` > 0: a drop — it hops wildly until `t` runs out.
            c.t = max(0, c.t - f.dt)
            let wild: CGFloat = c.t > 0 ? 1 : 0
            s.yScale = 1 - amount * (1 + wild) * h; s.xScale = 1 + amount * 0.8 * (1 + wild) * h
            s.zRotation = (sway + 0.05 * wild) * sin(.pi * CGFloat(f.beat) / 2 + CGFloat(shift) * 6)
            s.position.y = wild * 60 * abs(sin(.pi * CGFloat(f.beat)))
        }
        c.addChild(s)
        return c
    }

    /// A school of small fish crossing in a loose, rippling cloud.
    static func school(leftToRight ltr: Bool, y: CGFloat, count: Int = 16, scale: CGFloat, duration: TimeInterval) -> Critter {
        let kind = Int.random(in: 0..<4)
        let fish = (0..<count).map { _ -> (SKSpriteNode, CGPoint, CGFloat) in
            let s = SKSpriteNode(texture: ComicArt.fish(kind), size: ComicArt.fishSize)
            s.setScale(.random(in: 0.5...0.85))
            return (s, CGPoint(x: .random(in: -240...240), y: .random(in: -90...90)), .random(in: 0...6))
        }
        let c = Critter { _, f in
            let b = CGFloat(f.beat)
            for (s, home, ph) in fish {
                s.position = CGPoint(x: home.x + 26 * sin(b * .pi / 2 + ph), y: home.y + 40 * sin(b * .pi / 4 + home.x * 0.012))
                s.zRotation = 0.16 * cos(b * .pi / 4 + home.x * 0.012)
                s.yScale = abs(s.xScale) * (1 + 0.08 * sin(b * 2 * .pi + ph))
            }
        }
        for (s, _, _) in fish { c.addChild(s) }
        cross(c, ltr, y, scale, duration)
        return c
    }

    private static func cross(_ c: Critter, _ ltr: Bool, _ y: CGFloat, _ scale: CGFloat, _ duration: TimeInterval) {
        c.yScale = scale
        c.xScale = ltr ? scale : -scale
        let reach = 420 * scale
        c.position = CGPoint(x: ltr ? -reach : 1920 + reach, y: y)
        c.run(SKAction.sequence([SKAction.moveBy(x: (ltr ? 1 : -1) * (1920 + 2 * reach), y: .random(in: -60...60), duration: duration), SKAction.removeFromParent()]))
    }

    static func angler(leftToRight ltr: Bool, y: CGFloat, scale: CGFloat, duration: TimeInterval) -> Critter {
        let frames = [ComicArt.angler(false), ComicArt.angler(true)]
        let s = SKSpriteNode(texture: frames[0], size: ComicArt.anglerSize)
        let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 260, height: 260))
        glow.position = CGPoint(x: ComicArt.anglerLamp.x - 200, y: ComicArt.anglerLamp.y - 140)
        glow.color = .systemYellow; glow.colorBlendFactor = 0.6; glow.blendMode = .add
        let c = Critter { _, f in
            s.texture = frames[hit(f.beat) > 0.45 ? 1 : 0]
            s.position.y = 14 * sin(.pi * CGFloat(f.beat) / 2)
            glow.position.y = ComicArt.anglerLamp.y - 140 + s.position.y
            glow.alpha = 0.45 + 0.5 * hit(f.beat)
        }
        c.addChild(s); c.addChild(glow)
        cross(c, ltr, y, scale, duration)
        return c
    }

    static func squid(leftToRight ltr: Bool, y: CGFloat, scale: CGFloat, duration: TimeInterval) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.giantSquid(0), size: ComicArt.squidSize)
        s.xScale = -1 // drawn swimming left
        let c = Critter { _, f in
            s.texture = ComicArt.giantSquid(Int(f.beat * 2) % 2)
            let h = hit(f.beat)
            s.xScale = -(1 + 0.12 * h); s.yScale = 1 - 0.14 * h
            s.position.y = 20 * sin(.pi * CGFloat(f.beat) / 4)
        }
        c.addChild(s)
        cross(c, ltr, y, scale, duration)
        return c
    }

    // MARK: Home street and homes

    static func ferrisWheel(scale: CGFloat) -> Critter {
        let wheel = SKSpriteNode(texture: ComicArt.ferrisWheel(), size: ComicArt.wheelSize)
        let cabins = (0..<8).map { part(ComicArt.gondola($0), ComicArt.gondolaSize, anchor: CGPoint(x: 0.5, y: 0.95), z: 0.1) }
        let c = Critter { c, f in
            // `t` > 0 = full speed (drop)
            c.t = max(0, c.t - f.dt)
            wheel.zRotation -= f.dt * (c.t > 0 ? 2.4 : 0.22 + 0.3 * CGFloat(f.energy))
            for (i, cab) in cabins.enumerated() {
                let a = wheel.zRotation + CGFloat(i) / 8 * 2 * .pi
                cab.position = CGPoint(x: 250 * cos(a), y: 250 * sin(a))
                cab.zRotation = 0.14 * sin(.pi * CGFloat(f.beat) / 2 + CGFloat(i))
            }
        }
        c.addChild(wheel); cabins.forEach(c.addChild)
        c.setScale(scale)
        return c
    }

    /// The piano house playing itself: keys light up on the beat and notes rise from them.
    static func pianoHouse(scale: CGFloat) -> Critter {
        let house = part(ComicArt.pianoHouse(), ComicArt.grandPianoSize)
        let keys = (0..<18).map { i -> SKSpriteNode in
            let k = SKSpriteNode(color: ComicArt.noteColors[i % 6], size: CGSize(width: 22, height: 26))
            let r = ComicArt.pianoKeys
            k.position = CGPoint(x: r.minX + 13 + CGFloat(i) * 26 - ComicArt.grandPianoSize.width / 2, y: r.minY + 14)
            k.zPosition = 0.1; k.alpha = 0
            return k
        }
        var last = 0
        let c = Critter { c, f in
            let h = hit(f.beat)
            house.yScale = 1 - 0.035 * h; house.xScale = 1 + 0.025 * h
            for k in keys { k.alpha = max(0, k.alpha - f.dt * 4) }
            let tick = Int(f.beat * (c.t > 0 ? 4 : 2))
            c.t = max(0, c.t - f.dt)
            guard tick != last else { return }
            last = tick
            let n = keys[(tick * 5 + tick / 4 * 3) % 18]
            n.alpha = 0.9
            if tick % 2 == 0 || c.t > 0 { note(from: n.position + CGPoint(x: 0, y: 60), in: c) }
        }
        c.addChild(house); keys.forEach(c.addChild)
        c.setScale(scale)
        return c
    }

    /// The hermit crab in its tea cup, clacking its claws.
    static func hermit(scale: CGFloat) -> Critter {
        let frames = [ComicArt.hermit(false), ComicArt.hermit(true)]
        let s = part(frames[0], ComicArt.hermitSize)
        let c = Critter { _, f in
            s.texture = frames[Int(f.beat * 2) % 2]
            s.position.y = 16 * abs(sin(.pi * CGFloat(f.beat)))
            s.zRotation = 0.1 * sin(.pi * CGFloat(f.beat))
        }
        c.addChild(s)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    static func gramophone(scale: CGFloat) -> Critter {
        let s = part(ComicArt.gramophone(), ComicArt.recordPlayerSize)
        let c = Critter { c, f in
            let h = hit(f.beat)
            s.yScale = 1 + 0.07 * h; s.xScale = 1 - 0.04 * h
            c.t -= f.dt
            if c.t <= 0 { c.t = 0.7; note(from: CGPoint(x: 20, y: 200), in: c) }
        }
        c.addChild(s)
        c.setScale(scale)
        return c
    }

    /// Someone napping in the hammock, rocked by the beat.
    static func hammock(scale: CGFloat) -> Critter {
        let swing = SKNode()
        let sleeper = part(ComicArt.hermit(false), ComicArt.hermitSize, at: CGPoint(x: 0, y: -62), z: -0.1)
        sleeper.zRotation = 0.5; sleeper.setScale(0.8)
        swing.addChild(sleeper)
        swing.addChild(part(ComicArt.hammock(), ComicArt.hammockSize, anchor: CGPoint(x: 0.5, y: 1)))
        let c = Critter { _, f in swing.zRotation = 0.1 * sin(.pi * CGFloat(f.beat) / 2); sleeper.yScale = 0.8 + 0.04 * sin(CGFloat(f.time) * 2) }
        c.addChild(swing)
        c.setScale(scale)
        return c
    }

    /// The piano-string trampoline with a resident doing somersaults on it.
    static func trampoline(scale: CGFloat) -> Critter {
        let mat = part(ComicArt.trampoline(), ComicArt.trampolineSize)
        let jumper = resident(scale: 0.72, look: 20_417)
        jumper.depth = .none
        jumper.mode = 1
        jumper.zPosition = 0.2
        let flip = SKNode()
        jumper.position = CGPoint(x: 0, y: -75)
        flip.addChild(jumper)
        flip.zPosition = 0.2
        let c = Critter { _, f in
            let u = CGFloat(f.beat / 2 - floor(f.beat / 2)), e = 0.6 + 0.5 * CGFloat(f.energy)
            flip.position.y = 155 + 300 * e * 4 * u * (1 - u)
            flip.zRotation = Int(f.beat / 2) % 2 == 0 ? -2 * .pi * u : 0
            mat.yScale = 1 - 0.16 * max(0, 1 - u * 7) - 0.16 * max(0, (u - 0.9) * 10)
        }
        c.addChild(mat); c.addChild(flip)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// The geode: shut, it rattles to the beat with bubbles of snoring; every eight bars (and on a drop, `t` > 0)
    /// it swings open for three bars and Kalle the sea cucumber lounges inside, nodding along. `mode` 1 = open.
    static func geode(scale: CGFloat) -> Critter {
        let w = ComicArt.geodeBowlSize.width
        let lid = part(ComicArt.geodeLid(), ComicArt.geodeLidSize, anchor: CGPoint(x: 0.05, y: 0.19), at: CGPoint(x: -w * 0.45, y: 116))
        let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 760, height: 560))
        glow.position.y = 180; glow.zPosition = 0.1; glow.color = .systemPink; glow.colorBlendFactor = 0.8; glow.blendMode = .add
        let frames = [ComicArt.cucumber(false), ComicArt.cucumber(true)]
        let kalle = part(frames[0], ComicArt.cucumberSize, at: CGPoint(x: 40, y: -120), z: 0.2)
        let bowl = part(ComicArt.geodeBowl(), ComicArt.geodeBowlSize, z: 0.3)
        let back = part(ComicArt.geodeBack(), ComicArt.geodeBackSize, at: CGPoint(x: 0, y: 60), z: -0.1)
        var open: CGFloat = 0, snore = 0
        let c = Critter { c, f in
            let b = CGFloat(f.beat), h = hit(f.beat)
            c.t = max(0, c.t - f.dt)
            let wants = c.t > 0 || Int(f.beat / 4) % 8 >= 5
            c.mode = wants ? 1 : 0
            open += ((wants ? 1 : 0) - open) * min(1, f.dt * 3.5)
            lid.zRotation = 0.8 * open + (0.035 * h + 0.02 * sin(.pi * b)) * (0.4 + CGFloat(f.energy))
            glow.alpha = open * (0.35 + 0.35 * h)
            let up = max(0, (open - 0.35) / 0.65)
            back.yScale = 0.4 + 0.6 * open
            back.isHidden = open < 0.02
            kalle.isHidden = up <= 0
            kalle.position = CGPoint(x: 40 + 8 * sin(.pi * b / 2), y: -130 + 235 * up + 8 * h * up)
            kalle.zRotation = 0.07 * sin(.pi * b / 2)
            kalle.texture = frames[Int(f.beat / 4) % 2]
            bowl.yScale = 1 - 0.03 * h
            // Snoring bubbles escape while it's shut
            let tick = Int(f.beat / 2)
            if tick != snore {
                snore = tick
                if !wants {
                    let s = part(ComicArt.airBubble(), ComicArt.airSize, anchor: CGPoint(x: 0.5, y: 0.5), at: CGPoint(x: w * 0.4, y: 130), z: 0.4)
                    s.setScale(0.3)
                    c.addChild(s)
                    s.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: .random(in: 20...90), y: 260, duration: 2), SKAction.scale(to: 1.3, duration: 1.2),
                                                             SKAction.sequence([SKAction.wait(forDuration: 1.5), SKAction.fadeOut(withDuration: 0.5)])]), SKAction.removeFromParent()]))
                }
            }
        }
        for n in [back, lid, glow, kalle, bowl] { c.addChild(n) }
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// The plankton gang: three tiny glowing creatures raving on a boombox much bigger than themselves.
    /// `t` > 0 (drop) = they whirl around it in a ring.
    static func planktonGang(scale: CGFloat) -> Critter {
        let box = part(ComicArt.seaBoombox(), ComicArt.seaBoomboxSize)
        let colors: [NSColor] = [.systemOrange, .systemPink, .cyan]
        let gang = (0..<3).map { i -> SKNode in
            let n = SKNode()
            let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 230, height: 230))
            glow.color = colors[i]; glow.colorBlendFactor = 1; glow.blendMode = .add; glow.name = "glow"
            n.addChild(glow)
            n.addChild(part(ComicArt.plankton(i), ComicArt.planktonSize, anchor: CGPoint(x: 0.5, y: 0.5), z: 0.05))
            n.setScale(0.62)
            n.zPosition = 0.2 + CGFloat(i) * 0.1
            return n
        }
        var wild: CGFloat = 0
        let c = Critter { c, f in
            let b = CGFloat(f.beat), h = hit(f.beat)
            c.t = max(0, c.t - f.dt)
            wild += ((c.t > 0 ? 1 : 0) - wild) * min(1, f.dt * 4)
            box.yScale = 1 - 0.07 * h; box.xScale = 1 + 0.05 * h
            for (i, n) in gang.enumerated() {
                let k = CGFloat(i), a = .pi * b + k * 2 * .pi / 3
                let home = CGPoint(x: -100 + k * 100, y: 198 + 46 * abs(sin(.pi * (b + k * 0.5))))
                let ring = CGPoint(x: 200 * cos(a), y: 260 + 90 * sin(a))
                n.position = home + (ring - home) * wild
                n.zRotation = 0.3 * sin(.pi * b + k) + wild * 0.5 * sin(a)
                n.childNode(withName: "glow")?.alpha = 0.25 + 0.5 * h
            }
            if Int(f.beat) % 4 == 0, !c.flag { c.flag = true; note(from: CGPoint(x: 120, y: 150), in: c) } else if Int(f.beat) % 4 != 0 { c.flag = false }
        }
        c.addChild(box); gang.forEach(c.addChild)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    // MARK: Burger bar

    /// The flashing sign; `t` > 0 = going wild.
    static func neon(scale: CGFloat) -> Critter {
        let s = part(ComicArt.burgerNeon(1), ComicArt.neonSize)
        let c = Critter { c, f in
            c.t = max(0, c.t - f.dt)
            s.texture = c.t > 0 ? ComicArt.burgerNeon(Int(f.beat * 4) % 3) : ComicArt.burgerNeon(1 + Int(f.beat) % 2)
            s.setScale(1 + 0.04 * hit(f.beat))
        }
        c.addChild(s)
        c.setScale(scale)
        c.glows = true
        return c
    }

    static func periscope(scale: CGFloat) -> Critter {
        let s = part(ComicArt.periscope(), ComicArt.periscopeSize)
        let c = Critter { _, f in
            let look = Int(f.beat / 4) % 2 == 0 ? CGFloat(1) : -1
            s.xScale += (look - s.xScale) * min(1, f.dt * 8)
            s.position.y = -60 + 50 * sin(.pi * CGFloat(f.beat) / 8) - 12 * hit(f.beat)
        }
        c.addChild(s)
        c.setScale(scale)
        return c
    }

    /// Oma Schwamm at the grill: flips burgers high into the air with two spatulas, steaming from all her tubes.
    static func grannySponge(scale: CGFloat) -> Critter {
        let frames = [ComicArt.grannySponge(false), ComicArt.grannySponge(true)]
        let body = part(frames[0], ComicArt.grannySize)
        let arms = [-1.0, 1.0].map { s -> SKSpriteNode in
            let a = part(ComicArt.grannyArm(), ComicArt.grannyArmSize, anchor: CGPoint(x: 0.5, y: 0.04), at: CGPoint(x: s * 84, y: 120), z: 0.1)
            a.xScale = s
            return a
        }
        let flipped = (0..<3).map { _ in
            let b = SKSpriteNode(texture: ComicArt.burger(), size: ComicArt.burgerSize)
            b.zPosition = 0.2
            return b
        }
        let steam = ComicArt.grannyTubes.map { p -> Critter in
            let s = Critters.steam(scale: 0.42, bubbly: false)
            s.position = p
            s.zPosition = -0.1
            return s
        }
        let c = Critter { c, f in
            let b = CGFloat(f.beat), h = hit(f.beat)
            c.t = max(0, c.t - f.dt)
            for s in steam { s.t = c.t > 0 ? 0.2 : 0 }
            body.texture = frames[c.t > 0 || Int(f.beat) % 4 == 3 ? 1 : 0]
            body.yScale = 1 - 0.05 * h; body.xScale = 1 + 0.04 * h
            body.zRotation = 0.05 * sin(.pi * b / 2)
            // Left and right flip in turn; the burgers sail from one spatula over her head to the other.
            arms[0].zRotation = 1.15 - 0.6 * hit(f.beat / 2); arms[1].zRotation = -1.15 + 0.6 * hit(f.beat / 2 + 0.5)
            for (i, n) in flipped.enumerated() {
                let v = f.beat / 4 + Double(i) / 3, u = CGFloat(v - floor(v)), dir: CGFloat = i % 2 == 0 ? 1 : -1
                n.position = CGPoint(x: dir * (-225 + 450 * u), y: 215 + 250 * 4 * u * (1 - u))
                n.zRotation = -dir * 2 * .pi * u
            }
        }
        steam.forEach(c.addChild); c.addChild(body); arms.forEach(c.addChild); flipped.forEach(c.addChild)
        c.setScale(scale)
        return c
    }

    /// The octopus cook behind his counter: six arms juggling pans, burgers and toppings.
    static func octoCook(scale: CGFloat) -> Critter {
        let frames = [ComicArt.octoCook(false), ComicArt.octoCook(true)]
        let torso = part(frames[0], ComicArt.octoSize)
        let figure = SKNode()
        let arms = (0..<6).map { i -> SKSpriteNode in
            let side: CGFloat = i < 3 ? -1 : 1
            let a = part(ComicArt.octoArm(), ComicArt.octoArmSize, anchor: CGPoint(x: 0.45, y: 0.03), at: CGPoint(x: side * 62, y: 62 + CGFloat(i % 3) * 16), z: -0.1)
            a.xScale = side
            let (tex, size): (SKTexture, CGSize) = [(ComicArt.fryingPan(), ComicArt.panSize), (ComicArt.burger(), ComicArt.burgerSize), (ComicArt.topping(i), ComicArt.toppingSize)][i % 3]
            let tool = SKSpriteNode(texture: tex, size: size)
            tool.name = "tool"
            tool.position = CGPoint(x: 24, y: 222)
            a.addChild(tool)
            figure.addChild(a)
            return a
        }
        figure.addChild(torso)
        // Things flying in an arc over his head, one per beat.
        let flying = (0..<4).map { i -> SKSpriteNode in
            let s = SKSpriteNode(texture: i % 2 == 0 ? ComicArt.burger() : ComicArt.fryingPan(), size: i % 2 == 0 ? ComicArt.burgerSize : ComicArt.panSize)
            s.zPosition = 0.3
            figure.addChild(s)
            return s
        }
        let c = Critter { c, f in
            let b = CGFloat(f.beat), h = hit(f.beat)
            c.t = max(0, c.t - f.dt)
            torso.texture = frames[c.t > 0 || Int(f.beat) % 8 == 7 ? 1 : 0]
            torso.yScale = 1 - 0.05 * h; torso.xScale = 1 + 0.04 * h
            torso.zRotation = 0.06 * sin(.pi * b / 2)
            for (i, a) in arms.enumerated() {
                let side: CGFloat = i < 3 ? 1 : -1
                a.zRotation = side * (0.35 + CGFloat(i % 3) * 0.55 + 0.25 * sin(.pi * b + CGFloat(i) * 1.3))
                a.childNode(withName: "tool")?.zRotation = -a.zRotation
            }
            for (i, s) in flying.enumerated() {
                let v = f.beat / 4 + Double(i) / 4, u = CGFloat(v - floor(v))
                s.position = CGPoint(x: -230 + 460 * u, y: 230 + 260 * 4 * u * (1 - u))
                s.zRotation = -2 * .pi * u * 2
            }
        }
        c.addChild(figure)
        c.setScale(scale)
        return c
    }

    /// The pufferfish waiter: grumpily carries burgers around, and blows up when he's had enough (`mode` 1).
    static func waiter(scale: CGFloat) -> Critter {
        let frames = [ComicArt.puffer(false), ComicArt.puffer(true)]
        let body = part(frames[0], ComicArt.pufferSize, at: CGPoint(x: 0, y: 22))
        let legs = [-16.0, 16.0].map { part(ComicArt.folkLeg(5), ComicArt.folkLegSize, anchor: CGPoint(x: 0.4, y: 0.95), at: CGPoint(x: $0, y: 42), z: -0.1) }
        legs[0].xScale = -1
        let arm = part(ComicArt.folkArm(5), ComicArt.folkArmSize, anchor: CGPoint(x: 0.47, y: 0.81), at: CGPoint(x: 58, y: 110), z: 0.1)
        arm.zRotation = 2.4
        let bowl = part(ComicArt.burger(), ComicArt.burgerSize, at: CGPoint(x: 104, y: 158), z: 0.2)
        let c = Critter { c, f in
            let b = CGFloat(f.beat), full = c.mode == 1
            body.texture = frames[full ? 1 : 0]
            body.setScale(full ? 1.15 + 0.08 * hit(f.beat) : 1 + 0.03 * hit(f.beat))
            for (i, l) in legs.enumerated() { l.zRotation = (i == 0 ? 1 : -1) * 0.55 * sin(2 * .pi * b) * (c.flag ? 1 : 0); l.isHidden = full }
            body.position.y = full ? 60 + 40 * sin(.pi * b / 2) : 22 + (c.flag ? 7 * abs(sin(2 * .pi * b)) : 0)
            arm.isHidden = full; bowl.isHidden = full
            bowl.position.y = 158 + 8 * sin(.pi * b); bowl.zRotation = 0.12 * sin(.pi * b)
        }
        legs.forEach(c.addChild); c.addChild(body); c.addChild(arm); c.addChild(bowl)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// Steam (or bubbles from a spout) puffing up on the beat.
    static func steam(scale: CGFloat, bubbly: Bool) -> Critter {
        var last = 0
        let c = Critter { c, f in
            c.t = max(0, c.t - f.dt)
            let tick = Int(f.beat * (c.t > 0 ? 6 : 1))
            guard tick != last else { return }
            last = tick
            let s = SKSpriteNode(texture: bubbly ? ComicArt.airBubble() : ComicArt.puff(), size: bubbly ? ComicArt.airSize : ComicArt.puffSize)
            s.setScale(0.2); s.alpha = bubbly ? 1 : 0.6
            c.addChild(s)
            let big = CGFloat.random(in: 0.6...1.3)
            s.run(SKAction.sequence([SKAction.group([SKAction.scale(to: big, duration: 1.2), SKAction.moveBy(x: .random(in: -60...90), y: .random(in: 220...360), duration: 2.2),
                                                     SKAction.sequence([SKAction.wait(forDuration: 1.4), SKAction.fadeOut(withDuration: 0.8)])]), SKAction.removeFromParent()]))
        }
        c.setScale(scale)
        return c
    }

    /// A lamp swinging over the bar.
    static func barLamp(_ i: Int) -> Critter {
        let s = part(ComicArt.barLamp(), ComicArt.barLampSize, anchor: CGPoint(x: 0.5, y: 1))
        let c = Critter { _, f in s.zRotation = 0.09 * sin(.pi * CGFloat(f.beat) / 2 + CGFloat(i)) }
        c.addChild(s)
        return c
    }

    // MARK: Meadow and theatre

    /// A dancing jellyfish; the scene sets its spot every frame (`position`). Glows on the beat.
    static func jelly(_ k: Int, scale: CGFloat) -> Critter {
        let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 340, height: 340))
        glow.color = ComicArt.Sea.jelly[k % 5]; glow.colorBlendFactor = 1; glow.blendMode = .add
        let arms = (0..<5).map { i in part(ComicArt.jellyArm(k), ComicArt.jellyArmSize, anchor: CGPoint(x: 0.5, y: 0.98), at: CGPoint(x: -56 + CGFloat(i) * 28, y: 10)) }
        let bell = part(ComicArt.jellyBell(k, shades: k % 4 == 1), ComicArt.jellySize, anchor: CGPoint(x: 0.5, y: 0.1))
        let c = Critter { _, f in
            let b = CGFloat(f.beat), h = hit(f.beat)
            bell.yScale = 1 + 0.2 * h; bell.xScale = 1 - 0.13 * h
            for (i, a) in arms.enumerated() { a.zRotation = 0.35 * sin(.pi * b + CGFloat(i) * 0.7); a.yScale = 1 - 0.25 * h }
            glow.alpha = 0.2 + 0.5 * h * (0.4 + CGFloat(f.energy))
        }
        c.addChild(glow); arms.forEach(c.addChild); c.addChild(bell)
        c.setScale(scale)
        return c
    }

    /// The lobster conductor, beating time with his baton.
    static func maestro(scale: CGFloat) -> Critter {
        let figure = SKNode()
        let body = part(ComicArt.maestro(), ComicArt.maestroSize)
        let claws = [-1.0, 1.0].map { s -> SKSpriteNode in
            let a = part(ComicArt.claw(baton: s > 0), ComicArt.clawSize, anchor: CGPoint(x: 0.4, y: 0.05), at: CGPoint(x: s * 62, y: 136), z: 0.1)
            a.xScale = s
            return a
        }
        figure.addChild(body); claws.forEach(figure.addChild)
        let c = Critter { _, f in
            let b = CGFloat(f.beat), h = hit(f.beat)
            claws[0].zRotation = 1.1 - 0.9 * h; claws[1].zRotation = -1.1 + 0.9 * h + 0.3 * sin(.pi * b)
            figure.position.y = 18 * abs(sin(.pi * b)); figure.zRotation = 0.07 * sin(.pi * b / 2)
        }
        c.addChild(figure)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// A moving stage light hanging at the top.
    static func beam(_ color: NSColor, phase: CGFloat) -> Critter {
        let s = part(ComicArt.lightBeam(), ComicArt.beamSize, anchor: CGPoint(x: 0.5, y: 1))
        s.color = color; s.colorBlendFactor = 1; s.blendMode = .add
        let c = Critter { c, f in
            c.t = max(0, c.t - f.dt)
            s.zRotation = 0.5 * sin(.pi * CGFloat(f.beat) / (c.t > 0 ? 1 : 4) + phase)
            s.alpha = 0.22 + 0.4 * hit(f.beat + Double(phase) / 6) * (0.4 + CGFloat(f.energy))
        }
        c.addChild(s)
        return c
    }

    /// A row of spectators hopping on the beat.
    static func crowd(_ k: Int) -> Critter {
        let rows = (0..<2).map { part(ComicArt.crowdRow(k + $0), ComicArt.crowdSize, at: CGPoint(x: -500 + CGFloat($0) * 1000, y: 0)) }
        let c = Critter { _, f in
            for (i, r) in rows.enumerated() {
                let b = CGFloat(f.beat) + CGFloat(k) * 0.5
                r.position.y = 26 * abs(sin(.pi * b)) * (0.4 + CGFloat(f.energy)) + 5 * CGFloat(i)
                r.zRotation = 0.012 * sin(.pi * b / 2)
            }
        }
        rows.forEach(c.addChild)
        return c
    }
}
