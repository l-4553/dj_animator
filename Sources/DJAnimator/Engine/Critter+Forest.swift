import DJAnimatorCore
import SpriteKit

/// The people and things of the Baumhaus act. The tree folk wear crew faces (they may repeat faces and wear
/// those of people on stage, like the dwarfs, so every one of them shows a real face).
extension Critters {
    private static func fPart(_ t: SKTexture, _ size: CGSize, anchor: CGPoint = CGPoint(x: 0.5, y: 0), at p: CGPoint = .zero, z: CGFloat = 0) -> SKSpriteNode {
        let s = SKSpriteNode(texture: t, size: size)
        s.anchorPoint = anchor
        s.position = p
        s.zPosition = z
        return s
    }

    /// Height of a tree person's head centre above their feet (at scale 1).
    static let treeFolkHead: CGFloat = 236

    /// Someone from the tree-house village. `mode`: 0 dances (own style), 1 cheers, 3 DJs at the decks,
    /// 5 hangs from the zip line, 6 sits on a swing.
    static func treeFolk(look: Int = .random(in: 0..<100_000), scale: CGFloat, hat: Int? = nil) -> Critter {
        let figure = SKNode()
        let legs = [-17.0, 17.0].map { x in fPart(ComicArt.treeFolkLimb(arm: false, look), ComicArt.folkLimbSize, anchor: CGPoint(x: 0.5, y: 1), at: CGPoint(x: x, y: 78), z: -0.2) }
        let body = fPart(ComicArt.treeFolkBody(look), ComicArt.folkBodySize, at: CGPoint(x: 0, y: 60))
        let arms = [-1.0, 1.0].map { s in
            fPart(ComicArt.treeFolkLimb(arm: true, look), ComicArt.folkLimbSize, anchor: CGPoint(x: 0.5, y: 0.92), at: CGPoint(x: s * 52, y: 172), z: 0.4)
        }
        arms[0].xScale = -1
        let drawn = SKSpriteNode(texture: ComicArt.treeFolkHead(look), size: ComicArt.folkHeadSize)
        let hat = SKSpriteNode(texture: ComicArt.treeFolkHat(hat ?? look / 5 % 4), size: ComicArt.folkHatSize)
        hat.anchorPoint = CGPoint(x: 0.5, y: 0.2)
        hat.position = CGPoint(x: 0, y: 40)
        hat.setScale(0.78)
        let head = faceHead(drawn: drawn, side: 104, hat: hat)
        head.childNode(withName: "face")?.zPosition = 0.05
        hat.zPosition = 0.1
        head.position = CGPoint(x: 0, y: treeFolkHead)
        head.zPosition = 0.3
        legs.forEach(figure.addChild); figure.addChild(body); figure.addChild(head); arms.forEach(figure.addChild)
        let style = look / 11 % 5, phase = Double(look % 10) / 50
        var poofT: CGFloat = 0
        let c = Critter { c, f in
            let beat = f.beat + phase, b = CGFloat(beat), p = CGFloat(beat - floor(beat)), e = 0.4 + 0.6 * CGFloat(f.energy)
            let s = sin(.pi * b)
            var left: CGFloat = 0.25, right: CGFloat = -0.25, y: CGFloat = 0, rot: CGFloat = 0, squash: CGFloat = 0, leg: CGFloat = 0, nod: CGFloat = 0
            switch c.mode {
            case 1:
                left = -2.7 + 0.3 * s; right = 2.7 + 0.3 * s; y = 46 * e * sin(.pi * p); squash = 0.1 * max(0, 1 - p * 5); nod = 0.1 * s
            case 3:
                left = -0.5 + 0.35 * sin(.pi * b * 2); right = 0.6; rot = 0.06 * s; y = 6 * abs(s); nod = 0.2 * abs(s)
                if Int(beat / 4) % 3 == 2 { right = 2.8 + 0.3 * s }
            case 5:
                left = -2.9; right = 2.9; leg = 0.5 * sin(.pi * b); rot = 0.08 * sin(.pi * b / 2)
            case 6:
                left = -2.6; right = 2.6; leg = -1.2 + 0.3 * s; y = 0
            case 7: // aiming the hose (arms forward), bobbing to the beat
                left = 1.45 + 0.06 * s; right = 1.35 + 0.06 * s; y = 5 * abs(s); rot = -0.05; nod = 0.08 * s
            case 9: // skiing: low crouch, arms forward, knees bouncing over the bumps
                left = 0.9 + 0.1 * s; right = 1.1 + 0.1 * s; leg = 0.25; rot = -0.12; y = -14 + 4 * abs(s); nod = 0.05 * s
            case 8: // flying round the tornado, arms and legs everywhere
                left = -2.2 + 0.8 * sin(b * 7); right = 2.2 + 0.8 * sin(b * 9); leg = 0.7 * sin(b * 8)
            default:
                switch style {
                case 0: y = 30 * e * sin(.pi * p); left = -1.3 * sin(.pi * p); right = -left; squash = 0.1 * max(0, 1 - p * 4)
                case 1: rot = 0.16 * s * e; left = 0.5 - 0.8 * s; right = -0.5 - 0.8 * s; y = 8 * abs(s); nod = 0.15 * s
                case 2: left = -2.1 + 0.5 * sin(2 * .pi * b); right = 2.1 + 0.5 * sin(2 * .pi * b); y = 12 * abs(s)
                case 3: leg = 0.5 * s; left = -1.4 + 0.6 * s; right = 1.4 + 0.6 * s; squash = 0.07 * pow(1 - p, 2); nod = 0.12 * s
                default: rot = 0.1 * sin(.pi * b / 2); left = -1.6 + 1.0 * s; right = 1.6 + 1.0 * sin(.pi * b - 1); y = 10 * abs(sin(.pi * b / 2))
                }
            }
            figure.position.y = y
            figure.zRotation = rot
            figure.yScale = 1 - squash + 0.03 * CGFloat(f.kick); figure.xScale = 1 + squash
            arms[0].zRotation = left; arms[1].zRotation = right
            legs[0].zRotation = leg; legs[1].zRotation = c.mode == 6 ? leg : -leg
            head.zRotation = nod
            c.faceHidden = c.alpha < 0.2 || poof(c, f, at: CGPoint(x: 0, y: treeFolkHead + y), size: 0.9, timer: &poofT)
        }
        c.kind = "treefolk"
        c.addChild(figure)
        c.setScale(scale)
        c.depth = .land
        return c
    }

