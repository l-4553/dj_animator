import DJAnimatorCore
import SpriteKit

/// Fairy-tale characters. Most of them wear crew faces (see `Stage.updateSideFaces`); a face changes behind
/// a puff of magic smoke (`poof`), or while the character is out of sight.
extension Critters {
    /// Builds a face-wearing head (drawn face `side` tall) at `center`, optionally with a sprite that is only
    /// shown over a crew face ("hat", e.g. a dwarf's beard).
    private static func fairyHead(_ drawn: SKTexture, side: CGFloat, at center: CGPoint, overlay: SKSpriteNode? = nil) -> SKNode {
        let d = SKSpriteNode(texture: drawn, size: CGSize(width: side * 1.15, height: side * 1.15))
        let upper = faceHead(drawn: d, side: side, hat: overlay)
        upper.position = center
        upper.childNode(withName: "face")?.zPosition = 0.05
        overlay?.zPosition = 0.1
        return upper
    }

    /// Call every frame: when the stage wants to change this character's face, a puff of pastel magic smoke
    /// covers `point` and the face is swapped while it's hidden. `timer` is the critter's own state.
    static func poof(_ c: Critter, _ f: CritterFrame, at point: CGPoint, size: CGFloat, timer: inout CGFloat) -> Bool {
        if c.wantsSwap, timer <= 0 {
            timer = 0.8
            for i in 0..<3 {
                let p = SKSpriteNode(texture: ComicArt.puff(), size: ComicArt.puffSize)
                p.color = [NSColor.systemPink, NSColor.cyan, NSColor.systemPurple][i]
                p.colorBlendFactor = 0.35
                p.position = point + CGPoint(x: CGFloat(i - 1) * 30 * size, y: CGFloat(i % 2) * 20 * size)
                p.zPosition = 5
                p.setScale(0.2 * size)
                c.addChild(p)
                p.run(SKAction.sequence([SKAction.scale(to: size * 1.1, duration: 0.2), SKAction.wait(forDuration: 0.35),
                                         SKAction.group([SKAction.fadeOut(withDuration: 0.3), SKAction.scale(to: size * 1.4, duration: 0.3)]),
                                         SKAction.removeFromParent()]))
            }
            for _ in 0..<6 {
                let s = SKSpriteNode(texture: ComicArt.twinkleStar(), size: CGSize(width: 30, height: 30))
                s.position = point
                s.zPosition = 6
                s.setScale(size)
                c.addChild(s)
                let a = CGFloat.random(in: 0...(2 * .pi))
                s.run(SKAction.sequence([SKAction.group([SKAction.moveBy(x: cos(a) * 120 * size, y: sin(a) * 120 * size, duration: 0.6),
                                                         SKAction.fadeOut(withDuration: 0.6)]), SKAction.removeFromParent()]))
            }
        }
        guard timer > 0 else { return false }
        timer -= f.dt
        return timer > 0.1 && timer < 0.6
    }

    // MARK: Hänsel und Gretel

