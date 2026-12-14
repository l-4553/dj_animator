import AppKit
import SpriteKit

/// Instruments the crew plays, music notes, and the stage curtain.
extension ComicArt {
    // MARK: - Instruments (drawn upright, the neck pointing up)

    static let accordionSize = CGSize(width: 96, height: 72)

    static func accordion() -> SKTexture {
        texture("accordion", accordionSize) { c in
            // Bellows between two red end boards.
            inked(c, CGPath(rect: CGRect(x: 18, y: 8, width: 60, height: 56), transform: nil), Palette.sail, line: 4)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(2.5)
            for i in 1..<6 {
                let x = 18 + CGFloat(i) * 10
                c.move(to: CGPoint(x: x, y: 10)); c.addLine(to: CGPoint(x: x, y: 62))
            }
            c.strokePath()
            for x in [CGFloat(4), 74] {
                inked(c, rounded(CGRect(x: x, y: 4, width: 18, height: 64), 4), Palette.red, line: 4)
            }
            // Buttons on the left, keys on the right.
            for i in 0..<4 { inked(c, ellipse(13, 16 + CGFloat(i) * 13, 3.5, 3.5), Palette.gold, line: 2) }
            for i in 0..<5 { inked(c, CGPath(rect: CGRect(x: 77, y: 10 + CGFloat(i) * 11, width: 12, height: 9), transform: nil), .white, line: 2) }
        }
    }

    static let guitarSize = CGSize(width: 56, height: 150)

    static func guitar() -> SKTexture {
        texture("guitar", guitarSize) { c in
            inked(c, rounded(CGRect(x: 23, y: 60, width: 10, height: 76), 3), Palette.woodDark, line: 3)
            inked(c, rounded(CGRect(x: 20, y: 132, width: 16, height: 16), 4), Palette.woodDark, line: 3)
            let amber = NSColor(srgbRed: 0.9, green: 0.55, blue: 0.2, alpha: 1)
            blob(c, [ellipse(28, 30, 25, 24), ellipse(28, 64, 18, 18)], amber, line: 3)
            inked(c, ellipse(28, 52, 7, 7), ink, line: 1)
            inked(c, CGPath(rect: CGRect(x: 18, y: 22, width: 20, height: 5), transform: nil), Palette.woodDark, line: 2)
            c.setStrokeColor(NSColor(white: 0.95, alpha: 1).cgColor); c.setLineWidth(1)
            for dx in [CGFloat(-3), -1, 1, 3] {
                c.move(to: CGPoint(x: 28 + dx, y: 25)); c.addLine(to: CGPoint(x: 28 + dx, y: 140))
            }
            c.strokePath()
        }
    }

    static let violinSize = CGSize(width: 34, height: 88)
    static let celloSize = CGSize(width: 76, height: 210)

    /// Violin and cello share a shape; the cello is bigger, darker and has a spike to stand on.
    static func violin(cello: Bool = false) -> SKTexture {
        let size = cello ? celloSize : violinSize
        return texture(cello ? "cello" : "violin", size) { c in
            let k = size.width / 34
            let spike: CGFloat = cello ? 16 : 0
            if cello {
                c.setStrokeColor(NSColor(white: 0.55, alpha: 1).cgColor); c.setLineWidth(4)
                c.move(to: CGPoint(x: size.width / 2, y: 1)); c.addLine(to: CGPoint(x: size.width / 2, y: spike + 4)); c.strokePath()
            }
            c.translateBy(x: 0, y: spike)
            c.scaleBy(x: k, y: (size.height - spike) / 88)
            let body = cello ? NSColor(srgbRed: 0.55, green: 0.22, blue: 0.1, alpha: 1) : NSColor(srgbRed: 0.75, green: 0.35, blue: 0.12, alpha: 1)
            inked(c, rounded(CGRect(x: 14, y: 40, width: 6, height: 42), 2), ink, line: 1.5)
            inked(c, ellipse(17, 83, 4, 5), Palette.woodDark, line: 1.5)
            blob(c, [ellipse(17, 14, 15, 12), ellipse(17, 34, 12, 10)], body, line: 2)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(1.5)
            for x in [CGFloat(10), 24] {
                c.move(to: CGPoint(x: x, y: 18)); c.addCurve(to: CGPoint(x: x, y: 32), control1: CGPoint(x: x - 3, y: 23), control2: CGPoint(x: x + 3, y: 27))
            }
            c.strokePath()
            inked(c, CGPath(rect: CGRect(x: 12, y: 8, width: 10, height: 3), transform: nil), Palette.woodDark, line: 1)
        }
    }

