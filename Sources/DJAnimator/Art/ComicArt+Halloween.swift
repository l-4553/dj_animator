import AppKit
import DJAnimatorCore
import SpriteKit

/// Halloween creatures and props: witches on brooms, dancing skeletons, spiders and cobwebs, ghosts,
/// jack-o'-lanterns, crows, owls, a cauldron, the face-wearing dragon and the gloom overlay.
extension ComicArt {
    enum Spooky {
        static let pumpkin = NSColor(srgbRed: 1, green: 0.55, blue: 0.08, alpha: 1)
        static let pumpkinDark = NSColor(srgbRed: 0.8, green: 0.35, blue: 0.05, alpha: 1)
        static let candle = NSColor(srgbRed: 1, green: 0.85, blue: 0.3, alpha: 1)
        static let witchSkin = NSColor(srgbRed: 0.55, green: 0.8, blue: 0.35, alpha: 1)
        static let ghost = NSColor(srgbRed: 0.95, green: 0.97, blue: 1, alpha: 1)
        static let slime = NSColor(srgbRed: 0.45, green: 1, blue: 0.3, alpha: 1)
        static let night = NSColor(srgbRed: 0.08, green: 0.06, blue: 0.14, alpha: 1)
        static let iron = NSColor(srgbRed: 0.2, green: 0.2, blue: 0.24, alpha: 1)
    }

    // MARK: - Gloom

