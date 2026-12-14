import AppKit
import DJAnimatorCore
import SpriteKit

/// Props the crew carries and uses, more animals and monsters, and extra scenery.
extension ComicArt {
    // MARK: - Hand props

    static let shieldSize = CGSize(width: 60, height: 60)

    static func shield(_ kind: Int) -> SKTexture {
        let colors: [NSColor] = [Palette.red, .systemBlue, Palette.wood]
        return texture("shield-\(kind % 3)", shieldSize) { c in
            inked(c, ellipse(30, 30, 26, 26), colors[kind % 3])
            c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(4)
            c.strokeEllipse(in: CGRect(x: 12, y: 12, width: 36, height: 36))
            inked(c, ellipse(30, 30, 8, 8), Palette.gold, line: 3)
        }
    }

    static let bottleSize = CGSize(width: 26, height: 60)

    /// Bottle standing upright, anchored at its middle.
    static func bottle() -> SKTexture {
        texture("bottle", bottleSize) { c in
            let green = NSColor(srgbRed: 0.15, green: 0.55, blue: 0.25, alpha: 1)
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 4, y: 4)); p.addLine(to: CGPoint(x: 22, y: 4)); p.addLine(to: CGPoint(x: 22, y: 34))
            p.addQuadCurve(to: CGPoint(x: 16, y: 44), control: CGPoint(x: 22, y: 40)); p.addLine(to: CGPoint(x: 16, y: 52))
            p.addLine(to: CGPoint(x: 10, y: 52)); p.addLine(to: CGPoint(x: 10, y: 44))
            p.addQuadCurve(to: CGPoint(x: 4, y: 34), control: CGPoint(x: 4, y: 40)); p.closeSubpath()
            inked(c, p, green, line: 3)
            inked(c, rounded(CGRect(x: 9, y: 50, width: 8, height: 8), 2), Palette.wood, line: 2)
            inked(c, rounded(CGRect(x: 6, y: 12, width: 14, height: 14), 2), Palette.sail, line: 2)
            c.setFillColor(NSColor(white: 1, alpha: 0.5).cgColor)
            c.fill(CGRect(x: 7, y: 28, width: 3, height: 10))
        }
    }

    static let shovelSize = CGSize(width: 40, height: 150)

    /// Shovel anchored at the grip (top), blade at the bottom.
    static func shovel() -> SKTexture {
        texture("shovel", shovelSize) { c in
            inked(c, rounded(CGRect(x: 16, y: 40, width: 8, height: 104), 3), Palette.wood, line: 3)
            inked(c, rounded(CGRect(x: 8, y: 136, width: 24, height: 8), 3), Palette.woodDark, line: 3)
            let b = CGMutablePath()
            b.move(to: CGPoint(x: 6, y: 46)); b.addLine(to: CGPoint(x: 34, y: 46)); b.addLine(to: CGPoint(x: 32, y: 16))
            b.addQuadCurve(to: CGPoint(x: 8, y: 16), control: CGPoint(x: 20, y: -2)); b.closeSubpath()
            inked(c, b, NSColor(white: 0.7, alpha: 1), line: 3)
        }
    }

    static let rodSize = CGSize(width: 220, height: 30)

    /// Fishing rod, grip on the left (anchor there), tip at the right.
    static func fishingRod() -> SKTexture {
        texture("rod", rodSize) { c in
            c.setStrokeColor(ink.cgColor); c.setLineWidth(7)
            c.move(to: CGPoint(x: 6, y: 8)); c.addLine(to: CGPoint(x: 214, y: 22)); c.strokePath()
            c.setStrokeColor(Palette.wood.cgColor); c.setLineWidth(3.5)
            c.move(to: CGPoint(x: 6, y: 8)); c.addLine(to: CGPoint(x: 214, y: 22)); c.strokePath()
            inked(c, ellipse(30, 10, 8, 8), NSColor(white: 0.3, alpha: 1), line: 2)
        }
    }

    static let smallChestSize = CGSize(width: 90, height: 72)

    /// A small chest with a modest bit of gold peeking out.
    static func smallChest() -> SKTexture {
        texture("small-chest", smallChestSize) { c in
            blob(c, [ellipse(36, 44, 14, 8), ellipse(54, 46, 12, 7)], Palette.gold, line: 3)
            inked(c, rounded(CGRect(x: 8, y: 6, width: 74, height: 40), 6), Palette.wood, line: 4)
            inked(c, rounded(CGRect(x: 6, y: 38, width: 78, height: 18), 8), Palette.woodDark, line: 4)
            c.setFillColor(Palette.gold.cgColor)
            c.fill(CGRect(x: 8, y: 22, width: 74, height: 5))
            inked(c, rounded(CGRect(x: 38, y: 16, width: 14, height: 16), 3), Palette.gold, line: 2)
            c.setFillColor(NSColor(srgbRed: 1, green: 0.95, blue: 0.6, alpha: 1).cgColor)
            c.fillEllipse(in: CGRect(x: 32, y: 48, width: 6, height: 4))
        }
    }

    static let holeSize = CGSize(width: 150, height: 44)

    static func hole() -> SKTexture {
        texture("hole", holeSize) { c in
            blob(c, [ellipse(28, 18, 26, 14), ellipse(122, 18, 26, 14)], Palette.wetSand, line: 3)
            inked(c, ellipse(75, 16, 46, 12), NSColor(srgbRed: 0.25, green: 0.15, blue: 0.08, alpha: 1), line: 3)
        }
    }

    // MARK: - Campfire

    static let logsSize = CGSize(width: 150, height: 56)

    static func logs() -> SKTexture {
        texture("logs", logsSize) { c in
            for (x, y) in [(36.0, 30.0), (114.0, 30.0)] {
                inked(c, ellipse(x, y, 10, 10), Palette.woodDark, line: 3)
            }
            for (a, dx) in [(0.35, 0.0), (-0.35, 0.0)] {
                c.saveGState()
                c.translateBy(x: 75 + dx, y: 22)
                c.rotate(by: a)
                inked(c, rounded(CGRect(x: -62, y: -9, width: 124, height: 18), 9), Palette.wood, line: 4)
                inked(c, ellipse(a > 0 ? 58 : -58, 0, 7, 8), Palette.sand, line: 2)
                c.restoreGState()
            }
            for x in stride(from: 20.0, through: 130, by: 22) {
                inked(c, ellipse(x, 6, 10, 6), NSColor(white: 0.55, alpha: 1), line: 2)
            }
        }
    }

    // MARK: - Castle

    static let ladderSize = CGSize(width: 70, height: 420)

    /// Wooden ladder anchored at its feet.
    static func ladder() -> SKTexture {
        texture("ladder", ladderSize) { c in
            for y in stride(from: 26.0, through: 400, by: 34) {
                inked(c, rounded(CGRect(x: 10, y: y, width: 50, height: 9), 3), Palette.wood, line: 3)
            }
            for x in [6.0, 52.0] {
                inked(c, rounded(CGRect(x: x, y: 2, width: 12, height: 416), 5), Palette.woodDark, line: 3)
            }
        }
    }

    /// Gate opening in the castle texture.
    static let castleGate = CGRect(x: 470, y: 10, width: 160, height: 220)

    static let doorSize = CGSize(width: 82, height: 222)

    /// One wing of the castle gate, hinge on the left. Mirror for the right wing.
    static func door() -> SKTexture {
        texture("door", doorSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 3, y: 3)); p.addLine(to: CGPoint(x: 80, y: 3)); p.addLine(to: CGPoint(x: 80, y: 218))
            p.addQuadCurve(to: CGPoint(x: 3, y: 140), control: CGPoint(x: 6, y: 214)); p.closeSubpath()
            c.addPath(p); c.setFillColor(Palette.woodDark.cgColor); c.fillPath()
            c.saveGState(); c.addPath(p); c.clip()
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            for x in stride(from: 22.0, through: 70, by: 20) { c.move(to: CGPoint(x: x, y: 0)); c.addLine(to: CGPoint(x: x, y: 222)); c.strokePath() }
            c.setFillColor(NSColor(white: 0.25, alpha: 1).cgColor)
            c.fill(CGRect(x: 0, y: 40, width: 82, height: 12)); c.fill(CGRect(x: 0, y: 150, width: 82, height: 12))
            c.restoreGState()
            c.addPath(p); c.setStrokeColor(ink.cgColor); c.setLineWidth(5); c.strokePath()
            inked(c, ellipse(66, 100, 8, 8), Palette.gold, line: 2)
        }
    }

    /// What's behind the gate: a dark hall with a heap of gold.
    static func gateHoard() -> SKTexture {
        texture("gate-hoard", castleGate.size) { c in
            let r = CGRect(origin: .zero, size: castleGate.size)
            let arch = CGPath(roundedRect: r, cornerWidth: 80, cornerHeight: 80, transform: nil)
            c.addPath(arch); c.setFillColor(NSColor(srgbRed: 0.18, green: 0.1, blue: 0.08, alpha: 1).cgColor); c.fillPath()
            c.saveGState(); c.addPath(arch); c.clip()
            let glow = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
                NSColor(srgbRed: 1, green: 0.85, blue: 0.3, alpha: 0.75).cgColor, NSColor(srgbRed: 1, green: 0.7, blue: 0.1, alpha: 0).cgColor,
            ] as CFArray, locations: [0, 1])!
            c.drawRadialGradient(glow, startCenter: CGPoint(x: 80, y: 40), startRadius: 0, endCenter: CGPoint(x: 80, y: 40), endRadius: 150, options: [])
            blob(c, [ellipse(40, 20, 50, 34), ellipse(110, 22, 52, 38), ellipse(76, 52, 48, 36)], Palette.gold, line: 4)
            c.setFillColor(NSColor(srgbRed: 1, green: 0.96, blue: 0.65, alpha: 1).cgColor)
            for (x, y) in [(40.0, 34.0), (70.0, 70.0), (108.0, 40.0), (90.0, 20.0), (56.0, 50.0)] {
                c.fillEllipse(in: CGRect(x: x, y: y, width: 12, height: 7))
            }
            inked(c, ellipse(78, 86, 10, 10), .systemPink, line: 3)
            inked(c, ellipse(120, 58, 8, 8), .systemTeal, line: 3)
            // A crown on top of the heap.
            let cr = CGMutablePath()
            cr.move(to: CGPoint(x: 56, y: 92)); cr.addLine(to: CGPoint(x: 56, y: 112)); cr.addLine(to: CGPoint(x: 64, y: 102))
            cr.addLine(to: CGPoint(x: 72, y: 116)); cr.addLine(to: CGPoint(x: 80, y: 102)); cr.addLine(to: CGPoint(x: 88, y: 112)); cr.addLine(to: CGPoint(x: 88, y: 92)); cr.closeSubpath()
            inked(c, cr, Palette.gold, line: 3)
            c.restoreGState()
        }
    }

    /// Castle folk without a head (shoulders only), so a crew face can sit on top.
    static func villagerBody(_ kind: Int) -> SKTexture {
        texture("villager-body-\(kind % 4)", villagerSize) { c in
            let clothes: [NSColor] = [.systemPink, Palette.red, NSColor(white: 0.7, alpha: 1), .systemPurple]
            inked(c, ellipse(50, 8, 44, 30), clothes[kind % 4])
        }
    }

    static let villagerHatSize = CGSize(width: 100, height: 60)

    /// The hat a villager keeps when wearing a crew face: crowns, the guard's helmet, the old lady's bonnet.
    static func villagerHat(_ kind: Int) -> SKTexture {
        texture("villager-hat-\(kind % 4)", villagerHatSize) { c in
            switch kind % 4 {
            case 0, 1:
                let cr = CGMutablePath()
                cr.move(to: CGPoint(x: 24, y: 6)); cr.addLine(to: CGPoint(x: 22, y: 40)); cr.addLine(to: CGPoint(x: 37, y: 24))
                cr.addLine(to: CGPoint(x: 50, y: 50)); cr.addLine(to: CGPoint(x: 63, y: 24)); cr.addLine(to: CGPoint(x: 78, y: 40)); cr.addLine(to: CGPoint(x: 76, y: 6)); cr.closeSubpath()
                inked(c, cr, Palette.gold, line: 4)
                inked(c, ellipse(50, 16, 6, 6), kind % 4 == 0 ? .systemPink : Palette.red, line: 2)
            case 2:
                inked(c, rounded(CGRect(x: 8, y: 6, width: 84, height: 46), 22), NSColor(white: 0.75, alpha: 1), line: 4)
                inked(c, rounded(CGRect(x: 44, y: 44, width: 12, height: 14), 4), Palette.red, line: 3)
            default:
                inked(c, ellipse(50, 22, 44, 18), .systemPurple, line: 4)
                inked(c, ellipse(50, 34, 18, 16), NSColor(white: 0.9, alpha: 1), line: 3)
            }
        }
    }

    // MARK: - Animals

    static let horseSize = CGSize(width: 280, height: 200)

    /// Horse body with neck, head, mane and tail, facing right; legs are separate. Origin of the legs ≈ y 70.
    static func horse(_ kind: Int) -> SKTexture {
        let coats: [NSColor] = [NSColor(srgbRed: 0.55, green: 0.33, blue: 0.18, alpha: 1), NSColor(white: 0.95, alpha: 1), NSColor(white: 0.18, alpha: 1)]
        let manes: [NSColor] = [NSColor(white: 0.12, alpha: 1), NSColor(srgbRed: 0.95, green: 0.8, blue: 0.45, alpha: 1), NSColor(white: 0.5, alpha: 1)]
        let coat = coats[kind % 3], mane = manes[kind % 3]
        return texture("horse-\(kind % 3)", horseSize) { c in
            // Tail
            let t = CGMutablePath()
            t.move(to: CGPoint(x: 52, y: 120)); t.addQuadCurve(to: CGPoint(x: 16, y: 40), control: CGPoint(x: 10, y: 110))
            t.addQuadCurve(to: CGPoint(x: 50, y: 98), control: CGPoint(x: 40, y: 80)); t.closeSubpath()
            inked(c, t, mane)
            inked(c, ellipse(120, 100, 76, 40), coat)
            // Neck + head
            let n = CGMutablePath()
            n.move(to: CGPoint(x: 160, y: 120)); n.addLine(to: CGPoint(x: 210, y: 176)); n.addLine(to: CGPoint(x: 236, y: 160)); n.addLine(to: CGPoint(x: 190, y: 92)); n.closeSubpath()
            inked(c, n, coat)
            let h = CGMutablePath()
            h.move(to: CGPoint(x: 206, y: 184)); h.addQuadCurve(to: CGPoint(x: 272, y: 140), control: CGPoint(x: 262, y: 186))
            h.addQuadCurve(to: CGPoint(x: 220, y: 146), control: CGPoint(x: 262, y: 120)); h.closeSubpath()
            inked(c, h, coat)
            inked(c, ellipse(262, 146, 6, 5), NSColor(white: 0.1, alpha: 1), line: 2)
            let ear = CGMutablePath()
            ear.move(to: CGPoint(x: 212, y: 180)); ear.addLine(to: CGPoint(x: 214, y: 198)); ear.addLine(to: CGPoint(x: 224, y: 182)); ear.closeSubpath()
            inked(c, ear, coat, line: 3)
            inked(c, ellipse(232, 168, 6, 7), .white, line: 2)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 232, y: 165, width: 5, height: 6))
            // Mane
            c.setStrokeColor(ink.cgColor); c.setLineWidth(12)
            c.move(to: CGPoint(x: 166, y: 130)); c.addLine(to: CGPoint(x: 210, y: 184)); c.strokePath()
            c.setStrokeColor(mane.cgColor); c.setLineWidth(7)
            c.move(to: CGPoint(x: 166, y: 130)); c.addLine(to: CGPoint(x: 210, y: 184)); c.strokePath()
        }
    }

    static let horseLegSize = CGSize(width: 26, height: 80)

    static func horseLeg(_ kind: Int) -> SKTexture {
        let coats: [NSColor] = [NSColor(srgbRed: 0.55, green: 0.33, blue: 0.18, alpha: 1), NSColor(white: 0.95, alpha: 1), NSColor(white: 0.18, alpha: 1)]
        return texture("horse-leg-\(kind % 3)", horseLegSize) { c in
            inked(c, rounded(CGRect(x: 6, y: 12, width: 14, height: 64), 6), coats[kind % 3], line: 3)
            inked(c, rounded(CGRect(x: 3, y: 2, width: 20, height: 14), 4), NSColor(white: 0.15, alpha: 1), line: 3)
        }
    }

    static let seaLionSize = CGSize(width: 180, height: 200)

    /// Sea lion sitting up, nose in the air (top right), anchored at the bottom center.
    static func seaLion() -> SKTexture {
        texture("sea-lion", seaLionSize) { c in
            let brown = NSColor(srgbRed: 0.45, green: 0.32, blue: 0.24, alpha: 1)
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 20, y: 10)); body.addQuadCurve(to: CGPoint(x: 120, y: 140), control: CGPoint(x: 40, y: 120))
            body.addLine(to: CGPoint(x: 150, y: 120)); body.addQuadCurve(to: CGPoint(x: 140, y: 10), control: CGPoint(x: 170, y: 50)); body.closeSubpath()
            inked(c, body, brown)
            c.saveGState(); c.addPath(body); c.clip()
            c.setFillColor(brown.blended(withFraction: 0.35, of: .white)!.cgColor)
            c.fillEllipse(in: CGRect(x: 90, y: 0, width: 70, height: 110))
            c.restoreGState()
            c.addPath(body); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            // Head
            inked(c, ellipse(130, 150, 34, 28), brown)
            inked(c, ellipse(162, 162, 16, 12), brown.blended(withFraction: 0.25, of: .white)!, line: 4)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 168, y: 166, width: 9, height: 7))
            inked(c, ellipse(132, 162, 7, 8), .white, line: 2)
            c.setFillColor(ink.cgColor) // `inked` left the fill white
            c.fillEllipse(in: CGRect(x: 132, y: 158, width: 6, height: 8))
            c.setFillColor(NSColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: 135, y: 163, width: 2.2, height: 2.2))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(2)
            for dy in [-4.0, 0, 4] { c.move(to: CGPoint(x: 160, y: 158 + dy)); c.addLine(to: CGPoint(x: 140, y: 154 + dy * 2)); c.strokePath() }
            // Tail flippers
            let f = CGMutablePath()
            f.move(to: CGPoint(x: 26, y: 14)); f.addLine(to: CGPoint(x: 2, y: 4)); f.addLine(to: CGPoint(x: 8, y: 26)); f.closeSubpath()
            inked(c, f, brown, line: 4)
        }
    }

    static let flipperSize = CGSize(width: 70, height: 30)

    /// Front flipper, anchored at the shoulder (left).
    static func flipper() -> SKTexture {
        texture("flipper", flipperSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 4, y: 18)); p.addQuadCurve(to: CGPoint(x: 66, y: 10), control: CGPoint(x: 40, y: 30))
            p.addQuadCurve(to: CGPoint(x: 4, y: 8), control: CGPoint(x: 36, y: 0)); p.closeSubpath()
            inked(c, p, NSColor(srgbRed: 0.4, green: 0.28, blue: 0.2, alpha: 1), line: 4)
        }
    }

    static let ballSize = CGSize(width: 56, height: 56)

    static func beachBall() -> SKTexture {
        texture("ball", ballSize) { c in
            let colors: [NSColor] = [Palette.red, .white, .systemBlue, .white, .systemYellow, .white]
            for (i, col) in colors.enumerated() {
                let a0 = CGFloat(i) / 6 * 2 * .pi, a1 = CGFloat(i + 1) / 6 * 2 * .pi
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 28, y: 28)); p.addArc(center: CGPoint(x: 28, y: 28), radius: 24, startAngle: a0, endAngle: a1, clockwise: false); p.closeSubpath()
                c.addPath(p); c.setFillColor(col.cgColor); c.fillPath()
            }
            c.setStrokeColor(ink.cgColor); c.setLineWidth(4)
            c.strokeEllipse(in: CGRect(x: 4, y: 4, width: 48, height: 48))
        }
    }

    static let serpentHeadSize = CGSize(width: 200, height: 190)

    /// Sea serpent neck and head rising from the water (bottom), facing right.
    static func serpentHead() -> SKTexture {
        texture("serpent-head", serpentHeadSize) { c in
            let teal = NSColor(srgbRed: 0.15, green: 0.6, blue: 0.55, alpha: 1)
            let neck = CGMutablePath()
            neck.move(to: CGPoint(x: 30, y: 0)); neck.addCurve(to: CGPoint(x: 110, y: 150), control1: CGPoint(x: 10, y: 80), control2: CGPoint(x: 60, y: 150))
            neck.addLine(to: CGPoint(x: 120, y: 110)); neck.addCurve(to: CGPoint(x: 80, y: 0), control1: CGPoint(x: 80, y: 110), control2: CGPoint(x: 60, y: 60)); neck.closeSubpath()
            inked(c, neck, teal)
            for (x, y) in [(40.0, 60.0), (54.0, 100.0), (80.0, 134.0)] {
                let s = CGMutablePath(); s.move(to: CGPoint(x: x - 10, y: y)); s.addLine(to: CGPoint(x: x - 26, y: y + 14)); s.addLine(to: CGPoint(x: x - 6, y: y + 14)); s.closeSubpath()
                inked(c, s, .systemOrange, line: 3)
            }
            inked(c, rounded(CGRect(x: 90, y: 112, width: 104, height: 56), 26), teal)
            inked(c, ellipse(130, 158, 12, 13), .systemYellow, line: 3)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 131, y: 152, width: 5, height: 12))
            c.fillEllipse(in: CGRect(x: 180, y: 150, width: 6, height: 5))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 140, y: 128)); c.addQuadCurve(to: CGPoint(x: 190, y: 132), control: CGPoint(x: 170, y: 120)); c.strokePath()
            let tongue = CGMutablePath()
            tongue.move(to: CGPoint(x: 190, y: 130)); tongue.addLine(to: CGPoint(x: 198, y: 136)); tongue.addLine(to: CGPoint(x: 194, y: 128)); tongue.addLine(to: CGPoint(x: 199, y: 122)); tongue.closeSubpath()
            inked(c, tongue, Palette.red, line: 2)
        }
    }

    static let humpSize = CGSize(width: 150, height: 80)

    static func serpentHump() -> SKTexture {
        texture("serpent-hump", humpSize) { c in
            let teal = NSColor(srgbRed: 0.15, green: 0.6, blue: 0.55, alpha: 1)
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 6, y: 0)); p.addQuadCurve(to: CGPoint(x: 144, y: 0), control: CGPoint(x: 75, y: 130)); p.closeSubpath()
            inked(c, p, teal)
            for x in [50.0, 75.0, 100.0] {
                let y = 4 + 61 * (1 - pow((x - 75) / 69, 2)) * 0.98
                let s = CGMutablePath(); s.move(to: CGPoint(x: x - 9, y: y - 6)); s.addLine(to: CGPoint(x: x, y: y + 12)); s.addLine(to: CGPoint(x: x + 9, y: y - 6)); s.closeSubpath()
                inked(c, s, .systemOrange, line: 3)
            }
        }
    }

    static let phoenixSize = CGSize(width: 220, height: 160)

    /// Fire bird facing right, `frame` 0 wings up, 1 down.
    static func phoenix(frame: Int) -> SKTexture {
        texture("phoenix-\(frame)", phoenixSize) { c in
            let up = frame == 0
            // Tail plumes
            for (dy, col) in [(-14.0, NSColor.systemRed), (0.0, NSColor.systemOrange), (14.0, NSColor.systemYellow)] {
                let t = CGMutablePath()
                t.move(to: CGPoint(x: 80, y: 74)); t.addQuadCurve(to: CGPoint(x: 6, y: 60 + dy * 2), control: CGPoint(x: 40, y: 90 + dy))
                t.addQuadCurve(to: CGPoint(x: 80, y: 66), control: CGPoint(x: 40, y: 60 + dy)); t.closeSubpath()
                inked(c, t, col, line: 3)
            }
            // Wing
            let w = CGMutablePath()
            w.move(to: CGPoint(x: 110, y: 82))
            w.addQuadCurve(to: CGPoint(x: 70, y: up ? 156 : 8), control: CGPoint(x: 70, y: up ? 120 : 40))
            w.addQuadCurve(to: CGPoint(x: 100, y: up ? 130 : 30), control: CGPoint(x: 90, y: up ? 130 : 30))
            w.addQuadCurve(to: CGPoint(x: 130, y: up ? 140 : 24), control: CGPoint(x: 116, y: up ? 120 : 44))
            w.addQuadCurve(to: CGPoint(x: 128, y: 80), control: CGPoint(x: 140, y: up ? 110 : 54))
            w.closeSubpath()
            inked(c, w, .systemOrange, line: 4)
            inked(c, ellipse(114, 74, 38, 20), Palette.red)
            inked(c, ellipse(156, 88, 18, 16), Palette.red)
            let crest = CGMutablePath()
            crest.move(to: CGPoint(x: 150, y: 100)); crest.addLine(to: CGPoint(x: 140, y: 126)); crest.addLine(to: CGPoint(x: 156, y: 106)); crest.addLine(to: CGPoint(x: 160, y: 130)); crest.addLine(to: CGPoint(x: 164, y: 102)); crest.closeSubpath()
            inked(c, crest, .systemYellow, line: 3)
            let beak = CGMutablePath()
            beak.move(to: CGPoint(x: 170, y: 94)); beak.addLine(to: CGPoint(x: 194, y: 86)); beak.addLine(to: CGPoint(x: 170, y: 82)); beak.closeSubpath()
            inked(c, beak, Palette.gold, line: 3)
            inked(c, ellipse(160, 92, 5, 5), .white, line: 2)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 160, y: 90, width: 4, height: 4))
        }
    }

    static let monkeySize = CGSize(width: 110, height: 130)

    /// Pirate monkey with a tiny bandana, `frame` 0 arms down, 1 arms up.
    static func monkey(frame: Int) -> SKTexture {
        texture("monkey-\(frame)", monkeySize) { c in
            let fur = NSColor(srgbRed: 0.5, green: 0.3, blue: 0.15, alpha: 1)
            let face = NSColor(srgbRed: 0.95, green: 0.8, blue: 0.6, alpha: 1)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(9)
            c.move(to: CGPoint(x: 40, y: 20)); c.addCurve(to: CGPoint(x: 8, y: 70), control1: CGPoint(x: 10, y: 10), control2: CGPoint(x: 30, y: 60)); c.strokePath()
            c.setStrokeColor(fur.cgColor); c.setLineWidth(4)
            c.move(to: CGPoint(x: 40, y: 20)); c.addCurve(to: CGPoint(x: 8, y: 70), control1: CGPoint(x: 10, y: 10), control2: CGPoint(x: 30, y: 60)); c.strokePath()
            let up = frame == 1
            for side: CGFloat in [-1, 1] {
                inked(c, rounded(CGRect(x: 55 + side * 26 - 7, y: up ? 60 : 16, width: 14, height: 40), 7), fur, line: 3)
            }
            inked(c, ellipse(55, 40, 24, 28), fur)
            inked(c, ellipse(55, 34, 14, 16), face, line: 3)
            for side: CGFloat in [-1, 1] { inked(c, ellipse(55 + side * 26, 88, 10, 10), face, line: 3) }
            inked(c, ellipse(55, 88, 26, 24), fur)
            inked(c, ellipse(55, 82, 18, 14), face, line: 3)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 46, y: 88, width: 6, height: 7)); c.fillEllipse(in: CGRect(x: 58, y: 88, width: 6, height: 7))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(2.5)
            c.move(to: CGPoint(x: 48, y: 76)); c.addQuadCurve(to: CGPoint(x: 62, y: 76), control: CGPoint(x: 55, y: 70)); c.strokePath()
            let band = CGMutablePath()
            band.move(to: CGPoint(x: 32, y: 100)); band.addQuadCurve(to: CGPoint(x: 78, y: 100), control: CGPoint(x: 55, y: 128)); band.closeSubpath()
            inked(c, band, Palette.red, line: 3)
        }
    }

    static let coconutSize = CGSize(width: 34, height: 34)

    static func coconut() -> SKTexture {
        texture("coconut", coconutSize) { c in
            inked(c, ellipse(17, 17, 13, 13), Palette.woodDark, line: 3)
            c.setFillColor(ink.cgColor)
            for (x, y) in [(12.0, 18.0), (20.0, 18.0), (16.0, 12.0)] { c.fillEllipse(in: CGRect(x: x - 2, y: y - 2, width: 4, height: 4)) }
        }
    }

    static let trollSize = CGSize(width: 340, height: 350)
    static let trollFur = NSColor(srgbRed: 0.47, green: 0.31, blue: 0.17, alpha: 1)
    static let trollTan = NSColor(srgbRed: 0.8, green: 0.62, blue: 0.4, alpha: 1)

    /// Short dark fur strokes, so the coat looks shaggy.
    private static func furStrokes(_ c: CGContext, _ points: [(CGFloat, CGFloat)], color: NSColor) {
        c.setStrokeColor(color.cgColor)
        c.setLineWidth(3)
        c.setLineCap(.round)
        for (x, y) in points {
            c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x + 5, y: y - 11)); c.strokePath()
            c.move(to: CGPoint(x: x + 8, y: y + 2)); c.addLine(to: CGPoint(x: x + 12, y: y - 8)); c.strokePath()
        }
    }

    /// The forest troll (facing right): a big hunched brown body with a tan belly, purple prickles all down his
    /// back, a big head sitting low and forward on the shoulders, two curved horns, orange eyes, a wide mouth
    /// with terrible tusks and a black tongue, and the poisonous wart on the end of his nose.
    /// Body and head only, anchored at the hips (bottom center); arms and legs are separate sprites.
    static func troll() -> SKTexture {
        texture("troll-2", trollSize) { c in
            let fur = trollFur, dark = fur.blended(withFraction: 0.45, of: .black)!
            // Purple prickles from the top of the head down the back (he faces right, so the back is on the left).
            let spine: [(CGFloat, CGFloat, CGFloat)] = [
                (196, 330, 1.75), (162, 318, 2.05), (128, 298, 2.3), (98, 270, 2.55), (74, 236, 2.8),
                (58, 198, 3.0), (50, 160, 3.15), (52, 122, 3.3), (60, 86, 3.45),
            ]
            for (x, y, a) in spine {
                let len: CGFloat = 34, half: CGFloat = 0.32
                let s = CGMutablePath()
                s.move(to: CGPoint(x: x + cos(a + half) * 16, y: y + sin(a + half) * 16 - 12))
                s.addLine(to: CGPoint(x: x + cos(a) * len, y: y + sin(a) * len))
                s.addLine(to: CGPoint(x: x + cos(a - half) * 16 + 4, y: y + sin(a - half) * 16 + 8))
                s.closeSubpath()
                inked(c, s, NSColor(srgbRed: 0.55, green: 0.25, blue: 0.75, alpha: 1), line: 4)
            }
            // Body: wide, hunched shoulders over a round belly.
            blob(c, [ellipse(160, 100, 105, 100), ellipse(160, 190, 112, 90), ellipse(120, 240, 70, 60)], fur)
            c.setFillColor(trollTan.cgColor)
            c.addPath(ellipse(190, 105, 64, 88)); c.fillPath()
            furStrokes(c, [(90, 210), (120, 250), (70, 150), (110, 120), (150, 230), (80, 90), (130, 60)], color: dark)
            c.setStrokeColor(trollTan.blended(withFraction: 0.3, of: .black)!.cgColor); c.setLineWidth(2.5)
            for y in stride(from: 50.0, through: 170, by: 30) {
                c.move(to: CGPoint(x: 168, y: y)); c.addQuadCurve(to: CGPoint(x: 212, y: y), control: CGPoint(x: 190, y: y - 8)); c.strokePath()
            }
            // Horns, curving out and up.
            for (x, d) in [(206.0, -1.0), (262.0, 1.0)] {
                let h = CGMutablePath()
                h.move(to: CGPoint(x: x - 12, y: 300))
                h.addQuadCurve(to: CGPoint(x: x + d * 30, y: 346), control: CGPoint(x: x + d * 22, y: 312))
                h.addQuadCurve(to: CGPoint(x: x + 12, y: 298), control: CGPoint(x: x + d * 6, y: 326))
                h.closeSubpath()
                inked(c, h, NSColor(srgbRed: 0.95, green: 0.9, blue: 0.75, alpha: 1), line: 4)
            }
            // Head: big and low, with a long tan muzzle.
            blob(c, [ellipse(232, 262, 72, 56), ellipse(286, 236, 50, 40)], fur)
            c.setFillColor(trollTan.cgColor)
            c.addPath(ellipse(290, 230, 42, 30)); c.fillPath()
            furStrokes(c, [(190, 298), (172, 262), (214, 312)], color: dark)
            inked(c, ellipse(180, 290, 13, 17), dark, line: 4) // ear
            // Orange eyes under heavy brows.
            for (x, y) in [(238.0, 276.0), (270.0, 272.0)] {
                inked(c, ellipse(x, y, 14, 13), NSColor(srgbRed: 1, green: 0.55, blue: 0.05, alpha: 1), line: 4)
                c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: x - 1, y: y - 7, width: 8, height: 12))
                c.setStrokeColor(ink.cgColor); c.setLineWidth(7); c.setLineCap(.round)
                c.move(to: CGPoint(x: x - 15, y: y + 20)); c.addLine(to: CGPoint(x: x + 14, y: y + 13)); c.strokePath()
            }
            // Nose with the poisonous wart on the end.
            inked(c, ellipse(326, 246, 13, 11), dark, line: 4)
            inked(c, ellipse(322, 262, 8, 7), NSColor(srgbRed: 0.6, green: 0.3, blue: 0.75, alpha: 1), line: 3)
            // Wide mouth with a black tongue, a row of teeth and terrible tusks out of the lower jaw.
            let m = CGMutablePath()
            m.move(to: CGPoint(x: 240, y: 226))
            m.addQuadCurve(to: CGPoint(x: 318, y: 222), control: CGPoint(x: 282, y: 236))
            m.addQuadCurve(to: CGPoint(x: 240, y: 226), control: CGPoint(x: 284, y: 176))
            inked(c, m, NSColor(srgbRed: 0.45, green: 0.06, blue: 0.08, alpha: 1), line: 4)
            inked(c, ellipse(282, 206, 18, 8), NSColor(white: 0.06, alpha: 1), line: 2)
            c.setFillColor(NSColor.white.cgColor)
            for x in stride(from: 254.0, through: 304, by: 12) {
                let t = CGMutablePath(); t.move(to: CGPoint(x: x - 5, y: 230)); t.addLine(to: CGPoint(x: x, y: 220)); t.addLine(to: CGPoint(x: x + 5, y: 230)); t.closeSubpath()
                c.addPath(t); c.fillPath()
            }
            for (x, d) in [(248.0, -1.0), (312.0, 1.0)] {
                let t = CGMutablePath()
                t.move(to: CGPoint(x: x - 9, y: 210))
                t.addQuadCurve(to: CGPoint(x: x + d * 8, y: 250), control: CGPoint(x: x + d * 14, y: 224))
                t.addLine(to: CGPoint(x: x + 9, y: 210))
                t.closeSubpath()
                inked(c, t, NSColor(white: 0.97, alpha: 1), line: 3)
            }
        }
    }

    static let trollArmSize = CGSize(width: 100, height: 230)
    /// Where the arm texture hangs from (the shoulder).
    static let trollArmRoot = CGPoint(x: 0.5, y: 0.9)

    /// A long, thick, furry arm hanging from the shoulder to below the hips, with a big hand and
    /// four white claws. `back` is the darker arm on the far side.
    static func trollArm(back: Bool) -> SKTexture {
        texture("troll-arm-\(back)", trollArmSize) { c in
            let fur = back ? trollFur.blended(withFraction: 0.25, of: .black)! : trollFur
            let a = CGMutablePath()
            a.move(to: CGPoint(x: 22, y: 214))
            a.addQuadCurve(to: CGPoint(x: 24, y: 60), control: CGPoint(x: 10, y: 140))
            a.addLine(to: CGPoint(x: 78, y: 60))
            a.addQuadCurve(to: CGPoint(x: 80, y: 214), control: CGPoint(x: 92, y: 140))
            a.addQuadCurve(to: CGPoint(x: 22, y: 214), control: CGPoint(x: 51, y: 230))
            inked(c, a, fur)
            furStrokes(c, [(36, 190), (56, 150), (34, 110), (58, 84)], color: fur.blended(withFraction: 0.45, of: .black)!)
            // Claws first, so the hand covers their roots.
            for (x, tilt) in [(26.0, -8.0), (42.0, -3.0), (58.0, 3.0), (74.0, 8.0)] {
                let cl = CGMutablePath()
                cl.move(to: CGPoint(x: x - 6, y: 30)); cl.addLine(to: CGPoint(x: x + tilt, y: 4)); cl.addLine(to: CGPoint(x: x + 6, y: 30)); cl.closeSubpath()
                inked(c, cl, NSColor(white: 0.97, alpha: 1), line: 3)
            }
            inked(c, ellipse(50, 46, 34, 28), fur.blended(withFraction: 0.12, of: trollTan)!)
        }
    }

    static let trollLegSize = CGSize(width: 96, height: 112)

    /// Short, thick leg with a knobbly knee and a big turned-out foot with claws, anchored at the hip (top).
    static func trollLeg() -> SKTexture {
        texture("troll-leg-2", trollLegSize) { c in
            let fur = trollFur.blended(withFraction: 0.1, of: .black)!
            inked(c, rounded(CGRect(x: 20, y: 22, width: 48, height: 86), 22), fur)
            inked(c, ellipse(46, 62, 19, 16), fur.blended(withFraction: 0.25, of: trollTan)!, line: 4) // knobbly knee
            inked(c, ellipse(58, 18, 34, 15), fur.blended(withFraction: 0.35, of: .black)!, line: 4)
            for x in [76.0, 86.0] {
                let cl = CGMutablePath(); cl.move(to: CGPoint(x: x - 4, y: 22)); cl.addLine(to: CGPoint(x: x + 8, y: 14)); cl.addLine(to: CGPoint(x: x - 2, y: 10)); cl.closeSubpath()
                inked(c, cl, .white, line: 2)
            }
        }
    }

    // MARK: - Scenery & sky

    static let shoreSize = CGSize(width: 720, height: 280)

    /// Islands on the horizon for the ship scene: 0 = hilly island with palms and a hut, 1 = rocky islet with a lighthouse.
    static func shore(_ kind: Int) -> SKTexture {
        texture("shore-\(kind % 2)", shoreSize) { c in
            if kind % 2 == 0 {
                blob(c, [ellipse(240, 40, 220, 90), ellipse(420, 30, 260, 70), ellipse(320, 80, 140, 80)], NSColor(srgbRed: 0.3, green: 0.62, blue: 0.3, alpha: 1))
                c.setFillColor(Palette.sand.cgColor)
                c.fill(CGRect(x: 0, y: 0, width: 720, height: 18))
                for (x, h, lean) in [(160.0, 120.0, -14.0), (500.0, 100.0, 12.0), (560.0, 80.0, 18.0)] {
                    c.setStrokeColor(ink.cgColor); c.setLineWidth(12)
                    c.move(to: CGPoint(x: x, y: 60)); c.addQuadCurve(to: CGPoint(x: x + lean, y: 60 + h), control: CGPoint(x: x - lean, y: 60 + h * 0.5)); c.strokePath()
                    c.setStrokeColor(Palette.wood.cgColor); c.setLineWidth(6)
                    c.move(to: CGPoint(x: x, y: 60)); c.addQuadCurve(to: CGPoint(x: x + lean, y: 60 + h), control: CGPoint(x: x - lean, y: 60 + h * 0.5)); c.strokePath()
                    for a in stride(from: 0.0, to: 6.2, by: 1.25) {
                        let tip = CGPoint(x: x + lean + cos(a) * 46, y: 60 + h + sin(a) * 20 - 6)
                        let l = CGMutablePath(); l.move(to: CGPoint(x: x + lean, y: 60 + h)); l.addQuadCurve(to: tip, control: CGPoint(x: x + lean + cos(a) * 24, y: 60 + h + 22)); l.addLine(to: CGPoint(x: x + lean, y: 60 + h - 4)); l.closeSubpath()
                        inked(c, l, Palette.leaf, line: 3)
                    }
                }
                inked(c, CGPath(rect: CGRect(x: 300, y: 120, width: 60, height: 40), transform: nil), Palette.wood, line: 4)
                let roof = CGMutablePath(); roof.move(to: CGPoint(x: 290, y: 158)); roof.addLine(to: CGPoint(x: 330, y: 194)); roof.addLine(to: CGPoint(x: 370, y: 158)); roof.closeSubpath()
                inked(c, roof, Palette.sand.blended(withFraction: 0.3, of: .brown)!, line: 4)
            } else {
                blob(c, [ellipse(360, 30, 200, 60), ellipse(300, 60, 90, 60), ellipse(440, 50, 110, 50)], Palette.stone)
                c.setFillColor(Palette.stoneDark.cgColor)
                c.fillEllipse(in: CGRect(x: 260, y: 20, width: 60, height: 20))
                // Lighthouse
                let t = CGMutablePath(); t.move(to: CGPoint(x: 330, y: 100)); t.addLine(to: CGPoint(x: 342, y: 220)); t.addLine(to: CGPoint(x: 378, y: 220)); t.addLine(to: CGPoint(x: 390, y: 100)); t.closeSubpath()
                c.addPath(t); c.setFillColor(NSColor.white.cgColor); c.fillPath()
                c.saveGState(); c.addPath(t); c.clip()
                c.setFillColor(Palette.red.cgColor)
                for y in stride(from: 120.0, through: 210, by: 36) { c.fill(CGRect(x: 320, y: y, width: 80, height: 16)) }
                c.restoreGState()
                c.addPath(t); c.setStrokeColor(ink.cgColor); c.setLineWidth(5); c.strokePath()
                inked(c, CGPath(rect: CGRect(x: 340, y: 220, width: 40, height: 28), transform: nil), Palette.gold, line: 4)
                let cap = CGMutablePath(); cap.move(to: CGPoint(x: 334, y: 248)); cap.addLine(to: CGPoint(x: 360, y: 272)); cap.addLine(to: CGPoint(x: 386, y: 248)); cap.closeSubpath()
                inked(c, cap, Palette.red, line: 4)
            }
        }
    }

    static let fogSize = CGSize(width: 700, height: 200)

    /// A soft, edge-less fog bank.
    static func fog() -> SKTexture {
        texture("fog", fogSize, scale: 1) { c in
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
                NSColor(white: 1, alpha: 0.9).cgColor, NSColor(white: 1, alpha: 0).cgColor,
            ] as CFArray, locations: [0, 1])!
            for (x, y, r) in [(200.0, 90.0, 140.0), (350.0, 110.0, 170.0), (520.0, 90.0, 140.0), (300.0, 70.0, 120.0), (450.0, 80.0, 130.0)] {
                c.saveGState()
                c.translateBy(x: x, y: y)
                c.scaleBy(x: 1.6, y: 0.55)
                c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: r, options: [])
                c.restoreGState()
            }
        }
    }

    /// Soft round glow that fades to nothing well inside the texture (no visible edge).
    static func glow() -> SKTexture {
        texture("glow", CGSize(width: 256, height: 256), scale: 1) { c in
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
                NSColor(white: 1, alpha: 0.9).cgColor, NSColor(white: 1, alpha: 0.35).cgColor, NSColor(white: 1, alpha: 0).cgColor,
            ] as CFArray, locations: [0, 0.4, 1])!
            c.drawRadialGradient(g, startCenter: CGPoint(x: 128, y: 128), startRadius: 0,
                                 endCenter: CGPoint(x: 128, y: 128), endRadius: 124, options: [])
        }
    }

    static let shootingStarSize = CGSize(width: 260, height: 30)

    /// Shooting star with its tail to the left.
    static func shootingStar() -> SKTexture {
        texture("shooting-star", shootingStarSize) { c in
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
                NSColor(srgbRed: 1, green: 0.95, blue: 0.7, alpha: 0).cgColor, NSColor(srgbRed: 1, green: 0.97, blue: 0.8, alpha: 0.95).cgColor,
            ] as CFArray, locations: [0, 1])!
            c.saveGState()
            let tail = CGMutablePath(); tail.move(to: CGPoint(x: 0, y: 15)); tail.addLine(to: CGPoint(x: 236, y: 22)); tail.addLine(to: CGPoint(x: 236, y: 8)); tail.closeSubpath()
            c.addPath(tail); c.clip()
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: 15), end: CGPoint(x: 236, y: 15), options: [])
            c.restoreGState()
            let p = CGMutablePath()
            for i in 0..<10 {
                let a = CGFloat(i) / 10 * 2 * .pi
                let r: CGFloat = i % 2 == 0 ? 14 : 6
                let pt = CGPoint(x: 240 + cos(a) * r, y: 15 + sin(a) * r)
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            p.closeSubpath()
            inked(c, p, NSColor(srgbRed: 1, green: 0.95, blue: 0.6, alpha: 1), line: 2)
        }
    }

    static let popTextSize = CGSize(width: 220, height: 90)

    /// Small outlined comic word (sound effects like "OINK!").
    static func popText(_ word: String, color: NSColor = .white) -> SKTexture {
        texture("pop-\(word)-\(color.description)", popTextSize) { c in
            drawText(c, word, in: CGRect(origin: .zero, size: popTextSize), size: fittingSize(word, width: 200, size: 60), color: color, stroke: 4)
        }
    }

    /// Dragon wing with its root at a fixed point (left middle, see `dragonWingRoot`) and the tips pointing up.
    /// Flapping is done by scaling it vertically, so the root never moves.
    static func dragonWingSpread(dark: Bool) -> SKTexture {
        texture("dragon-wing-spread-\(dark)", dragonWingSize) { c in
            let root = CGPoint(x: dragonWingSize.width * dragonWingRoot.x, y: dragonWingSize.height * dragonWingRoot.y)
            let tips = [CGPoint(x: 70, y: 214), CGPoint(x: 150, y: 196), CGPoint(x: 232, y: 140)]
            let w = CGMutablePath()
            w.move(to: CGPoint(x: root.x - 6, y: root.y))
            w.addLine(to: tips[0])
            w.addQuadCurve(to: tips[1], control: CGPoint(x: 104, y: 166))
            w.addQuadCurve(to: tips[2], control: CGPoint(x: 176, y: 150))
            w.addQuadCurve(to: CGPoint(x: root.x + 30, y: root.y), control: CGPoint(x: 150, y: 84))
            w.closeSubpath()
            let purple = NSColor(srgbRed: 0.45, green: 0.2, blue: 0.55, alpha: 1)
            inked(c, w, dark ? purple.blended(withFraction: 0.35, of: .black)! : purple)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            for t in tips { c.move(to: root); c.addLine(to: t); c.strokePath() }
        }
    }

    /// Wing root in unit texture coordinates (anchor point for the spread wing).
    static let dragonWingRoot = CGPoint(x: 0.12, y: 0.2)
}