    static let pianoSize = CGSize(width: 130, height: 118)

    /// A small upright piano, keyboard facing the player (left side of the texture).
    static func piano() -> SKTexture {
        texture("piano", pianoSize) { c in
            inked(c, CGPath(rect: CGRect(x: 40, y: 4, width: 84, height: 108), transform: nil), Palette.woodDark, line: 4)
            inked(c, CGPath(rect: CGRect(x: 34, y: 108, width: 94, height: 8), transform: nil), Palette.wood, line: 3)
            // Keyboard shelf sticking out toward the player.
            inked(c, CGPath(rect: CGRect(x: 4, y: 56, width: 50, height: 16), transform: nil), .white, line: 3)
            c.setFillColor(ink.cgColor)
            for i in 0..<5 where i != 2 { c.fill(CGRect(x: 8 + CGFloat(i) * 9, y: 64, width: 5, height: 8)) }
            inked(c, CGPath(rect: CGRect(x: 8, y: 4, width: 10, height: 52), transform: nil), Palette.woodDark, line: 3)
            inked(c, rounded(CGRect(x: 58, y: 20, width: 52, height: 70), 6), Palette.wood, line: 3)
            inked(c, ellipse(84, 55, 10, 14), Palette.gold, line: 2)
        }
    }

    static let bowSize = CGSize(width: 8, height: 110)