    /// Dark edges, clear middle: dims the corners of the screen in the scary scenes.
    static func vignette() -> SKTexture {
        texture("vignette", CGSize(width: 960, height: 540), scale: 1) { c in
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [
                NSColor(white: 0, alpha: 0).cgColor, NSColor(white: 0, alpha: 0.15).cgColor, NSColor(white: 0, alpha: 0.85).cgColor,
            ] as CFArray, locations: [0, 0.45, 1])!
            c.saveGState()
            c.translateBy(x: 480, y: 270)
            c.scaleBy(x: 1.78, y: 1)
            c.drawRadialGradient(g, startCenter: .zero, startRadius: 0, endCenter: .zero, endRadius: 310, options: [.drawsAfterEndLocation])
            c.restoreGState()
        }
    }

    // MARK: - Cobwebs and spiders

    static let cobwebSize = CGSize(width: 260, height: 260)

    /// A corner web: anchored at the top-left corner (flip it for the other corners).
    static func cobweb() -> SKTexture {
        texture("cobweb", cobwebSize) { c in
            let corner = CGPoint(x: 2, y: 258)
            c.setStrokeColor(NSColor(white: 0.92, alpha: 0.85).cgColor)
            c.setLineWidth(2.5)
            let spokes: [CGFloat] = [0, 0.2, 0.42, 0.65, 0.85, 1].map { -$0 * .pi / 2 }
            for a in spokes {
                c.move(to: corner); c.addLine(to: CGPoint(x: corner.x + cos(a) * 250, y: corner.y + sin(a) * 250)); c.strokePath()
            }
            c.setLineWidth(2)
            for r in stride(from: 40.0, through: 230, by: 38) {
                for i in 0..<(spokes.count - 1) {
                    let a0 = spokes[i], a1 = spokes[i + 1]
                    let p0 = CGPoint(x: corner.x + cos(a0) * r, y: corner.y + sin(a0) * r)
                    let p1 = CGPoint(x: corner.x + cos(a1) * r, y: corner.y + sin(a1) * r)
                    let mid = (a0 + a1) / 2
                    let sag = CGPoint(x: corner.x + cos(mid) * (r - 14), y: corner.y + sin(mid) * (r - 14))
                    c.move(to: p0); c.addQuadCurve(to: p1, control: sag); c.strokePath()
                }
            }
        }
    }

    static let spiderSize = CGSize(width: 180, height: 130)

    /// A fat comic spider seen from the front, legs in one of two positions (they swap on the beat).
    static func spider(frame: Int) -> SKTexture {
        texture("spider-\(frame)", spiderSize) { c in
            let cx: CGFloat = 90, cy: CGFloat = 62
            c.setStrokeColor(ink.cgColor); c.setLineCap(.round)
            for side in [-1.0, 1.0] {
                for i in 0..<4 {
                    let up = CGFloat(i) - 1.5
                    let lift: CGFloat = (i + frame) % 2 == 0 ? 12 : -8
                    let knee = CGPoint(x: cx + side * (42 + CGFloat(i) * 4), y: cy + 28 - CGFloat(i) * 14 + lift)
                    let foot = CGPoint(x: cx + side * (70 + CGFloat(i) * 6), y: cy - 22 - up * 18 + lift * 0.4)
                    c.setLineWidth(8)
                    c.move(to: CGPoint(x: cx + side * 18, y: cy + 6 - up * 4)); c.addLine(to: knee); c.addLine(to: foot); c.strokePath()
                }
            }
            inked(c, ellipse(cx, cy + 6, 34, 30), NSColor(white: 0.12, alpha: 1))
            inked(c, ellipse(cx, cy - 26, 22, 18), NSColor(white: 0.16, alpha: 1))
            // Red hourglass, big eyes, fangs
            c.setFillColor(Palette.red.cgColor)
            let hg = CGMutablePath()
            hg.move(to: CGPoint(x: cx - 9, y: cy + 22)); hg.addLine(to: CGPoint(x: cx + 9, y: cy + 22)); hg.addLine(to: CGPoint(x: cx - 9, y: cy + 4))
            hg.addLine(to: CGPoint(x: cx + 9, y: cy + 4)); hg.closeSubpath()
            c.addPath(hg); c.fillPath()
            for dx in [-9.0, 9.0] {
                inked(c, ellipse(cx + dx, cy - 22, 8, 9), .white, line: 2.5)
                c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: cx + dx - 3, y: cy - 27, width: 6, height: 7))
            }
            c.setFillColor(NSColor.white.cgColor)
            for dx in [-6.0, 6.0] {
                let f = CGMutablePath(); f.move(to: CGPoint(x: cx + dx - 3, y: cy - 38)); f.addLine(to: CGPoint(x: cx + dx, y: cy - 47)); f.addLine(to: CGPoint(x: cx + dx + 3, y: cy - 38)); f.closeSubpath()
                c.addPath(f); c.fillPath()
            }
        }
    }

    // MARK: - Witch on a broom

    static let broomSize = CGSize(width: 300, height: 70)

    /// Broomstick lying horizontally, bristles at the left (the witch flies to the right).
    static func broom() -> SKTexture {
        texture("broom", broomSize) { c in
            inked(c, rounded(CGRect(x: 70, y: 30, width: 226, height: 12), 6), Palette.wood, line: 4)
            let brush = CGMutablePath()
            brush.move(to: CGPoint(x: 86, y: 44)); brush.addLine(to: CGPoint(x: 6, y: 64))
            brush.addQuadCurve(to: CGPoint(x: 6, y: 6), control: CGPoint(x: -6, y: 36))
            brush.addLine(to: CGPoint(x: 86, y: 28)); brush.closeSubpath()
            inked(c, brush, Costumes.straw, line: 4)
            c.setStrokeColor(Costumes.straw.blended(withFraction: 0.45, of: .brown)!.cgColor); c.setLineWidth(2)
            for y in stride(from: 16.0, through: 56, by: 8) { c.move(to: CGPoint(x: 12, y: y)); c.addLine(to: CGPoint(x: 80, y: 36 + (y - 36) * 0.3)); c.strokePath() }
            inked(c, rounded(CGRect(x: 80, y: 26, width: 12, height: 20), 3), Palette.red, line: 3)
        }
    }

    static let witchRiderSize = CGSize(width: 150, height: 150)

    /// The witch sitting side-saddle (body, dress, cape and boots), without the head.
    static func witchRider(_ color: Int) -> SKTexture {
        texture("witch-rider-\(color)", witchRiderSize) { c in
            let cloth = Costumes.witch[color % Costumes.witch.count]
            // Cape flowing back
            let cape = CGMutablePath()
            cape.move(to: CGPoint(x: 70, y: 128)); cape.addQuadCurve(to: CGPoint(x: 4, y: 60), control: CGPoint(x: 10, y: 120))
            cape.addLine(to: CGPoint(x: 20, y: 70)); cape.addLine(to: CGPoint(x: 12, y: 44)); cape.addLine(to: CGPoint(x: 40, y: 62))
            cape.addQuadCurve(to: CGPoint(x: 70, y: 100), control: CGPoint(x: 50, y: 90)); cape.closeSubpath()
            inked(c, cape, NSColor(white: 0.1, alpha: 1))
            // Legs hanging down with striped stockings
            for (x, dx) in [(74.0, 0.0), (92.0, 8.0)] {
                let leg = rounded(CGRect(x: x, y: 18, width: 14, height: 40), 6)
                c.addPath(leg); c.setFillColor(NSColor(white: 0.12, alpha: 1).cgColor); c.fillPath()
                c.saveGState(); c.addPath(leg); c.clip()
                c.setFillColor(Costumes.stripes[color % Costumes.stripes.count].cgColor)
                for y in stride(from: 20.0, through: 56, by: 9) { c.fill(CGRect(x: 60, y: y, width: 60, height: 4)) }
                c.restoreGState()
                outline(c, leg, 4)
                let boot = CGMutablePath()
                boot.move(to: CGPoint(x: x - 2, y: 24)); boot.addLine(to: CGPoint(x: x + 16, y: 24))
                boot.addQuadCurve(to: CGPoint(x: x + 26 + dx, y: 12), control: CGPoint(x: x + 20, y: 8))
                boot.addQuadCurve(to: CGPoint(x: x + 18 + dx, y: 4), control: CGPoint(x: x + 30 + dx, y: 2))
                boot.addLine(to: CGPoint(x: x - 2, y: 6)); boot.closeSubpath()
                inked(c, boot, NSColor(white: 0.1, alpha: 1), line: 3)
            }
            // Dress over the broom
            let dress = CGMutablePath()
            dress.move(to: CGPoint(x: 62, y: 128)); dress.addLine(to: CGPoint(x: 96, y: 128))
            dress.addQuadCurve(to: CGPoint(x: 118, y: 52), control: CGPoint(x: 112, y: 90))
            dress.addLine(to: CGPoint(x: 50, y: 52)); dress.addQuadCurve(to: CGPoint(x: 62, y: 128), control: CGPoint(x: 52, y: 90))
            dress.closeSubpath()
            inked(c, dress, cloth)
            inked(c, rounded(CGRect(x: 54, y: 76, width: 60, height: 10), 4), NSColor(white: 0.1, alpha: 1), line: 3)
        }
    }

    static let witchFaceSize = CGSize(width: 150, height: 190)

    /// The drawn witch head: green face, long nose, wart, wild hair and the tall hat.
    static func witchFace(_ color: Int) -> SKTexture {
        texture("witch-face-\(color)", witchFaceSize) { c in
            let hair = NSColor(srgbRed: 0.45, green: 0.15, blue: 0.5, alpha: 1)
            blob(c, [ellipse(40, 50, 24, 40), ellipse(110, 50, 24, 40), ellipse(75, 70, 50, 30)], hair, line: 4)
            inked(c, ellipse(75, 58, 42, 46), Spooky.witchSkin)
            // Nose with a wart
            let nose = CGMutablePath()
            nose.move(to: CGPoint(x: 82, y: 66)); nose.addQuadCurve(to: CGPoint(x: 122, y: 38), control: CGPoint(x: 100, y: 64))
            nose.addQuadCurve(to: CGPoint(x: 86, y: 46), control: CGPoint(x: 104, y: 40)); nose.closeSubpath()
            inked(c, nose, Spooky.witchSkin, line: 4)
            inked(c, ellipse(104, 50, 4, 4), Spooky.witchSkin.blended(withFraction: 0.4, of: .brown)!, line: 2)
            for dx in [-16.0, 14.0] {
                inked(c, ellipse(75 + dx, 72, 9, 10), Palette.gold, line: 3)
                c.setFillColor(ink.cgColor); c.fill(CGRect(x: 73 + dx, y: 66, width: 4, height: 12))
            }
            // Cackling grin
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: 52, y: 38)); mouth.addQuadCurve(to: CGPoint(x: 90, y: 34), control: CGPoint(x: 70, y: 14)); mouth.closeSubpath()
            inked(c, mouth, NSColor(srgbRed: 0.35, green: 0.05, blue: 0.1, alpha: 1), line: 3)
            c.setFillColor(NSColor.white.cgColor); c.fill(CGRect(x: 64, y: 30, width: 6, height: 6))
            // Hat (same as the costume's, smaller)
            c.saveGState()
            c.translateBy(x: 12, y: 86)
            c.scaleBy(x: 0.84, y: 0.66)
            c.draw(witchHatImage(color), in: CGRect(origin: .zero, size: witchHatSize))
            c.restoreGState()
        }
    }

    /// The hat's bitmap, for drawing it into another texture.
    private static func witchHatImage(_ color: Int) -> CGImage {
        witchHat(color).cgImage()
    }

    // MARK: - Skeleton (decorative dancer)

    static let skullSize = CGSize(width: 90, height: 96)

    static func skull() -> SKTexture {
        texture("skull", skullSize) { c in
            let head = CGMutablePath()
            head.addEllipse(in: CGRect(x: 6, y: 26, width: 78, height: 66))
            head.addRoundedRect(in: CGRect(x: 22, y: 6, width: 46, height: 34), cornerWidth: 10, cornerHeight: 10)
            blob(c, [CGPath(ellipseIn: CGRect(x: 6, y: 26, width: 78, height: 66), transform: nil), rounded(CGRect(x: 22, y: 6, width: 46, height: 34), 10)], Costumes.bone)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 18, y: 42, width: 22, height: 24))
            c.fillEllipse(in: CGRect(x: 50, y: 42, width: 22, height: 24))
            let nose = CGMutablePath(); nose.move(to: CGPoint(x: 45, y: 40)); nose.addLine(to: CGPoint(x: 39, y: 30)); nose.addLine(to: CGPoint(x: 51, y: 30)); nose.closeSubpath()
            c.addPath(nose); c.fillPath()
            c.setStrokeColor(ink.cgColor); c.setLineWidth(2.5)
            c.move(to: CGPoint(x: 26, y: 18)); c.addLine(to: CGPoint(x: 64, y: 18)); c.strokePath()
            for x in stride(from: 32.0, through: 58, by: 8) { c.move(to: CGPoint(x: x, y: 10)); c.addLine(to: CGPoint(x: x, y: 26)); c.strokePath() }
            // Glowing pupils
            c.setFillColor(Spooky.slime.cgColor)
            c.fillEllipse(in: CGRect(x: 26, y: 50, width: 7, height: 7))
            c.fillEllipse(in: CGRect(x: 57, y: 50, width: 7, height: 7))
        }
    }

    static let ribcageSize = CGSize(width: 80, height: 110)

    static func ribcage() -> SKTexture {
        texture("ribcage", ribcageSize) { c in
            c.setStrokeColor(ink.cgColor); c.setLineWidth(12)
            let spine = CGMutablePath(); spine.move(to: CGPoint(x: 40, y: 22)); spine.addLine(to: CGPoint(x: 40, y: 104))
            c.addPath(spine); c.strokePath()
            for y in [92.0, 78.0, 64.0] {
                let rib = CGMutablePath()
                rib.move(to: CGPoint(x: 40, y: y)); rib.addQuadCurve(to: CGPoint(x: 10, y: y - 12), control: CGPoint(x: 12, y: y + 4))
                rib.move(to: CGPoint(x: 40, y: y)); rib.addQuadCurve(to: CGPoint(x: 70, y: y - 12), control: CGPoint(x: 68, y: y + 4))
                c.addPath(rib); c.strokePath()
            }
            let pelvis = CGMutablePath()
            pelvis.move(to: CGPoint(x: 18, y: 26)); pelvis.addQuadCurve(to: CGPoint(x: 62, y: 26), control: CGPoint(x: 40, y: 0))
            pelvis.addQuadCurve(to: CGPoint(x: 18, y: 26), control: CGPoint(x: 40, y: 36)); pelvis.closeSubpath()
            c.addPath(pelvis); c.setLineWidth(6); c.strokePath()
            c.addPath(pelvis); c.setFillColor(Costumes.bone.cgColor); c.fillPath()
            c.setStrokeColor(Costumes.bone.cgColor); c.setLineWidth(6)
            c.addPath(spine); c.strokePath()
            for y in [92.0, 78.0, 64.0] {
                let rib = CGMutablePath()
                rib.move(to: CGPoint(x: 40, y: y)); rib.addQuadCurve(to: CGPoint(x: 10, y: y - 12), control: CGPoint(x: 12, y: y + 4))
                rib.move(to: CGPoint(x: 40, y: y)); rib.addQuadCurve(to: CGPoint(x: 70, y: y - 12), control: CGPoint(x: 68, y: y + 4))
                c.addPath(rib); c.strokePath()
            }
        }
    }

    static let boneLimbSize = CGSize(width: 30, height: 74)

    /// An arm or leg bone with knobby ends and a hand or foot at the bottom.
    static func boneLimb(foot: Bool) -> SKTexture {
        texture("bone-limb-\(foot)", boneLimbSize) { c in
            blob(c, [rounded(CGRect(x: 11, y: 16, width: 8, height: 52), 4), ellipse(15, 66, 8, 6), ellipse(15, 40, 7, 5)], Costumes.bone, line: 3)
            if foot {
                inked(c, rounded(CGRect(x: 4, y: 3, width: 24, height: 14), 6), Costumes.bone, line: 3)
            } else {
                inked(c, ellipse(15, 12, 9, 9), Costumes.bone, line: 3)
                c.setStrokeColor(ink.cgColor); c.setLineWidth(2)
                for x in [11.0, 15.0, 19.0] { c.move(to: CGPoint(x: x, y: 2)); c.addLine(to: CGPoint(x: x, y: 10)); c.strokePath() }
            }
        }
    }

    // MARK: - Ghost, pumpkin, crow, owl

    static let ghostSize = CGSize(width: 150, height: 180)

    static func ghost(frame: Int) -> SKTexture {
        texture("ghost-\(frame)", ghostSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 20, y: 30))
            p.addCurve(to: CGPoint(x: 130, y: 30), control1: CGPoint(x: 10, y: 200), control2: CGPoint(x: 140, y: 200))
            let waves = 4
            for i in 0..<waves {
                let x0 = 130 - CGFloat(i) * 110 / CGFloat(waves)
                let x1 = x0 - 110 / CGFloat(waves)
                let dip: CGFloat = (i + frame) % 2 == 0 ? 6 : 18
                p.addQuadCurve(to: CGPoint(x: x1, y: 30), control: CGPoint(x: (x0 + x1) / 2, y: dip))
            }
            p.closeSubpath()
            inked(c, p, Spooky.ghost)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 48, y: 104, width: 18, height: 26))
            c.fillEllipse(in: CGRect(x: 84, y: 104, width: 18, height: 26))
            c.fillEllipse(in: CGRect(x: 64, y: 62, width: 22, height: frame == 0 ? 26 : 18))
            c.setFillColor(NSColor(srgbRed: 1, green: 0.6, blue: 0.7, alpha: 0.6).cgColor)
            c.fillEllipse(in: CGRect(x: 34, y: 88, width: 16, height: 9))
            c.fillEllipse(in: CGRect(x: 100, y: 88, width: 16, height: 9))
        }
    }

    static let pumpkinSize = CGSize(width: 130, height: 120)

    /// A carved jack-o'-lantern (the inside glows; see `Critters.jackOLantern`).
    static func pumpkin(_ kind: Int) -> SKTexture {
        texture("pumpkin-\(kind)", pumpkinSize) { c in
            inked(c, rounded(CGRect(x: 58, y: 88, width: 14, height: 26), 4), Palette.leafDark, line: 4)
            let lobes = [ellipse(40, 52, 32, 44), ellipse(90, 52, 32, 44), ellipse(65, 52, 34, 48)]
            blob(c, lobes, Spooky.pumpkin)
            c.setStrokeColor(Spooky.pumpkinDark.cgColor); c.setLineWidth(3)
            for x in [44.0, 86.0] {
                c.move(to: CGPoint(x: x, y: 12)); c.addQuadCurve(to: CGPoint(x: x, y: 94), control: CGPoint(x: x + (x < 65 ? -10 : 10), y: 52)); c.strokePath()
            }
            let glow = Spooky.candle
            c.setFillColor(glow.cgColor); c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            func cut(_ p: CGPath) { c.addPath(p); c.fillPath(); c.addPath(p); c.strokePath() }
            for dx in [-20.0, 20.0] {
                let eye = CGMutablePath()
                if kind % 2 == 0 {
                    eye.move(to: CGPoint(x: 65 + dx - 11, y: 58)); eye.addLine(to: CGPoint(x: 65 + dx, y: 76)); eye.addLine(to: CGPoint(x: 65 + dx + 11, y: 58))
                } else {
                    eye.move(to: CGPoint(x: 65 + dx - 12, y: 70)); eye.addLine(to: CGPoint(x: 65 + dx + 12, y: 70)); eye.addLine(to: CGPoint(x: 65 + dx, y: 56))
                }
                eye.closeSubpath()
                cut(eye)
            }
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: 34, y: 40))
            mouth.addQuadCurve(to: CGPoint(x: 96, y: 40), control: CGPoint(x: 65, y: 10))
            mouth.addLine(to: CGPoint(x: 84, y: 36)); mouth.addLine(to: CGPoint(x: 78, y: 42)); mouth.addLine(to: CGPoint(x: 70, y: 36))
            mouth.addLine(to: CGPoint(x: 60, y: 36)); mouth.addLine(to: CGPoint(x: 52, y: 42)); mouth.addLine(to: CGPoint(x: 46, y: 36))
            mouth.closeSubpath()
            cut(mouth)
        }
    }

    static let crowSize = CGSize(width: 110, height: 90)

    /// A crow perched (frame 0) or cawing with wings up (frame 1), facing right.
    static func crow(frame: Int) -> SKTexture {
        texture("crow-\(frame)", crowSize) { c in
            let black = NSColor(srgbRed: 0.1, green: 0.1, blue: 0.16, alpha: 1)
            if frame == 1 {
                let wing = CGMutablePath(); wing.move(to: CGPoint(x: 40, y: 44)); wing.addLine(to: CGPoint(x: 8, y: 86)); wing.addLine(to: CGPoint(x: 30, y: 74)); wing.addLine(to: CGPoint(x: 26, y: 90)); wing.addLine(to: CGPoint(x: 60, y: 50)); wing.closeSubpath()
                inked(c, wing, black, line: 4)
            }
            let tail = CGMutablePath(); tail.move(to: CGPoint(x: 30, y: 30)); tail.addLine(to: CGPoint(x: 4, y: 14)); tail.addLine(to: CGPoint(x: 14, y: 34)); tail.closeSubpath()
            inked(c, tail, black, line: 4)
            inked(c, ellipse(46, 36, 26, 18), black)
            inked(c, ellipse(72, 54, 16, 15), black)
            let beak = CGMutablePath()
            if frame == 1 {
                beak.move(to: CGPoint(x: 84, y: 58)); beak.addLine(to: CGPoint(x: 106, y: 66)); beak.addLine(to: CGPoint(x: 88, y: 54))
                beak.addLine(to: CGPoint(x: 104, y: 44)); beak.addLine(to: CGPoint(x: 84, y: 50))
            } else {
                beak.move(to: CGPoint(x: 84, y: 58)); beak.addLine(to: CGPoint(x: 106, y: 52)); beak.addLine(to: CGPoint(x: 84, y: 48))
            }
            beak.closeSubpath()
            inked(c, beak, Palette.gold, line: 3)
            inked(c, ellipse(76, 58, 5, 5), Spooky.candle, line: 2)
            c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(3)
            for x in [44.0, 54.0] { c.move(to: CGPoint(x: x, y: 20)); c.addLine(to: CGPoint(x: x, y: 4)); c.strokePath() }
        }
    }

    static let owlSize = CGSize(width: 100, height: 120)

    static func owl(blink: Bool) -> SKTexture {
        texture("owl-\(blink)", owlSize) { c in
            let brown = NSColor(srgbRed: 0.45, green: 0.32, blue: 0.22, alpha: 1)
            for x in [30.0, 70.0] {
                let ear = CGMutablePath(); ear.move(to: CGPoint(x: x - 12, y: 96)); ear.addLine(to: CGPoint(x: x + (x < 50 ? -6 : 6), y: 118)); ear.addLine(to: CGPoint(x: x + 12, y: 96)); ear.closeSubpath()
                inked(c, ear, brown, line: 4)
            }
            inked(c, ellipse(50, 56, 40, 50), brown)
            inked(c, ellipse(50, 40, 24, 28), NSColor(srgbRed: 0.85, green: 0.75, blue: 0.55, alpha: 1), line: 3)
            for x in [32.0, 68.0] {
                inked(c, ellipse(x, 80, 16, 16), Spooky.candle, line: 3)
                c.setFillColor(ink.cgColor)
                if blink { c.fill(CGRect(x: x - 14, y: 78, width: 28, height: 4)) } else { c.fillEllipse(in: CGRect(x: x - 6, y: 74, width: 12, height: 12)) }
            }
            let beak = CGMutablePath(); beak.move(to: CGPoint(x: 44, y: 70)); beak.addLine(to: CGPoint(x: 56, y: 70)); beak.addLine(to: CGPoint(x: 50, y: 58)); beak.closeSubpath()
            inked(c, beak, Palette.gold, line: 3)
            c.setStrokeColor(brown.blended(withFraction: 0.4, of: .black)!.cgColor); c.setLineWidth(2)
            for y in stride(from: 26.0, through: 54, by: 10) {
                for x in [42.0, 58.0] { c.move(to: CGPoint(x: x - 5, y: y + 3)); c.addQuadCurve(to: CGPoint(x: x + 5, y: y + 3), control: CGPoint(x: x, y: y - 3)); c.strokePath() }
            }
        }
    }

    // MARK: - Cauldron

    static let cauldronSize = CGSize(width: 220, height: 170)

    static func cauldron() -> SKTexture {
        texture("cauldron", cauldronSize) { c in
            // Logs underneath
            for (x, a) in [(70.0, 0.25), (150.0, -0.25)] {
                c.saveGState(); c.translateBy(x: x, y: 14); c.rotate(by: a)
                inked(c, rounded(CGRect(x: -60, y: -9, width: 120, height: 18), 9), Palette.wood, line: 4)
                c.restoreGState()
            }
            for x in [60.0, 160.0] { inked(c, rounded(CGRect(x: x - 7, y: 14, width: 14, height: 28), 4), Spooky.iron, line: 4) }
            let pot = CGMutablePath()
            pot.move(to: CGPoint(x: 30, y: 130))
            pot.addCurve(to: CGPoint(x: 190, y: 130), control1: CGPoint(x: 10, y: 10), control2: CGPoint(x: 210, y: 10))
            pot.closeSubpath()
            inked(c, pot, Spooky.iron)
            c.setFillColor(NSColor.white.withAlphaComponent(0.25).cgColor)
            c.fillEllipse(in: CGRect(x: 48, y: 70, width: 22, height: 40))
            inked(c, ellipse(110, 130, 88, 18), Spooky.slime)
            inked(c, rounded(CGRect(x: 16, y: 122, width: 188, height: 18), 9), Spooky.iron, line: 5)
            c.saveGState(); c.addPath(ellipse(110, 131, 82, 9)); c.setFillColor(Spooky.slime.cgColor); c.fillPath(); c.restoreGState()
        }
    }

    static let slimeBubbleSize = CGSize(width: 40, height: 40)

    static func slimeBubble() -> SKTexture {
        texture("slime-bubble", slimeBubbleSize) { c in
            inked(c, ellipse(20, 20, 15, 15), Spooky.slime.blended(withFraction: 0.2, of: .white)!, line: 3)
            c.setFillColor(NSColor.white.withAlphaComponent(0.8).cgColor)
            c.fillEllipse(in: CGRect(x: 12, y: 22, width: 7, height: 7))
        }
    }

    // MARK: - Dragon with a face

    /// The dragon body without its head (a crew face, or `dragonHead`, sits on the neck instead).
    static func dragonBodyHeadless() -> SKTexture {
        texture("dragon-body-headless", dragonSize) { c in
            let green = NSColor(srgbRed: 0.2, green: 0.62, blue: 0.3, alpha: 1)
            let belly = NSColor(srgbRed: 0.98, green: 0.85, blue: 0.4, alpha: 1)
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
            inked(c, ellipse(200, 100, 75, 48), green)
            c.saveGState(); c.addPath(ellipse(200, 100, 75, 48)); c.clip()
            c.setFillColor(belly.cgColor); c.fillEllipse(in: CGRect(x: 140, y: 40, width: 130, height: 50))
            c.restoreGState()
            c.addPath(ellipse(200, 100, 75, 48)); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            for x in [170.0, 230.0] { inked(c, rounded(CGRect(x: x - 12, y: 34, width: 24, height: 40), 10), green, line: 4) }
            let neck = CGMutablePath()
            neck.move(to: CGPoint(x: 250, y: 130)); neck.addQuadCurve(to: CGPoint(x: 330, y: 186), control: CGPoint(x: 290, y: 130))
            neck.addLine(to: CGPoint(x: 352, y: 166)); neck.addQuadCurve(to: CGPoint(x: 262, y: 104), control: CGPoint(x: 300, y: 104))
            neck.closeSubpath()
            inked(c, neck, green)
            for x in stride(from: 150.0, through: 250, by: 25) {
                let y = 100 + 46 * sqrt(max(0, 1 - pow((x - 200) / 78, 2)))
                let s = CGMutablePath(); s.move(to: CGPoint(x: x - 9, y: y - 4)); s.addLine(to: CGPoint(x: x, y: y + 16)); s.addLine(to: CGPoint(x: x + 9, y: y - 4)); s.closeSubpath()
                inked(c, s, Palette.red, line: 3)
            }
        }
    }

    static let dragonHeadSize = CGSize(width: 140, height: 110)

    /// The drawn dragon head (for when no crew face is free), facing right.
    static func dragonHead() -> SKTexture {
        texture("dragon-head", dragonHeadSize) { c in
            let green = NSColor(srgbRed: 0.2, green: 0.62, blue: 0.3, alpha: 1)
            for (x, h) in [(36.0, 34.0), (58.0, 28.0)] {
                let horn = CGMutablePath(); horn.move(to: CGPoint(x: x, y: 70)); horn.addLine(to: CGPoint(x: x - 14, y: 70 + h)); horn.addLine(to: CGPoint(x: x + 10, y: 72)); horn.closeSubpath()
                inked(c, horn, NSColor(white: 0.95, alpha: 1), line: 3)
            }
            inked(c, rounded(CGRect(x: 18, y: 22, width: 112, height: 56), 24), green)
            inked(c, ellipse(66, 58, 10, 11), .white, line: 3)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 68, y: 53, width: 7, height: 9))
            c.fillEllipse(in: CGRect(x: 116, y: 56, width: 5, height: 5))
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 74, y: 34)); c.addLine(to: CGPoint(x: 126, y: 36)); c.strokePath()
            c.setFillColor(NSColor.white.cgColor)
            for x in stride(from: 82.0, through: 114, by: 10) {
                let t = CGMutablePath(); t.move(to: CGPoint(x: x, y: 35)); t.addLine(to: CGPoint(x: x + 4, y: 27)); t.addLine(to: CGPoint(x: x + 8, y: 35)); t.closeSubpath()
                c.addPath(t); c.fillPath()
            }
        }
    }

    static let hornsSize = CGSize(width: 160, height: 70)

    /// Dragon horns worn on a crew face.
    static func dragonHorns() -> SKTexture {
        texture("dragon-horns", hornsSize) { c in
            for (x, dir) in [(40.0, -1.0), (120.0, 1.0)] {
                let horn = CGMutablePath()
                horn.move(to: CGPoint(x: x - 16, y: 8))
                horn.addQuadCurve(to: CGPoint(x: x + dir * 34, y: 66), control: CGPoint(x: x - 8 + dir * 2, y: 50))
                horn.addQuadCurve(to: CGPoint(x: x + 16, y: 8), control: CGPoint(x: x + 10 + dir * 4, y: 36))
                horn.closeSubpath()
                inked(c, horn, NSColor(white: 0.95, alpha: 1), line: 4)
                c.setStrokeColor(NSColor(white: 0.6, alpha: 1).cgColor); c.setLineWidth(2)
                for y in [24.0, 38.0] { c.move(to: CGPoint(x: x - 12 + dir * 3, y: y)); c.addLine(to: CGPoint(x: x + 10 + dir * 6, y: y + 3)); c.strokePath() }
            }
        }
    }
}
