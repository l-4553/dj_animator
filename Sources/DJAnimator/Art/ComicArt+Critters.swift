import AppKit
import DJAnimatorCore
import SpriteKit

/// Animals, side characters, props and comic text for scene detail.
extension ComicArt {
    // MARK: - Flyers

    static let gullSize = CGSize(width: 96, height: 56)

    /// Seagull, `frame` 0 = wings up, 1 = wings down.
    static func seagull(frame: Int) -> SKTexture {
        texture("gull-\(frame)", gullSize) { c in
            let up = frame == 0
            for side: CGFloat in [-1, 1] {
                let w = CGMutablePath()
                w.move(to: CGPoint(x: 48, y: 26))
                w.addQuadCurve(to: CGPoint(x: 48 + side * 42, y: up ? 50 : 6),
                               control: CGPoint(x: 48 + side * 18, y: up ? 52 : 4))
                w.addQuadCurve(to: CGPoint(x: 48, y: 22), control: CGPoint(x: 48 + side * 26, y: up ? 32 : 18))
                w.closeSubpath()
                inked(c, w, .white, line: 3)
            }
            inked(c, ellipse(50, 24, 20, 9), .white, line: 3)
            inked(c, ellipse(70, 28, 9, 8), .white, line: 3)
            let beak = CGMutablePath()
            beak.move(to: CGPoint(x: 77, y: 30)); beak.addLine(to: CGPoint(x: 92, y: 26)); beak.addLine(to: CGPoint(x: 77, y: 24)); beak.closeSubpath()
            inked(c, beak, NSColor.orange, line: 2)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 70, y: 29, width: 4, height: 4))
        }
    }

    static let batSize = CGSize(width: 100, height: 56)

    static func bat(frame: Int) -> SKTexture {
        texture("bat-\(frame)", batSize) { c in
            let up = frame == 0
            for side: CGFloat in [-1, 1] {
                let w = CGMutablePath()
                w.move(to: CGPoint(x: 50, y: 30))
                let tipY: CGFloat = up ? 52 : 8
                w.addLine(to: CGPoint(x: 50 + side * 46, y: tipY))
                // Scalloped trailing edge
                w.addQuadCurve(to: CGPoint(x: 50 + side * 30, y: tipY - (up ? 14 : -10)), control: CGPoint(x: 50 + side * 40, y: 30))
                w.addQuadCurve(to: CGPoint(x: 50 + side * 14, y: 24), control: CGPoint(x: 50 + side * 20, y: 30))
                w.closeSubpath()
                inked(c, w, NSColor(srgbRed: 0.25, green: 0.1, blue: 0.35, alpha: 1), line: 3)
            }
            inked(c, ellipse(50, 28, 11, 14), NSColor(srgbRed: 0.3, green: 0.15, blue: 0.4, alpha: 1), line: 3)
            c.setFillColor(NSColor.yellow.cgColor)
            c.fillEllipse(in: CGRect(x: 43, y: 30, width: 6, height: 6))
            c.fillEllipse(in: CGRect(x: 51, y: 30, width: 6, height: 6))
        }
    }

    static let parrotSize = CGSize(width: 90, height: 90)

    static func parrot(frame: Int) -> SKTexture {
        texture("parrot-\(frame)", parrotSize) { c in
            let up = frame == 0
            // Tail
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 30, y: 30)); tail.addLine(to: CGPoint(x: 8, y: 6)); tail.addLine(to: CGPoint(x: 22, y: 4)); tail.addLine(to: CGPoint(x: 40, y: 26)); tail.closeSubpath()
            inked(c, tail, NSColor.systemBlue, line: 3)
            inked(c, ellipse(46, 40, 20, 24), Palette.red, line: 4)
            inked(c, ellipse(58, 64, 15, 14), Palette.red, line: 4)
            c.setFillColor(NSColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: 58, y: 62, width: 12, height: 10))
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 63, y: 65, width: 5, height: 5))
            let beak = CGMutablePath()
            beak.move(to: CGPoint(x: 70, y: 66)); beak.addQuadCurve(to: CGPoint(x: 74, y: 50), control: CGPoint(x: 84, y: 62)); beak.addLine(to: CGPoint(x: 68, y: 58)); beak.closeSubpath()
            inked(c, beak, Palette.gold, line: 3)
            // Wing
            let w = CGMutablePath()
            w.move(to: CGPoint(x: 40, y: 46))
            w.addQuadCurve(to: CGPoint(x: up ? 20 : 26, y: up ? 86 : 12), control: CGPoint(x: up ? 14 : 8, y: up ? 60 : 40))
            w.addQuadCurve(to: CGPoint(x: 52, y: 40), control: CGPoint(x: up ? 46 : 44, y: up ? 74 : 20))
            w.closeSubpath()
            inked(c, w, NSColor.systemYellow, line: 3)
        }
    }

    static let dragonSize = CGSize(width: 420, height: 240)

    static func dragonBody() -> SKTexture {
        texture("dragon-body", dragonSize) { c in
            let green = NSColor(srgbRed: 0.2, green: 0.62, blue: 0.3, alpha: 1)
            let belly = NSColor(srgbRed: 0.98, green: 0.85, blue: 0.4, alpha: 1)
            // Tail with spade tip
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 150, y: 110))
            tail.addCurve(to: CGPoint(x: 20, y: 140), control1: CGPoint(x: 90, y: 60), control2: CGPoint(x: 50, y: 170))
            tail.addLine(to: CGPoint(x: 30, y: 122))
            tail.addCurve(to: CGPoint(x: 150, y: 90), control1: CGPoint(x: 60, y: 140), control2: CGPoint(x: 100, y: 50))
            tail.closeSubpath()
            inked(c, tail, green)
            let spade = CGMutablePath()
            spade.move(to: CGPoint(x: 26, y: 132)); spade.addLine(to: CGPoint(x: 4, y: 150)); spade.addLine(to: CGPoint(x: 10, y: 118)); spade.closeSubpath()
            inked(c, spade, Palette.red, line: 4)
            // Body, belly
            inked(c, ellipse(200, 100, 75, 48), green)
            c.saveGState(); c.addPath(ellipse(200, 100, 75, 48)); c.clip()
            c.setFillColor(belly.cgColor); c.fillEllipse(in: CGRect(x: 140, y: 40, width: 130, height: 50))
            c.restoreGState()
            c.addPath(ellipse(200, 100, 75, 48)); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            // Legs
            for x in [170.0, 230.0] {
                inked(c, rounded(CGRect(x: x - 12, y: 34, width: 24, height: 40), 10), green, line: 4)
            }
            // Neck + head
            let neck = CGMutablePath()
            neck.move(to: CGPoint(x: 250, y: 130)); neck.addQuadCurve(to: CGPoint(x: 320, y: 180), control: CGPoint(x: 290, y: 130))
            neck.addLine(to: CGPoint(x: 340, y: 160)); neck.addQuadCurve(to: CGPoint(x: 262, y: 104), control: CGPoint(x: 300, y: 104))
            neck.closeSubpath()
            inked(c, neck, green)
            inked(c, rounded(CGRect(x: 312, y: 150, width: 96, height: 50), 22), green)
            // Horns
            for (x, h) in [(326.0, 34.0), (346.0, 28.0)] {
                let horn = CGMutablePath()
                horn.move(to: CGPoint(x: x, y: 196)); horn.addLine(to: CGPoint(x: x - 14, y: 196 + h)); horn.addLine(to: CGPoint(x: x + 10, y: 198)); horn.closeSubpath()
                inked(c, horn, NSColor(white: 0.95, alpha: 1), line: 3)
            }
            // Eye + nostril + toothy grin
            inked(c, ellipse(350, 182, 9, 10), .white, line: 3)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 352, y: 178, width: 6, height: 8))
            c.fillEllipse(in: CGRect(x: 396, y: 182, width: 5, height: 5))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 360, y: 160)); c.addLine(to: CGPoint(x: 406, y: 162)); c.strokePath()
            c.setFillColor(NSColor.white.cgColor)
            for x in stride(from: 368.0, through: 398, by: 10) {
                let t = CGMutablePath(); t.move(to: CGPoint(x: x, y: 161)); t.addLine(to: CGPoint(x: x + 4, y: 153)); t.addLine(to: CGPoint(x: x + 8, y: 161)); t.closeSubpath()
                c.addPath(t); c.fillPath()
            }
            // Back spikes
            for x in stride(from: 150.0, through: 250, by: 25) {
                let y = 100 + 46 * sqrt(max(0, 1 - pow((x - 200) / 78, 2)))
                let s = CGMutablePath(); s.move(to: CGPoint(x: x - 9, y: y - 4)); s.addLine(to: CGPoint(x: x, y: y + 16)); s.addLine(to: CGPoint(x: x + 9, y: y - 4)); s.closeSubpath()
                inked(c, s, Palette.red, line: 3)
            }
        }
    }

    static let dragonWingSize = CGSize(width: 240, height: 220)

    /// Wing anchored at its root (bottom-left area); frame 0 up, 1 down.
    static func dragonWing(frame: Int) -> SKTexture {
        texture("dragon-wing-\(frame)", dragonWingSize) { c in
            let up = frame == 0
            let root = CGPoint(x: 30, y: up ? 30 : 190)
            let w = CGMutablePath()
            w.move(to: root)
            let tips: [CGPoint] = up
                ? [CGPoint(x: 90, y: 210), CGPoint(x: 160, y: 200), CGPoint(x: 230, y: 150)]
                : [CGPoint(x: 90, y: 10), CGPoint(x: 160, y: 20), CGPoint(x: 230, y: 70)]
            w.addLine(to: tips[0])
            w.addQuadCurve(to: tips[1], control: CGPoint(x: 120, y: up ? 160 : 60))
            w.addQuadCurve(to: tips[2], control: CGPoint(x: 180, y: up ? 140 : 80))
            w.addQuadCurve(to: root, control: CGPoint(x: 140, y: up ? 70 : 150))
            w.closeSubpath()
            inked(c, w, NSColor(srgbRed: 0.45, green: 0.2, blue: 0.55, alpha: 1))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            for t in tips { c.move(to: root); c.addLine(to: t); c.strokePath() }
        }
    }

    // MARK: - Sea life

    static let whaleSize = CGSize(width: 420, height: 200)

    static func whale() -> SKTexture {
        texture("whale", whaleSize) { c in
            let blue = NSColor(srgbRed: 0.25, green: 0.4, blue: 0.75, alpha: 1)
            let fluke = CGMutablePath()
            fluke.move(to: CGPoint(x: 90, y: 80))
            fluke.addQuadCurve(to: CGPoint(x: 10, y: 170), control: CGPoint(x: 40, y: 110))
            fluke.addQuadCurve(to: CGPoint(x: 60, y: 120), control: CGPoint(x: 40, y: 150))
            fluke.addQuadCurve(to: CGPoint(x: 70, y: 180), control: CGPoint(x: 70, y: 150))
            fluke.addQuadCurve(to: CGPoint(x: 110, y: 90), control: CGPoint(x: 90, y: 120))
            fluke.closeSubpath()
            inked(c, fluke, blue)
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 90, y: 70))
            body.addCurve(to: CGPoint(x: 410, y: 80), control1: CGPoint(x: 160, y: 200), control2: CGPoint(x: 400, y: 190))
            body.addQuadCurve(to: CGPoint(x: 90, y: 70), control: CGPoint(x: 260, y: -20))
            body.closeSubpath()
            c.addPath(body); c.setFillColor(blue.cgColor); c.fillPath()
            c.saveGState(); c.addPath(body); c.clip()
            c.setFillColor(NSColor(srgbRed: 0.85, green: 0.9, blue: 0.95, alpha: 1).cgColor)
            c.fillEllipse(in: CGRect(x: 160, y: -10, width: 260, height: 70))
            c.setStrokeColor(NSColor(srgbRed: 0.6, green: 0.7, blue: 0.8, alpha: 1).cgColor); c.setLineWidth(3)
            for x in stride(from: 220.0, through: 380, by: 22) { c.move(to: CGPoint(x: x, y: 0)); c.addLine(to: CGPoint(x: x + 10, y: 50)); c.strokePath() }
            c.restoreGState()
            c.addPath(body); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            inked(c, ellipse(340, 100, 10, 11), .white, line: 3)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 341, y: 97, width: 6, height: 8))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(4)
            c.move(to: CGPoint(x: 360, y: 74)); c.addQuadCurve(to: CGPoint(x: 400, y: 84), control: CGPoint(x: 384, y: 68)); c.strokePath()
            inked(c, ellipse(300, 150, 8, 4), NSColor(white: 0.15, alpha: 1), line: 2)
        }
    }

    static let spoutSize = CGSize(width: 140, height: 170)

    static func spout() -> SKTexture {
        texture("spout", spoutSize) { c in
            let water = NSColor(srgbRed: 0.75, green: 0.9, blue: 1, alpha: 1)
            for (dx, h) in [(-30.0, 110.0), (0.0, 150.0), (30.0, 110.0)] {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 70, y: 6)); p.addQuadCurve(to: CGPoint(x: 70 + dx * 1.6, y: h), control: CGPoint(x: 70 + dx * 0.2, y: h * 0.8))
                c.addPath(p); c.setStrokeColor(ink.cgColor); c.setLineWidth(14); c.strokePath()
                c.addPath(p); c.setStrokeColor(water.cgColor); c.setLineWidth(8); c.strokePath()
            }
            for (x, y) in [(22.0, 110.0), (118.0, 112.0), (70.0, 158.0), (40.0, 140.0), (100.0, 142.0)] {
                inked(c, ellipse(x, y, 8, 8), water, line: 3)
            }
        }
    }

    static let fishSize = CGSize(width: 96, height: 54)

    static func fish(_ variant: Int) -> SKTexture {
        let colors: [NSColor] = [.systemOrange, .systemTeal, .systemPink, .systemYellow]
        let color = colors[variant % colors.count]
        return texture("fish-\(variant)", fishSize) { c in
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 26, y: 27)); tail.addLine(to: CGPoint(x: 4, y: 46)); tail.addLine(to: CGPoint(x: 4, y: 8)); tail.closeSubpath()
            inked(c, tail, color, line: 3)
            inked(c, ellipse(54, 27, 34, 19), color, line: 4)
            c.setStrokeColor(color.blended(withFraction: 0.35, of: .black)!.cgColor); c.setLineWidth(3)
            for x in [44.0, 56.0] { c.move(to: CGPoint(x: x, y: 12)); c.addLine(to: CGPoint(x: x, y: 42)); c.strokePath() }
            inked(c, ellipse(76, 32, 6, 6), .white, line: 2)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 76, y: 30, width: 4, height: 4))
        }
    }

    static let sharkSize = CGSize(width: 340, height: 170)

    /// Whole shark, facing right, toothy grin.
    static func shark() -> SKTexture {
        texture("shark", sharkSize) { c in
            let grey = NSColor(srgbRed: 0.45, green: 0.5, blue: 0.58, alpha: 1)
            // Tail
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 70, y: 84)); tail.addLine(to: CGPoint(x: 8, y: 150)); tail.addLine(to: CGPoint(x: 30, y: 84)); tail.addLine(to: CGPoint(x: 10, y: 22)); tail.closeSubpath()
            inked(c, tail, grey)
            // Dorsal + pectoral fins
            let dorsal = CGMutablePath()
            dorsal.move(to: CGPoint(x: 150, y: 110)); dorsal.addQuadCurve(to: CGPoint(x: 196, y: 166), control: CGPoint(x: 168, y: 150)); dorsal.addQuadCurve(to: CGPoint(x: 214, y: 112), control: CGPoint(x: 196, y: 130)); dorsal.closeSubpath()
            inked(c, dorsal, grey)
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 50, y: 84))
            body.addCurve(to: CGPoint(x: 334, y: 80), control1: CGPoint(x: 120, y: 140), control2: CGPoint(x: 290, y: 140))
            body.addCurve(to: CGPoint(x: 50, y: 84), control1: CGPoint(x: 290, y: 20), control2: CGPoint(x: 120, y: 30))
            body.closeSubpath()
            c.addPath(body); c.setFillColor(grey.cgColor); c.fillPath()
            c.saveGState(); c.addPath(body); c.clip()
            c.setFillColor(NSColor(white: 0.95, alpha: 1).cgColor)
            c.fillEllipse(in: CGRect(x: 110, y: 10, width: 240, height: 66))
            c.restoreGState()
            c.addPath(body); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            let pec = CGMutablePath()
            pec.move(to: CGPoint(x: 200, y: 66)); pec.addLine(to: CGPoint(x: 166, y: 24)); pec.addLine(to: CGPoint(x: 236, y: 60)); pec.closeSubpath()
            inked(c, pec, grey, line: 4)
            // Gills, eye, grin
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            for x in [236.0, 248.0, 260.0] { c.move(to: CGPoint(x: x, y: 74)); c.addQuadCurve(to: CGPoint(x: x, y: 104), control: CGPoint(x: x - 6, y: 89)); c.strokePath() }
            inked(c, ellipse(292, 98, 9, 10), .white, line: 3)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 293, y: 94, width: 6, height: 8))
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: 262, y: 66)); mouth.addQuadCurve(to: CGPoint(x: 326, y: 72), control: CGPoint(x: 300, y: 50))
            mouth.addQuadCurve(to: CGPoint(x: 262, y: 66), control: CGPoint(x: 296, y: 66)); mouth.closeSubpath()
            inked(c, mouth, NSColor(srgbRed: 0.6, green: 0.1, blue: 0.15, alpha: 1), line: 3)
            c.setFillColor(NSColor.white.cgColor)
            for x in stride(from: 270.0, through: 314, by: 9) {
                let tooth = CGMutablePath(); tooth.move(to: CGPoint(x: x, y: 66)); tooth.addLine(to: CGPoint(x: x + 4, y: 59)); tooth.addLine(to: CGPoint(x: x + 8, y: 67)); tooth.closeSubpath()
                c.addPath(tooth); c.fillPath()
            }
        }
    }

    static let foamSize = CGSize(width: 300, height: 44)

    /// White foam crest with an ink edge: sits on the waterline in front of anything half in the water.
    static func foam() -> SKTexture {
        texture("foam", foamSize) { c in
            var puffs: [CGPath] = []
            for i in 0..<7 {
                let x = 24 + CGFloat(i) * 42
                puffs.append(ellipse(x, 20, 26, i % 2 == 0 ? 15 : 12))
            }
            blob(c, puffs, .white, line: 4)
        }
    }

    static let finSize = CGSize(width: 100, height: 80)

    static func sharkFin() -> SKTexture {
        texture("fin", finSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 8, y: 14))
            p.addQuadCurve(to: CGPoint(x: 70, y: 74), control: CGPoint(x: 30, y: 60))
            p.addQuadCurve(to: CGPoint(x: 92, y: 14), control: CGPoint(x: 66, y: 40))
            p.closeSubpath()
            inked(c, p, NSColor(srgbRed: 0.45, green: 0.5, blue: 0.58, alpha: 1))
            c.setStrokeColor(NSColor.white.cgColor); c.setLineWidth(6)
            c.move(to: CGPoint(x: 0, y: 12)); c.addLine(to: CGPoint(x: 100, y: 12)); c.strokePath()
        }
    }

    static let tentacleSize = CGSize(width: 150, height: 440)

    static func tentacle() -> SKTexture {
        texture("tentacle", tentacleSize) { c in
            let purple = NSColor(srgbRed: 0.6, green: 0.25, blue: 0.6, alpha: 1)
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 30, y: 0))
            p.addCurve(to: CGPoint(x: 110, y: 420), control1: CGPoint(x: 10, y: 200), control2: CGPoint(x: 150, y: 260))
            p.addQuadCurve(to: CGPoint(x: 90, y: 380), control: CGPoint(x: 120, y: 380))
            p.addCurve(to: CGPoint(x: 100, y: 0), control1: CGPoint(x: 120, y: 260), control2: CGPoint(x: 70, y: 200))
            p.closeSubpath()
            inked(c, p, purple)
            c.setFillColor(NSColor(srgbRed: 1, green: 0.75, blue: 0.85, alpha: 1).cgColor)
            for i in 0..<8 {
                let t = CGFloat(i) / 8
                c.fillEllipse(in: CGRect(x: 70 + 16 * sin(t * 5), y: 20 + t * 340, width: 14, height: 12))
            }
        }
    }

    static let rockSize = CGSize(width: 260, height: 130)

    static func rock() -> SKTexture {
        texture("rock", rockSize) { c in
            blob(c, [ellipse(90, 50, 80, 48), ellipse(170, 46, 80, 40), ellipse(130, 74, 60, 44)], Palette.stone)
            c.setFillColor(Palette.stone.blended(withFraction: 0.35, of: .white)!.cgColor)
            c.fillEllipse(in: CGRect(x: 100, y: 88, width: 50, height: 16))
            c.setFillColor(Palette.leaf.cgColor)
            c.fillEllipse(in: CGRect(x: 30, y: 16, width: 30, height: 10))
        }
    }

    static let mermaidSize = CGSize(width: 130, height: 170)

    /// Mermaid upper body (hair, torso, shell top) anchored at the waist (bottom center).
    /// `faceless` leaves out the head so a crew face can sit on the hair.
    static func mermaidTop(hair: Int, faceless: Bool = false) -> SKTexture {
        let hairs: [NSColor] = [Palette.red, NSColor.systemPurple, NSColor.systemYellow]
        let hairColor = hairs[hair % hairs.count]
        return texture("mermaid-top-\(hair)-\(faceless)", mermaidSize) { c in
            // Long hair behind
            let h = CGMutablePath()
            h.move(to: CGPoint(x: 40, y: 150))
            h.addCurve(to: CGPoint(x: 26, y: 20), control1: CGPoint(x: 10, y: 120), control2: CGPoint(x: 40, y: 60))
            h.addLine(to: CGPoint(x: 104, y: 24))
            h.addCurve(to: CGPoint(x: 90, y: 150), control1: CGPoint(x: 90, y: 60), control2: CGPoint(x: 120, y: 120))
            h.closeSubpath()
            inked(c, h, hairColor)
            inked(c, rounded(CGRect(x: 44, y: 6, width: 42, height: 70), 18), Palette.skins[0])
            for x in [54.0, 76.0] { inked(c, ellipse(x, 58, 11, 9), NSColor.systemPurple, line: 3) }
            if faceless { return }
            inked(c, ellipse(65, 118, 30, 32), Palette.skins[0])
            // Bangs
            let b = CGMutablePath()
            b.move(to: CGPoint(x: 34, y: 124)); b.addQuadCurve(to: CGPoint(x: 96, y: 124), control: CGPoint(x: 66, y: 172)); b.addQuadCurve(to: CGPoint(x: 34, y: 124), control: CGPoint(x: 66, y: 136)); b.closeSubpath()
            inked(c, b, hairColor, line: 4)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 52, y: 112, width: 7, height: 9))
            c.fillEllipse(in: CGRect(x: 71, y: 112, width: 7, height: 9))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 56, y: 100)); c.addQuadCurve(to: CGPoint(x: 74, y: 100), control: CGPoint(x: 65, y: 92)); c.strokePath()
        }
    }

    static let mermaidTailSize = CGSize(width: 150, height: 130)

    /// Tail anchored at its top center (the waist).
    static func mermaidTail() -> SKTexture {
        texture("mermaid-tail", mermaidTailSize) { c in
            let teal = NSColor(srgbRed: 0.1, green: 0.7, blue: 0.6, alpha: 1)
            let t = CGMutablePath()
            t.move(to: CGPoint(x: 52, y: 126)); t.addLine(to: CGPoint(x: 98, y: 126))
            t.addQuadCurve(to: CGPoint(x: 80, y: 30), control: CGPoint(x: 110, y: 70))
            t.addLine(to: CGPoint(x: 70, y: 30))
            t.addQuadCurve(to: CGPoint(x: 52, y: 126), control: CGPoint(x: 40, y: 70))
            t.closeSubpath()
            inked(c, t, teal)
            let fin = CGMutablePath()
            fin.move(to: CGPoint(x: 75, y: 36))
            fin.addQuadCurve(to: CGPoint(x: 10, y: 6), control: CGPoint(x: 30, y: 36))
            fin.addQuadCurve(to: CGPoint(x: 75, y: 20), control: CGPoint(x: 50, y: 4))
            fin.addQuadCurve(to: CGPoint(x: 140, y: 6), control: CGPoint(x: 100, y: 4))
            fin.addQuadCurve(to: CGPoint(x: 75, y: 36), control: CGPoint(x: 120, y: 36))
            fin.closeSubpath()
            inked(c, fin, teal.blended(withFraction: 0.25, of: .white)!)
            c.setStrokeColor(teal.blended(withFraction: 0.4, of: .black)!.cgColor); c.setLineWidth(2)
            for y in stride(from: 50.0, through: 110, by: 16) {
                c.move(to: CGPoint(x: 60, y: y)); c.addQuadCurve(to: CGPoint(x: 90, y: y), control: CGPoint(x: 75, y: y - 8)); c.strokePath()
            }
        }
    }

    static let crabSize = CGSize(width: 120, height: 80)

    static func crab(claws: Int) -> SKTexture {
        texture("crab-\(claws)", crabSize) { c in
            let red = NSColor(srgbRed: 0.92, green: 0.28, blue: 0.2, alpha: 1)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(5)
            for (x, d) in [(36.0, -1.0), (46.0, -1.0), (74.0, 1.0), (84.0, 1.0)] {
                c.move(to: CGPoint(x: x, y: 24)); c.addLine(to: CGPoint(x: x + d * 16, y: 4)); c.strokePath()
            }
            let open = claws == 0
            for side: CGFloat in [-1, 1] {
                let cx = 60 + side * 44
                inked(c, ellipse(cx, 52, 14, 12), red, line: 4)
                if open {
                    c.setFillColor(NSColor(srgbRed: 0.96, green: 0.86, blue: 0.68, alpha: 1).cgColor)
                    c.fillEllipse(in: CGRect(x: cx - 4, y: 54, width: 8, height: 10))
                }
                c.setLineWidth(5)
                c.move(to: CGPoint(x: 60 + side * 22, y: 34)); c.addLine(to: CGPoint(x: cx, y: 44)); c.strokePath()
            }
            inked(c, ellipse(60, 30, 30, 20), red)
            for x in [52.0, 68.0] {
                c.setLineWidth(3); c.move(to: CGPoint(x: x, y: 46)); c.addLine(to: CGPoint(x: x, y: 60)); c.strokePath()
                inked(c, ellipse(x, 64, 6, 6), .white, line: 2)
                c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: x - 2, y: 62, width: 4, height: 4))
            }
        }
    }

    // MARK: - Knights

    static let knightSize = CGSize(width: 110, height: 170)

    /// Knight body (helmet, torso, shield) anchored at the hips; legs are separate.
    /// The visor slit in the knight texture (crew eyes show through it, see `Critters.knight`).
    static let knightVisor = CGRect(x: 40, y: 103, width: 34, height: 11)
    /// Where the eyes are in a face cutout (see `FaceCutout`): height from the bottom, and the share of the
    /// width they span (outer corners).
    static let cutoutEyeLine: CGFloat = 0.48
    static let cutoutEyeSpan: CGFloat = 0.4

    static func knight(plume: Int) -> SKTexture {
        let plumes: [NSColor] = [Palette.red, NSColor.systemBlue, NSColor.systemPurple]
        return texture("knight-\(plume)", knightSize) { c in
            let steel = NSColor(srgbRed: 0.78, green: 0.8, blue: 0.86, alpha: 1)
            // Plume
            let pl = CGMutablePath()
            pl.move(to: CGPoint(x: 56, y: 150)); pl.addQuadCurve(to: CGPoint(x: 20, y: 140), control: CGPoint(x: 36, y: 172)); pl.addQuadCurve(to: CGPoint(x: 56, y: 140), control: CGPoint(x: 40, y: 150)); pl.closeSubpath()
            inked(c, pl, plumes[plume % plumes.count], line: 3)
            // Torso
            inked(c, rounded(CGRect(x: 32, y: 6, width: 48, height: 72), 14), steel)
            c.setFillColor(steel.blended(withFraction: 0.3, of: .white)!.cgColor)
            c.fill(CGRect(x: 40, y: 50, width: 10, height: 20))
            // Helmet
            inked(c, rounded(CGRect(x: 30, y: 76, width: 52, height: 68), 24), steel)
            inked(c, rounded(knightVisor, 4), NSColor(white: 0.1, alpha: 1), line: 3)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 56, y: 82)); c.addLine(to: CGPoint(x: 56, y: 100)); c.strokePath()
            // Shield
            let s = CGMutablePath()
            s.move(to: CGPoint(x: 62, y: 70)); s.addLine(to: CGPoint(x: 104, y: 70))
            s.addLine(to: CGPoint(x: 104, y: 40)); s.addQuadCurve(to: CGPoint(x: 83, y: 6), control: CGPoint(x: 102, y: 16))
            s.addQuadCurve(to: CGPoint(x: 62, y: 40), control: CGPoint(x: 64, y: 16))
            s.closeSubpath()
            inked(c, s, NSColor.systemBlue)
            c.setFillColor(Palette.gold.cgColor)
            c.fill(CGRect(x: 79, y: 18, width: 8, height: 46))
            c.fill(CGRect(x: 66, y: 44, width: 34, height: 8))
        }
    }

    static let knightLegSize = CGSize(width: 26, height: 50)

    static func knightLeg() -> SKTexture {
        texture("knight-leg", knightLegSize) { c in
            inked(c, rounded(CGRect(x: 5, y: 12, width: 16, height: 36), 6), NSColor(srgbRed: 0.7, green: 0.72, blue: 0.78, alpha: 1), line: 4)
            inked(c, rounded(CGRect(x: 2, y: 3, width: 24, height: 13), 5), NSColor(white: 0.3, alpha: 1), line: 4)
        }
    }

    static let swordSize = CGSize(width: 30, height: 110)

    /// Sword anchored at the grip (bottom).
    static func sword() -> SKTexture {
        texture("sword", swordSize) { c in
            inked(c, rounded(CGRect(x: 10, y: 4, width: 10, height: 22), 4), Palette.woodDark, line: 3)
            inked(c, rounded(CGRect(x: 2, y: 24, width: 26, height: 8), 3), Palette.gold, line: 3)
            let b = CGMutablePath()
            b.move(to: CGPoint(x: 9, y: 32)); b.addLine(to: CGPoint(x: 15, y: 106)); b.addLine(to: CGPoint(x: 21, y: 32)); b.closeSubpath()
            inked(c, b, NSColor(white: 0.92, alpha: 1), line: 3)
        }
    }

    // MARK: - Props

    static let chestSize = CGSize(width: 150, height: 120)

    static func treasureChest() -> SKTexture {
        texture("chest", chestSize) { c in
            // Open lid
            inked(c, rounded(CGRect(x: 18, y: 64, width: 114, height: 46), 16), Palette.wood)
            // Gold pile
            blob(c, [ellipse(52, 64, 26, 16), ellipse(80, 70, 30, 18), ellipse(104, 62, 22, 14)], Palette.gold, line: 4)
            c.setFillColor(NSColor(srgbRed: 1, green: 0.95, blue: 0.6, alpha: 1).cgColor)
            for (x, y) in [(60.0, 72.0), (86.0, 78.0), (102.0, 66.0)] { c.fillEllipse(in: CGRect(x: x, y: y, width: 9, height: 6)) }
            inked(c, ellipse(70, 84, 9, 9), NSColor.systemPink, line: 3)
            // Box
            inked(c, rounded(CGRect(x: 14, y: 6, width: 122, height: 62), 8), Palette.wood)
            c.setFillColor(Palette.gold.cgColor)
            c.fill(CGRect(x: 14, y: 30, width: 122, height: 8))
            inked(c, rounded(CGRect(x: 64, y: 22, width: 22, height: 24), 4), Palette.gold, line: 3)
        }
    }

    static func shell(_ kind: Int) -> SKTexture {
        texture("shell-\(kind)", CGSize(width: 60, height: 50)) { c in
            if kind % 2 == 0 {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 30, y: 6))
                p.addCurve(to: CGPoint(x: 30, y: 6), control1: CGPoint(x: -10, y: 40), control2: CGPoint(x: 70, y: 40))
                inked(c, p, NSColor(srgbRed: 1, green: 0.75, blue: 0.7, alpha: 1), line: 4)
                c.setStrokeColor(ink.cgColor); c.setLineWidth(2)
                for dx in [-12.0, 0, 12] { c.move(to: CGPoint(x: 30, y: 6)); c.addLine(to: CGPoint(x: 30 + dx, y: 32)); c.strokePath() }
            } else {
                let p = CGMutablePath()
                for i in 0..<10 {
                    let a = CGFloat(i) / 10 * 2 * .pi + .pi / 2
                    let r: CGFloat = i % 2 == 0 ? 22 : 9
                    let pt = CGPoint(x: 30 + cos(a) * r, y: 25 + sin(a) * r)
                    i == 0 ? p.move(to: pt) : p.addLine(to: pt)
                }
                p.closeSubpath()
                inked(c, p, NSColor.systemOrange, line: 3)
            }
        }
    }

    static let barrelSize = CGSize(width: 70, height: 86)

    static func barrel() -> SKTexture {
        texture("barrel", barrelSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 12, y: 6)); p.addLine(to: CGPoint(x: 58, y: 6))
            p.addQuadCurve(to: CGPoint(x: 58, y: 80), control: CGPoint(x: 72, y: 43))
            p.addLine(to: CGPoint(x: 12, y: 80))
            p.addQuadCurve(to: CGPoint(x: 12, y: 6), control: CGPoint(x: -2, y: 43))
            p.closeSubpath()
            inked(c, p, Palette.wood)
            c.setFillColor(NSColor(white: 0.25, alpha: 1).cgColor)
            c.fill(CGRect(x: 4, y: 18, width: 62, height: 7))
            c.fill(CGRect(x: 4, y: 60, width: 62, height: 7))
            c.addPath(p); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
        }
    }

    static let pennantSize = CGSize(width: 76, height: 40)

    /// Castle pennant, pole edge on the left.
    static func pennant() -> SKTexture {
        texture("pennant", pennantSize) { c in
            let f = CGMutablePath()
            f.move(to: CGPoint(x: 3, y: 37)); f.addLine(to: CGPoint(x: 72, y: 22)); f.addLine(to: CGPoint(x: 3, y: 4)); f.closeSubpath()
            inked(c, f, Palette.red, line: 4)
            c.setFillColor(Palette.gold.cgColor)
            c.fillEllipse(in: CGRect(x: 14, y: 15, width: 12, height: 12))
        }
    }

    /// Cloth banner with `text`, rope side on the right; width fits the text.
    static func banner(_ text: String) -> (SKTexture, CGSize) {
        let fontSize: CGFloat = 64
        let font = NSFont(name: "Impact", size: fontSize) ?? NSFont.systemFont(ofSize: fontSize, weight: .black)
        let textW = min(1100, NSAttributedString(string: text, attributes: [.font: font]).size().width)
        let size = CGSize(width: ceil(textW + 120), height: 120)
        let tex = texture("banner-\(text)", size) { c in
            let r = CGRect(x: 20, y: 14, width: size.width - 40, height: 92)
            let p = CGMutablePath()
            p.move(to: CGPoint(x: r.minX, y: r.minY)); p.addLine(to: CGPoint(x: r.minX + 26, y: r.midY)); p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
            p.addLine(to: CGPoint(x: r.maxX, y: r.maxY)); p.addLine(to: CGPoint(x: r.maxX, y: r.minY)); p.closeSubpath()
            inked(c, p, NSColor(srgbRed: 1, green: 0.96, blue: 0.85, alpha: 1))
            drawText(c, text, in: r.insetBy(dx: 30, dy: 0), size: fittingSize(text, width: r.width - 60, size: fontSize), color: Palette.red, stroke: 3)
        }
        return (tex, size)
    }

    static let villagerSize = CGSize(width: 100, height: 120)

    /// Castle folk peeking out of windows (head and shoulders, anchored bottom center):
    /// 0 princess, 1 king, 2 guard, 3 old lady.
    static func villager(_ kind: Int) -> SKTexture {
        texture("villager-\(kind % 4)", villagerSize) { c in
            let k = kind % 4
            let clothes: [NSColor] = [.systemPink, Palette.red, NSColor(white: 0.7, alpha: 1), .systemPurple]
            inked(c, ellipse(50, 8, 44, 30), clothes[k])
            let skin = Palette.skins[[0, 1, 2, 0][k]]
            if k == 0 || k == 3 { // hair behind
                inked(c, ellipse(50, 66, 36, 38), k == 0 ? NSColor.systemYellow : NSColor(white: 0.85, alpha: 1))
            }
            inked(c, ellipse(50, 64, 30, 32), skin)
            switch k {
            case 0, 1: // crown
                let cr = CGMutablePath()
                cr.move(to: CGPoint(x: 28, y: 90)); cr.addLine(to: CGPoint(x: 28, y: 112)); cr.addLine(to: CGPoint(x: 39, y: 100))
                cr.addLine(to: CGPoint(x: 50, y: 116)); cr.addLine(to: CGPoint(x: 61, y: 100)); cr.addLine(to: CGPoint(x: 72, y: 112)); cr.addLine(to: CGPoint(x: 72, y: 90)); cr.closeSubpath()
                inked(c, cr, Palette.gold, line: 3)
                if k == 1 { inked(c, ellipse(50, 44, 26, 18), .white, line: 3) } // beard
            case 2: // helmet
                inked(c, rounded(CGRect(x: 18, y: 66, width: 64, height: 40), 18), NSColor(white: 0.75, alpha: 1), line: 4)
            default: // bun + glasses
                inked(c, ellipse(50, 102, 14, 12), NSColor(white: 0.85, alpha: 1), line: 3)
                c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
                c.strokeEllipse(in: CGRect(x: 30, y: 60, width: 16, height: 14)); c.strokeEllipse(in: CGRect(x: 54, y: 60, width: 16, height: 14))
            }
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 36, y: 63, width: 7, height: 8))
            c.fillEllipse(in: CGRect(x: 57, y: 63, width: 7, height: 8))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 42, y: 50)); c.addQuadCurve(to: CGPoint(x: 58, y: 50), control: CGPoint(x: 50, y: k == 2 ? 50 : 44)); c.strokePath()
        }
    }

    static let panSize = CGSize(width: 90, height: 40)

    /// Frying pan, handle on the left (anchor there).
    static func fryingPan() -> SKTexture {
        texture("pan", panSize) { c in
            inked(c, rounded(CGRect(x: 2, y: 15, width: 40, height: 10), 4), Palette.woodDark, line: 3)
            inked(c, ellipse(64, 20, 24, 17), NSColor(white: 0.25, alpha: 1), line: 4)
        }
    }

    static let treeSize = CGSize(width: 280, height: 380)

    /// Tree anchored at the trunk's foot: 0 round oak, 1 pine.
    static func tree(_ kind: Int) -> SKTexture {
        texture("tree-\(kind % 2)", treeSize) { c in
            inked(c, rounded(CGRect(x: 124, y: 4, width: 32, height: 170), 10), Palette.woodDark)
            if kind % 2 == 0 {
                blob(c, [ellipse(140, 250, 110, 90), ellipse(76, 200, 62, 56), ellipse(204, 200, 62, 56), ellipse(140, 320, 70, 52)],
                     NSColor(srgbRed: 0.2, green: 0.55, blue: 0.25, alpha: 1))
                c.setFillColor(NSColor(srgbRed: 0.35, green: 0.7, blue: 0.35, alpha: 1).cgColor)
                c.fillEllipse(in: CGRect(x: 100, y: 280, width: 70, height: 40))
            } else {
                for (i, (y, w)) in [(120.0, 130.0), (200.0, 105.0), (275.0, 78.0)].enumerated() {
                    let p = CGMutablePath()
                    p.move(to: CGPoint(x: 140 - w, y: y)); p.addLine(to: CGPoint(x: 140, y: y + 110 - CGFloat(i) * 8)); p.addLine(to: CGPoint(x: 140 + w, y: y)); p.closeSubpath()
                    inked(c, p, NSColor(srgbRed: 0.1, green: 0.45 + CGFloat(i) * 0.05, blue: 0.3, alpha: 1))
                }
            }
        }
    }

    static let torchSize = CGSize(width: 34, height: 80)

    static func torch() -> SKTexture {
        texture("torch", torchSize) { c in
            inked(c, rounded(CGRect(x: 12, y: 4, width: 10, height: 56), 4), Palette.woodDark, line: 3)
            inked(c, rounded(CGRect(x: 6, y: 52, width: 22, height: 12), 4), NSColor(white: 0.35, alpha: 1), line: 3)
        }
    }

    static let flameSize = CGSize(width: 50, height: 70)

    /// Flame anchored at its base.
    static func flame() -> SKTexture {
        texture("flame", flameSize) { c in
            func drop(_ w: CGFloat, _ h: CGFloat) -> CGPath {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 25, y: 4 + h))
                p.addQuadCurve(to: CGPoint(x: 25 - w, y: 14), control: CGPoint(x: 25 - w, y: 4 + h * 0.5))
                p.addQuadCurve(to: CGPoint(x: 25 + w, y: 14), control: CGPoint(x: 25, y: -6))
                p.addQuadCurve(to: CGPoint(x: 25, y: 4 + h), control: CGPoint(x: 25 + w, y: 4 + h * 0.5))
                p.closeSubpath()
                return p
            }
            inked(c, drop(20, 62), NSColor.systemOrange, line: 3)
            c.addPath(drop(11, 38)); c.setFillColor(NSColor.systemYellow.cgColor); c.fillPath()
        }
    }

    static func twinkleStar() -> SKTexture {
        texture("star", CGSize(width: 32, height: 32)) { c in
            let p = CGMutablePath()
            for i in 0..<8 {
                let a = CGFloat(i) / 8 * 2 * .pi
                let r: CGFloat = i % 2 == 0 ? 15 : 4
                let pt = CGPoint(x: 16 + cos(a) * r, y: 16 + sin(a) * r)
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            p.closeSubpath()
            c.addPath(p); c.setFillColor(NSColor(srgbRed: 1, green: 0.97, blue: 0.75, alpha: 1).cgColor); c.fillPath()
        }
    }

    // MARK: - Comic text

    enum BurstStyle: CaseIterable { case star, boom, jagged }

    static let burstColors: [(NSColor, NSColor)] = [
        (Palette.red, Palette.gold),
        (NSColor.systemPurple, NSColor.cyan),
        (NSColor.systemBlue, NSColor.systemYellow),
        (NSColor.systemOrange, NSColor(srgbRed: 1, green: 0.95, blue: 0.7, alpha: 1)),
        (NSColor.systemPink, NSColor.systemYellow),
        (NSColor(srgbRed: 0.1, green: 0.6, blue: 0.3, alpha: 1), NSColor.systemYellow),
    ]

    /// Comic "BOOM!" style burst in one of several shapes and color pairs.
    static func burst(_ word: String, style: BurstStyle, color: Int) -> SKTexture {
        let (outer, inner) = burstColors[color % burstColors.count]
        return texture("burst-\(word)-\(style)-\(color)", burstSize) { c in
            let center = CGPoint(x: 280, y: 170)
            switch style {
            case .star:
                func star(_ scale: CGFloat) -> CGPath {
                    let p = CGMutablePath()
                    let n = 18
                    for i in 0..<(n * 2) {
                        let a = CGFloat(i) / CGFloat(n * 2) * 2 * .pi
                        let r: CGFloat = (i % 2 == 0 ? 1 : 0.72) * scale
                        let pt = CGPoint(x: center.x + cos(a) * r * 270, y: center.y + sin(a) * r * 160)
                        i == 0 ? p.move(to: pt) : p.addLine(to: pt)
                    }
                    p.closeSubpath()
                    return p
                }
                inked(c, star(1), outer)
                inked(c, star(0.8), inner, line: 4)
            case .boom:
                var outerPuffs: [CGPath] = [], innerPuffs: [CGPath] = []
                for i in 0..<12 {
                    let a = CGFloat(i) / 12 * 2 * .pi
                    outerPuffs.append(ellipse(center.x + cos(a) * 200, center.y + sin(a) * 105, 62, 52))
                    innerPuffs.append(ellipse(center.x + cos(a) * 150, center.y + sin(a) * 78, 52, 44))
                }
                blob(c, outerPuffs + [ellipse(center.x, center.y, 210, 120)], outer)
                blob(c, innerPuffs + [ellipse(center.x, center.y, 160, 90)], inner, line: 4)
            case .jagged:
                let seed = word.utf8.reduce(UInt64(7)) { $0 &* 31 &+ UInt64($1) }
                func jag(_ scale: CGFloat) -> CGPath {
                    let p = CGMutablePath()
                    let n = 13
                    var rng2 = SplitMix64(seed: seed)
                    for i in 0..<(n * 2) {
                        let a = CGFloat(i) / CGFloat(n * 2) * 2 * .pi
                        let jitter = CGFloat(rng2.next() % 100) / 100 * 0.35
                        let r: CGFloat = (i % 2 == 0 ? 1 - jitter * 0.5 : 0.62 + jitter * 0.3) * scale
                        let pt = CGPoint(x: center.x + cos(a) * r * 275, y: center.y + sin(a) * r * 165)
                        i == 0 ? p.move(to: pt) : p.addLine(to: pt)
                    }
                    p.closeSubpath()
                    return p
                }
                inked(c, jag(1), outer)
                inked(c, jag(0.78), inner, line: 4)
            }
            let size = fittingSize(word, width: 440, size: 104)
            drawText(c, word, in: CGRect(x: 0, y: 0, width: 560, height: 340), size: size, color: .white, stroke: 5)
        }
    }

    static let bubbleSize = CGSize(width: 280, height: 170)

    /// Speech bubble with a tail pointing down-left, anchored at the tail tip.
    static func speechBubble(_ text: String) -> SKTexture {
        texture("bubble-\(text)", bubbleSize) { c in
            let p = CGMutablePath()
            p.addEllipse(in: CGRect(x: 30, y: 50, width: 240, height: 112))
            inked(c, p, .white)
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 80, y: 66)); tail.addLine(to: CGPoint(x: 8, y: 6)); tail.addLine(to: CGPoint(x: 120, y: 58))
            c.addPath(tail); c.setFillColor(NSColor.white.cgColor); c.fillPath()
            c.addPath(tail); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            c.setFillColor(NSColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: 70, y: 58, width: 56, height: 20))
            drawText(c, text, in: CGRect(x: 30, y: 50, width: 240, height: 112),
                     size: fittingSize(text, width: 200, size: 58), color: Palette.red, stroke: 3)
        }
    }
}