    /// A string bow, held at its lower end.
    static func bow() -> SKTexture {
        texture("bow", bowSize) { c in
            c.setStrokeColor(Palette.woodDark.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 3, y: 4)); c.addLine(to: CGPoint(x: 3, y: 106)); c.strokePath()
            c.setStrokeColor(NSColor(white: 0.95, alpha: 1).cgColor); c.setLineWidth(1.5)
            c.move(to: CGPoint(x: 6, y: 8)); c.addLine(to: CGPoint(x: 6, y: 104)); c.strokePath()
            inked(c, CGPath(rect: CGRect(x: 1, y: 2, width: 6, height: 8), transform: nil), ink, line: 1)
        }
    }

    // MARK: - Notes

    static let noteSize = CGSize(width: 56, height: 64)
    static let noteColors: [NSColor] = [Palette.gold, .systemPink, .systemTeal, .white, .systemOrange, .systemGreen]

    static func note(_ kind: Int) -> SKTexture {
        let glyphs = ["♪", "♫", "♬", "♩"]
        let g = glyphs[kind % glyphs.count]
        return texture("note-\(kind % glyphs.count)", noteSize) { c in
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
            let font = NSFont.systemFont(ofSize: 52, weight: .black)
            let para = NSMutableParagraphStyle(); para.alignment = .center
            let r = CGRect(x: 0, y: 0, width: noteSize.width, height: noteSize.height)
            NSAttributedString(string: g, attributes: [.font: font, .paragraphStyle: para, .foregroundColor: ink,
                                                        .strokeColor: ink, .strokeWidth: -14]).draw(in: r)
            NSAttributedString(string: g, attributes: [.font: font, .paragraphStyle: para, .foregroundColor: NSColor.white]).draw(in: r)
            NSGraphicsContext.restoreGraphicsState()
        }
    }

    // MARK: - Curtain

    static let curtainSize = CGSize(width: 1060, height: 1180)

    /// One red velvet drape with deep folds and a gold fringe; its inner edge (the one that meets the
    /// other drape) is the texture's right side.
    static func curtain() -> SKTexture { texture("curtain", curtainSize, scale: 1, drawCurtain) }

    static func drawCurtain(_ c: CGContext) {
            let w = curtainSize.width, h = curtainSize.height
            let space = CGColorSpace(name: CGColorSpace.sRGB)!
            let dark = NSColor(srgbRed: 0.32, green: 0.02, blue: 0.04, alpha: 1).cgColor
            let mid = NSColor(srgbRed: 0.68, green: 0.05, blue: 0.08, alpha: 1).cgColor
            let light = NSColor(srgbRed: 0.92, green: 0.22, blue: 0.2, alpha: 1).cgColor
            // Solid underneath, so the seams between the folds can never let anything show through.
            c.setFillColor(dark)
            c.fill(CGRect(x: 0, y: 0, width: w, height: h))
            let folds = 6
            let fw = (w / CGFloat(folds)).rounded()
            let grad = CGGradient(colorsSpace: space, colors: [dark, mid, light, mid, dark] as CFArray, locations: [0, 0.3, 0.55, 0.75, 1])!
            for i in 0..<folds {
                let x = CGFloat(i) * fw
                c.saveGState()
                c.clip(to: CGRect(x: x, y: 0, width: i == folds - 1 ? w - x : fw, height: h))
                c.drawLinearGradient(grad, start: CGPoint(x: x, y: 0), end: CGPoint(x: x + fw, y: 0), options: [])
                c.restoreGState()
            }
            // Soft shading toward the floor and a gold fringe.
            let shade = CGGradient(colorsSpace: space, colors: [NSColor(white: 0, alpha: 0.45).cgColor, NSColor(white: 0, alpha: 0).cgColor] as CFArray, locations: [0, 1])!
            c.drawLinearGradient(shade, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h * 0.35), options: [])
            c.setFillColor(Palette.gold.cgColor)
            c.fill(CGRect(x: 0, y: 0, width: w, height: 26))
            c.setStrokeColor(NSColor(srgbRed: 0.7, green: 0.5, blue: 0.05, alpha: 1).cgColor); c.setLineWidth(3)
            var x: CGFloat = 4
            while x < w { c.move(to: CGPoint(x: x, y: 2)); c.addLine(to: CGPoint(x: x, y: 24)); x += 9 }
            c.strokePath()
            c.setStrokeColor(ink.cgColor); c.setLineWidth(8)
            c.move(to: CGPoint(x: w - 4, y: 0)); c.addLine(to: CGPoint(x: w - 4, y: h)); c.strokePath()
            c.move(to: CGPoint(x: 0, y: 28)); c.addLine(to: CGPoint(x: w, y: 28)); c.strokePath()
    }

    static let valanceSize = CGSize(width: 2000, height: 190)

    /// The scalloped pelmet across the top of the stage.
    static func valance() -> SKTexture { texture("valance", valanceSize, scale: 1, drawValance) }

    static func drawValance(_ c: CGContext) {
            let w = valanceSize.width, h = valanceSize.height
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 0, y: h))
            p.addLine(to: CGPoint(x: 0, y: 70))
            let n = 10
            let sw = w / CGFloat(n)
            for i in 0..<n {
                let x0 = CGFloat(i) * sw
                p.addQuadCurve(to: CGPoint(x: x0 + sw, y: 70), control: CGPoint(x: x0 + sw / 2, y: -10))
            }
            p.addLine(to: CGPoint(x: w, y: h))
            p.closeSubpath()
            inked(c, p, NSColor(srgbRed: 0.6, green: 0.04, blue: 0.07, alpha: 1), line: 8)
            c.saveGState()
            c.addPath(p); c.clip()
            c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(14)
            let trim = CGMutablePath()
            trim.move(to: CGPoint(x: 0, y: 84))
            for i in 0..<n {
                let x0 = CGFloat(i) * sw
                trim.addQuadCurve(to: CGPoint(x: x0 + sw, y: 84), control: CGPoint(x: x0 + sw / 2, y: 6))
            }
            c.addPath(trim); c.strokePath()
            c.setFillColor(NSColor(white: 0, alpha: 0.25).cgColor)
            c.fill(CGRect(x: 0, y: h - 30, width: w, height: 30))
            c.restoreGState()
            for i in 0..<n {
                inked(c, ellipse(CGFloat(i) * sw + sw / 2, 30, 9, 12), Palette.gold, line: 3)
            }
    }
}