    /// A swing hanging from a branch (the critter sits at the branch), with someone on it swinging to the beat.
    /// `t` > 0 = swinging high (drop).
    static func treeSwing(scale: CGFloat, phase: Double = .random(in: 0...2)) -> Critter {
        let pivot = SKNode()
        let rope = fPart(ComicArt.swing(), ComicArt.swingSize, anchor: CGPoint(x: 0.5, y: 1))
        pivot.addChild(rope)
        let rider = treeFolk(scale: 0.62)
        rider.mode = 6
        rider.depth = .none
        rider.position = CGPoint(x: 0, y: -ComicArt.swingSize.height + 30 - 60 * 0.62)
        rider.zPosition = 0.5
        pivot.addChild(rider)
        let c = Critter { c, f in
            c.t = max(0, c.t - f.dt)
            let amp: CGFloat = c.t > 0 ? 0.7 : 0.25 + 0.2 * CGFloat(f.energy)
            pivot.zRotation = amp * sin(CGFloat(f.beat + phase) * .pi / 2)
        }
        c.addChild(pivot)
        c.setScale(scale)
        return c
    }

    /// The waterfall: a cliff with water streaming down its cut, foam bubbling at the foot.
    static func waterfall(scale: CGFloat) -> Critter {
        let col = ComicArt.waterfallColumn, sz = ComicArt.waterfallSize
        let crop = SKCropNode()
        let mask = SKSpriteNode(color: .white, size: col.size)
        crop.maskNode = mask
        crop.position = CGPoint(x: col.midX - sz.width / 2, y: col.midY)
        let streaks = [0, 1].map { i -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.waterStreaks(), size: ComicArt.waterStreakSize)
            s.position = CGPoint(x: 0, y: CGFloat(i) * col.height)
            crop.addChild(s)
            return s
        }
        let cliff = fPart(ComicArt.waterfallCliff(), sz, at: .zero, z: 0.1)
        let foam = (0..<5).map { i -> SKSpriteNode in
            let p = SKSpriteNode(texture: ComicArt.puff(), size: ComicArt.puffSize)
            p.position = CGPoint(x: col.midX - sz.width / 2 + CGFloat(i - 2) * 50, y: col.minY + 10)
            p.zPosition = 0.2
            p.setScale(0.5)
            return p
        }
        let c = Critter { _, f in
            let speed = 520 + 300 * CGFloat(f.energy)
            for s in streaks {
                s.position.y -= speed * f.dt
                if s.position.y < -col.height { s.position.y += col.height * 2 }
            }
            for (i, p) in foam.enumerated() {
                let k = CGFloat(f.beat * 2 + Double(i) * 0.37)
                p.setScale(0.45 + 0.15 * abs(sin(k * .pi)) + 0.1 * CGFloat(f.kick))
            }
        }
        c.addChild(crop)
        c.addChild(cliff)
        foam.forEach(c.addChild)
        c.setScale(scale)
        return c
    }

    /// A butterfly fluttering across on a wavy path.
    static func butterfly(leftToRight ltr: Bool, y: CGFloat, scale: CGFloat, duration: TimeInterval) -> Critter {
        let s = fPart(ComicArt.butterfly(.random(in: 0..<4)), ComicArt.butterflySize, anchor: CGPoint(x: 0.5, y: 0.5))
        let phase = Double.random(in: 0...2)
        let c = Critter { _, f in
            let b = CGFloat(f.time * 3 + phase)
            s.xScale = 0.25 + 0.75 * abs(sin(b * .pi * 2))
            s.position.y = 50 * sin(b)
        }
        c.addChild(s)
        c.setScale(scale)
        let from: CGFloat = ltr ? -80 : Stage.canvas.width + 80
        c.position = CGPoint(x: from, y: y)
        c.run(SKAction.sequence([SKAction.moveTo(x: Stage.canvas.width - from, duration: duration), SKAction.removeFromParent()]))
        return c
    }

    /// A garland of paper lanterns on a wire strung from where it stands to `span` away (both ends fixed to
    /// something: a palm, a roof, a pole). The wire sags by `sag`, breathes with the beat, and every lantern
    /// swings on its cord; `t` > 0 = blinking (drop). Built at scale 1: positions are in the parent's units.
    static func garland(span: CGVector, sag: CGFloat = 90, lanternScale: CGFloat = 0.8) -> Critter {
        let wire = SKShapeNode()
        wire.strokeColor = .black
        wire.lineWidth = 4
        wire.lineCap = .round
        let count = max(3, Int(hypot(span.dx, span.dy) / (95 * lanternScale)))
        let lanterns = (0..<count).map { i -> SKSpriteNode in
            let l = fPart(ComicArt.lantern(i, on: true), ComicArt.lanternSize, anchor: CGPoint(x: 0.5, y: 1))
            l.setScale(lanternScale)
            l.zPosition = 0.1
            return l
        }
        let phase = Double.random(in: 0...2)
        var lit = true
        let c = Critter { c, f in
            c.t = max(0, c.t - f.dt)
            let on = c.t > 0 ? Int(f.beat * 4) % 2 == 0 : true
            if on != lit {
                lit = on
                for (i, l) in lanterns.enumerated() { l.texture = ComicArt.lantern(i, on: on) }
            }
            let b = CGFloat(f.beat + phase)
            // The wire breathes (a little deeper on the kick) and its middle drifts sideways in the breeze.
            let s = sag * (1 + 0.07 * sin(b * .pi / 2) + 0.05 * CGFloat(f.kick))
            let ctrl = CGPoint(x: span.dx / 2 + 14 * sin(b * .pi / 4), y: span.dy / 2 - 2 * s)
            let path = CGMutablePath()
            path.move(to: .zero)
            path.addQuadCurve(to: CGPoint(x: span.dx, y: span.dy), control: ctrl)
            wire.path = path
            for (i, l) in lanterns.enumerated() {
                let u = (CGFloat(i) + 0.5) / CGFloat(count), v = 1 - u
                l.position = CGPoint(x: 2 * u * v * ctrl.x + u * u * span.dx, y: 2 * u * v * ctrl.y + u * u * span.dy)
                l.zRotation = 0.12 * sin(b * .pi / 2 + CGFloat(i) * 0.7)
            }
        }
        c.addChild(wire)
        lanterns.forEach(c.addChild)
        c.glows = true
        return c
    }
}