    /// Hänsel locked in the witch's cage (swinging from a branch). Now and then he pokes a little bone out
    /// through the bars instead of his finger (`onBone` gets where it pokes out, in the critter's parent).
    static func hanselInCage(scale: CGFloat, onBone: @escaping (Critter) -> Void) -> Critter {
        let cage = SKSpriteNode(texture: ComicArt.cage(), size: ComicArt.cageSize)
        cage.anchorPoint = CGPoint(x: 0.5, y: 1)
        let boy = SKNode()
        let torso = SKSpriteNode(texture: ComicArt.tunic(1), size: ComicArt.torsoSize)
        torso.anchorPoint = CGPoint(x: 0.5, y: 0)
        boy.addChild(torso)
        let head = fairyHead(ComicArt.kidFace(hair: ComicArt.Fairy.brownHair, long: false), side: 80, at: CGPoint(x: 0, y: 126))
        head.zPosition = 0.2
        boy.addChild(head)
        let bone = SKSpriteNode(texture: ComicArt.boneLimb(foot: false), size: ComicArt.boneLimbSize)
        bone.anchorPoint = CGPoint(x: 0.5, y: 0.1)
        bone.position = CGPoint(x: 30, y: 60)
        bone.zRotation = -.pi / 2
        bone.zPosition = 0.3
        bone.isHidden = true
        boy.addChild(bone)
        boy.setScale(0.72)
        boy.position = CGPoint(x: 0, y: -ComicArt.cageSize.height + 22)
        boy.zPosition = -10
        var poofT: CGFloat = 0
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            boy.position.y = -ComicArt.cageSize.height + 22 + 6 * abs(sin(b * .pi))
            head.zRotation = 0.12 * sin(b * .pi / 2)
            c.faceHidden = poof(c, f, at: CGPoint(x: 0, y: 126), size: 0.9, timer: &poofT)
            c.t -= f.dt
            if c.t <= 0 {
                c.t = .random(in: 7...12)
                bone.isHidden = false
                bone.position.x = 0
                bone.run(SKAction.sequence([SKAction.moveTo(x: 120, duration: 0.25), SKAction.wait(forDuration: 1.6),
                                            SKAction.moveTo(x: 0, duration: 0.25), SKAction.hide()]))
                onBone(c)
            }
        }
        c.kind = "hansel"
        c.t = .random(in: 3...6)
        c.addChild(boy)
        cage.addChild(c)
        let swing = swinging(cage, amplitude: 0.07, beatsPerSwing: 4)
        swing.setScale(scale)
        return swing
    }

    /// A gingerbread man dancing on the spot (jumps and twists on the beat).
    static func gingerDancer(scale: CGFloat) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.gingerbreadMan(), size: ComicArt.gingerManSize)
        s.anchorPoint = CGPoint(x: 0.5, y: 0)
        let phase = Double.random(in: 0...1)
        let c = Critter { _, f in
            let b = f.beat + phase
            let p = CGFloat(b - floor(b))
            s.position.y = 40 * sin(p * .pi) * (0.4 + CGFloat(f.energy))
            s.zRotation = 0.25 * sin(CGFloat(b) * .pi / 2)
            s.xScale = Int(b / 2) % 2 == 0 ? 1 : -1
        }
        c.addChild(s)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// A white dove pecking breadcrumbs (`flag` = pecking) or hopping along.
    static func dove(scale: CGFloat) -> Critter {
        let frames = [ComicArt.dove(frame: 0), ComicArt.dove(frame: 1)]
        let s = SKSpriteNode(texture: frames[0], size: ComicArt.doveSize)
        s.anchorPoint = CGPoint(x: 0.5, y: 0)
        let phase = Double.random(in: 0...1)
        let c = Critter { c, f in
            let b = f.beat * 2 + phase
            s.texture = frames[c.flag ? Int(b) % 2 : 0]
            s.position.y = c.flag ? 0 : 10 * abs(sin(CGFloat(b) * .pi))
        }
        c.addChild(s)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    // MARK: Rotkäppchen

    /// Little Red Riding Hood with her basket. `mode` 1 = skipping along (the scene moves her), 0 = standing.
    /// `flag` = swallowed (invisible, see the wolf).
    static func redHood(scale: CGFloat) -> Critter {
        let figure = SKNode()
        let body = SKSpriteNode(texture: ComicArt.redHoodBody(), size: ComicArt.redHoodSize)
        body.anchorPoint = .zero
        body.position = CGPoint(x: -ComicArt.redHoodSize.width / 2, y: 0)
        figure.addChild(body)
        let faceAt = CGPoint(x: ComicArt.redHoodFace.x - ComicArt.redHoodSize.width / 2, y: ComicArt.redHoodFace.y)
        let head = fairyHead(ComicArt.kidFace(hair: ComicArt.Fairy.brownHair, long: true), side: 78, at: faceAt)
        head.zPosition = 0.2
        figure.addChild(head)
        let rim = SKSpriteNode(texture: ComicArt.redHoodRim(), size: ComicArt.redHoodSize)
        rim.anchorPoint = .zero
        rim.position = body.position
        rim.zPosition = 0.4
        figure.addChild(rim)
        let basket = SKSpriteNode(texture: ComicArt.basket(), size: ComicArt.basketSize)
        basket.anchorPoint = CGPoint(x: 0.5, y: 1)
        basket.position = CGPoint(x: 62, y: 120)
        basket.setScale(0.8)
        basket.zPosition = 0.5
        figure.addChild(basket)
        var poofT: CGFloat = 0
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            let skip = c.mode == 1
            figure.position.y = skip ? 26 * abs(sin(b * .pi)) : 4 * abs(sin(b * .pi))
            figure.zRotation = skip ? 0.08 * sin(b * .pi) : 0.04 * sin(b * .pi / 2)
            basket.zRotation = 0.3 * sin(b * .pi)
            figure.isHidden = c.flag
            c.faceHidden = c.flag || poof(c, f, at: faceAt, size: 0.8, timer: &poofT)
        }
        c.kind = "redhood"
        c.addChild(figure)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// The big bad wolf. `flag` = walking; `mode` bit 1 = in Grandmother's clothes, bit 2 = belly full.
    static func wolf(scale: CGFloat) -> Critter {
        let s = SKSpriteNode(texture: ComicArt.wolf(frame: 0, granny: false, fat: false), size: ComicArt.wolfSize)
        s.anchorPoint = CGPoint(x: 0.5, y: 0)
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            let frame = c.flag ? Int(f.beat * 2) % 2 : 0
            s.texture = ComicArt.wolf(frame: frame, granny: c.mode & 1 != 0, fat: c.mode & 2 != 0)
            s.position.y = c.flag ? 8 * abs(sin(b * 2 * .pi)) : 0
            s.zRotation = c.flag ? 0.03 * sin(b * 2 * .pi) : 0.05 * sin(b * .pi / 2)
            s.yScale = 1 + 0.04 * CGFloat(f.kick)
        }
        c.kind = "wolf"
        c.addChild(s)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    // MARK: Schneewittchen

    /// One of the seven dwarfs: pointed cap, beard (also over a crew face), pickaxe on the shoulder.
    /// `flag` = marching (hops on the beat, pickaxe swinging); `mode` 1 = hopping on one leg (Rumpelstilzchen).
    static func dwarf(color: Int, scale: CGFloat) -> Critter {
        let figure = SKNode()
        let body = SKSpriteNode(texture: ComicArt.dwarfBody(color), size: ComicArt.dwarfBodySize)
        body.anchorPoint = CGPoint(x: 0.5, y: 0)
        figure.addChild(body)
        let faceAt = CGPoint(x: 0, y: ComicArt.dwarfFace.y)
        let beard = SKSpriteNode(texture: ComicArt.dwarfBeard(), size: ComicArt.dwarfBeardSize)
        beard.anchorPoint = CGPoint(x: 0.5, y: 1)
        beard.position = CGPoint(x: 0, y: -12)
        beard.setScale(0.8)
        let head = fairyHead(ComicArt.dwarfHead(), side: 86, at: faceAt, overlay: beard)
        head.zPosition = 0.2
        figure.addChild(head)
        let cap = SKSpriteNode(texture: ComicArt.dwarfCap(color), size: ComicArt.dwarfCapSize)
        cap.anchorPoint = CGPoint(x: 0.45, y: 0.1)
        cap.position = CGPoint(x: 0, y: 30)
        cap.zPosition = 0.3
        head.addChild(cap)
        let pick = SKSpriteNode(texture: ComicArt.pickaxe(), size: ComicArt.pickaxeSize)
        pick.anchorPoint = CGPoint(x: 0.5, y: 0.05)
        pick.position = CGPoint(x: 48, y: 64)
        pick.zPosition = 0.5
        pick.setScale(0.9)
        figure.addChild(pick)
        let phase = Double.random(in: 0...0.3)
        var poofT: CGFloat = 0
        let c = Critter { c, f in
            let b = CGFloat(f.beat + phase)
            if c.mode == 1 {
                // Rumpelstilzchen: wild one-legged hops, arms (pickaxe) flailing
                figure.position.y = 50 * abs(sin(b * .pi))
                figure.zRotation = 0.3 * sin(b * .pi / 2)
                pick.zRotation = 1.2 * sin(b * .pi)
            } else if c.flag {
                figure.position.y = 14 * abs(sin(b * .pi))
                figure.zRotation = 0.05 * sin(b * .pi)
                pick.zRotation = -0.5 + 0.6 * sin(b * .pi)
            } else {
                figure.position.y = 0
                figure.zRotation = 0.04 * sin(b * .pi / 2)
                pick.zRotation = -0.2
            }
            c.faceHidden = c.alpha < 0.2 || poof(c, f, at: faceAt, size: 0.8, timer: &poofT)
        }
        c.kind = "dwarf"
        c.addChild(figure)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// The queen's magic mirror; the face in the glass is a crew face (or a calm spirit). `flag` = speaking
    /// (the face bobs with the beat). Mist rolls over the glass when the face changes.
    static func magicMirror(scale: CGFloat) -> Critter {
        let glass = SKSpriteNode(texture: ComicArt.mirrorGlassTexture(), size: ComicArt.mirrorGlass)
        glass.position = CGPoint(x: 0, y: 210 - ComicArt.mirrorSize.height / 2)
        let crop = SKCropNode()
        let mask = SKSpriteNode(texture: ComicArt.mirrorGlassTexture(), size: ComicArt.mirrorGlass)
        crop.maskNode = mask
        crop.position = glass.position
        crop.zPosition = 0.1
        let head = fairyHead(ComicArt.mirrorSpirit(), side: 170, at: .zero)
        crop.addChild(head)
        let frame = SKSpriteNode(texture: ComicArt.magicMirror(), size: ComicArt.mirrorSize)
        frame.zPosition = 0.3
        var poofT: CGFloat = 0
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            head.position.y = c.flag ? 10 * sin(b * .pi) : 4 * sin(b * .pi / 2)
            head.setScale(1 + (c.flag ? 0.1 : 0.03) * CGFloat(f.kick))
            head.alpha = 0.92
            glass.alpha = 0.85 + 0.15 * CGFloat(f.kick)
            c.faceHidden = poof(c, f, at: glass.position, size: 1.6, timer: &poofT)
        }
        c.kind = "mirror"
        c.addChild(glass)
        c.addChild(crop)
        c.addChild(frame)
        c.setScale(scale)
        return c
    }

    /// Snow White (skin white as snow, lips red as blood, hair black as ebony). The scene lays her in the
    /// glass coffin (rotated) and sits her up.
    static func snowWhite(scale: CGFloat) -> Critter {
        let figure = SKNode()
        let body = SKSpriteNode(texture: ComicArt.snowWhiteBody(), size: ComicArt.princessSize)
        body.anchorPoint = CGPoint(x: 0.5, y: 0)
        figure.addChild(body)
        let faceAt = CGPoint(x: 0, y: ComicArt.princessFace.y)
        let head = fairyHead(ComicArt.kidFace(hair: ComicArt.Fairy.ebony, long: true, lips: true), side: 84, at: faceAt)
        head.zPosition = 0.2
        figure.addChild(head)
        let bow = SKSpriteNode(texture: ComicArt.hairBow(), size: ComicArt.hairBowSize)
        bow.position = CGPoint(x: 0, y: 46)
        bow.zPosition = 0.3
        bow.setScale(0.8)
        head.addChild(bow)
        var poofT: CGFloat = 0
        let c = Critter { c, f in
            figure.setScale(1 + 0.02 * sin(CGFloat(f.time) * 2))
            c.faceHidden = poof(c, f, at: faceAt, size: 0.8, timer: &poofT)
        }
        c.kind = "princess"
        c.addChild(figure)
        c.setScale(scale)
        return c
    }

    // MARK: Rapunzel

    /// Rapunzel in the tower window (`window` in local points, origin at its bottom center): she leans out
    /// and looks around, and ducks back in now and then. `flag` = at the window.
    static func rapunzel(window: CGSize) -> Critter {
        let mask = SKShapeNode(path: CGPath(roundedRect: CGRect(x: -window.width / 2, y: 0, width: window.width, height: window.height),
                                            cornerWidth: window.width / 2, cornerHeight: window.width / 2, transform: nil))
        mask.fillColor = .white
        mask.strokeColor = .clear
        let crop = SKCropNode()
        crop.maskNode = mask
        let person = SKNode()
        let body = SKSpriteNode(texture: ComicArt.rapunzelBody(), size: ComicArt.rapunzelSize)
        body.anchorPoint = CGPoint(x: 0.5, y: 0)
        person.addChild(body)
        let faceAt = CGPoint(x: 0, y: 112)
        let head = fairyHead(ComicArt.kidFace(hair: ComicArt.Fairy.blonde, long: true), side: 84, at: faceAt)
        head.zPosition = 0.2
        person.addChild(head)
        let k = window.width / ComicArt.rapunzelSize.width * 1.15
        person.setScale(k)
        let hidden = -ComicArt.rapunzelSize.height * k - 4, shown = window.height - 165 * k
        person.position.y = hidden
        crop.addChild(person)
        var poofT: CGFloat = 0
        let c = Critter { c, f in
            c.t -= f.dt
            if c.t <= 0 || (c.wantsSwap && c.flag && c.t > 0.6) {
                c.flag.toggle()
                c.t = c.flag ? .random(in: 5...9) : .random(in: 1.5...3)
            }
            let target = c.flag ? shown + 4 * abs(sin(CGFloat(f.beat) * .pi)) : hidden
            person.position.y += (target - person.position.y) * min(1, f.dt * 6)
            head.zRotation = 0.15 * sin(CGFloat(f.beat) * .pi / 2)
            c.faceHidden = person.position.y < hidden + 6 || poof(c, f, at: CGPoint(x: 0, y: person.position.y + faceAt.y * k), size: 0.5, timer: &poofT)
        }
        c.kind = "rapunzel"
        c.flag = true
        c.t = 4
        c.addChild(crop)
        return c
    }

    // MARK: Bremer Stadtmusikanten

    /// Donkey, dog, cat and rooster standing on each other's backs, each bouncing a little after the one
    /// below. `flag` = giving their "concert" (mouths open, wild shaking) for `t` seconds.
    static func bremenStack(scale: CGFloat) -> Critter {
        func animal(_ tex: @escaping (Bool) -> SKTexture, _ size: CGSize) -> SKSpriteNode {
            let s = SKSpriteNode(texture: tex(false), size: size)
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            return s
        }
        let donkey = animal(ComicArt.donkey, ComicArt.donkeySize)
        let dog = animal(ComicArt.dog, ComicArt.dogSize)
        let cat = animal(ComicArt.cat, ComicArt.catSize)
        let rooster = animal(ComicArt.rooster, ComicArt.roosterSize)
        let dogBase = CGPoint(x: -14, y: ComicArt.donkeyBack - 14)
        let catBase = CGPoint(x: -6, y: ComicArt.dogBack - 10)
        let roosterBase = CGPoint(x: -10, y: ComicArt.catBack - 6)
        donkey.addChild(dog); dog.addChild(cat); cat.addChild(rooster)
        for (n, z) in [(dog, 0.1), (cat, 0.1), (rooster, 0.1)] { n.zPosition = CGFloat(z) }
        let textures: [(SKSpriteNode, (Bool) -> SKTexture)] = [(donkey, ComicArt.donkey), (dog, ComicArt.dog), (cat, ComicArt.cat), (rooster, ComicArt.rooster)]
        let c = Critter { c, f in
            let b = CGFloat(f.beat)
            if c.flag { c.t -= f.dt; if c.t <= 0 { c.flag = false } }
            let wild: CGFloat = c.flag ? 1 : 0
            for (i, (s, tex)) in textures.enumerated() {
                let open = c.flag ? Int(f.beat * 2 + Double(i)) % 2 == 0 : (Int(f.beat) + i) % 4 == 0
                s.texture = tex(open)
                let p = b - CGFloat(i) * 0.12
                let hop = (8 + 16 * wild) * abs(sin(p * .pi))
                let tilt = (0.04 + 0.12 * wild) * sin(p * .pi + CGFloat(i))
                s.zRotation = tilt
                switch i {
                case 0: s.position = CGPoint(x: 0, y: hop * 0.5)
                case 1: s.position = dogBase + CGPoint(x: 0, y: hop)
                case 2: s.position = catBase + CGPoint(x: 0, y: hop)
                default: s.position = roosterBase + CGPoint(x: 0, y: hop)
                }
            }
        }
        c.kind = "bremen"
        c.addChild(donkey)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// Where the four animals' heads are (for their sound words), in the stack critter's coordinates.
    static let bremenHeads: [CGPoint] = [CGPoint(x: 290, y: 240), CGPoint(x: 190, y: 330), CGPoint(x: 110, y: 400), CGPoint(x: 100, y: 520)]

    /// A robber running for his life from `from` to `to`, then gone.
    static func robber(from: CGPoint, to: CGPoint, scale: CGFloat, duration: TimeInterval) -> Critter {
        let frames = [ComicArt.robber(frame: 0), ComicArt.robber(frame: 1)]
        let s = SKSpriteNode(texture: frames[0], size: ComicArt.robberSize)
        s.anchorPoint = CGPoint(x: 0.5, y: 0)
        let c = Critter { _, f in
            s.texture = frames[Int(f.time * 8) % 2]
            s.position.y = 10 * abs(sin(CGFloat(f.time) * 8 * .pi / 2))
        }
        c.addChild(s)
        c.xScale = to.x >= from.x ? scale : -scale
        c.yScale = scale
        c.position = from
        c.run(SKAction.sequence([SKAction.move(to: to, duration: duration), SKAction.removeFromParent()]))
        c.depth = .land
        return c
    }

    // MARK: Cameos

    /// The frog king hops across the floor, one leap per beat, wearing his crown (and a crew face when
    /// one is free: kiss him and he's a prince).
    static func frogKing(y: CGFloat, leftToRight: Bool, scale: CGFloat) -> Critter {
        let upper = SKNode()
        upper.name = "upper"
        let drawn = SKSpriteNode(texture: ComicArt.frogKing(frame: 0), size: ComicArt.frogSize)
        drawn.name = "drawn"
        drawn.anchorPoint = CGPoint(x: 0.5, y: 0)
        upper.addChild(drawn)
        let faceless = SKSpriteNode(texture: ComicArt.frogKing(frame: 0, faceless: true), size: ComicArt.frogSize)
        faceless.name = "faceless"
        faceless.anchorPoint = CGPoint(x: 0.5, y: 0)
        faceless.isHidden = true
        upper.addChild(faceless)
        let face = SKSpriteNode(color: .clear, size: CGSize(width: 76, height: 76))
        face.name = "face"
        face.position = CGPoint(x: 0, y: 92)
        face.zPosition = 0.1
        face.isHidden = true
        upper.addChild(face)
        let crown = SKSpriteNode(texture: ComicArt.crown(), size: ComicArt.crownSize)
        crown.name = "hat"
        crown.position = CGPoint(x: 0, y: 136)
        crown.zPosition = 0.2
        crown.setScale(0.7)
        crown.isHidden = true
        upper.addChild(crown)
        let dir: CGFloat = leftToRight ? 1 : -1
        var lastBeat = -1
        let c = Critter { c, f in
            let beat = Int(f.beat)
            let p = CGFloat(f.beat - floor(f.beat))
            if beat != lastBeat { lastBeat = beat; c.t = c.position.x }
            let leaping = p < 0.55
            let u = min(1, p / 0.55)
            upper.position.y = leaping ? 70 * sin(u * .pi) : 0
            c.position.x = c.t + dir * 130 * abs(c.yScale) * (leaping ? u : 1)
            drawn.texture = ComicArt.frogKing(frame: leaping ? 1 : 0)
            faceless.texture = ComicArt.frogKing(frame: leaping ? 1 : 0, faceless: true)
            if c.position.x < -200 || c.position.x > Stage.canvas.width + 200 { c.removeFromParent() }
        }
        c.kind = "frog"
        c.addChild(upper)
        c.xScale = scale * dir
        c.yScale = scale
        c.position = CGPoint(x: leftToRight ? -120 : Stage.canvas.width + 120, y: y)
        c.t = c.position.x
        c.depth = .land
        return c
    }
}
