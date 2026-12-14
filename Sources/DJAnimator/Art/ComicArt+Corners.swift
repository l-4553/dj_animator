import DJAnimatorCore
import AppKit
import SpriteKit

/// Corner ornaments for each act, shown in the four corners while *Fade the corners to black* is on.
/// Each picture is the bottom-left corner (the corner itself at the origin); the stage mirrors it into the others.
extension ComicArt {
    static let cornerSize = CGSize(width: 340, height: 340)

    private static func hx(_ v: Int, _ a: CGFloat = 1) -> NSColor {
        NSColor(srgbRed: CGFloat(v >> 16 & 255) / 255, green: CGFloat(v >> 8 & 255) / 255, blue: CGFloat(v & 255) / 255, alpha: a)
    }

    private static func stroke(_ c: CGContext, _ p: CGPath, _ col: NSColor, _ w: CGFloat, outline: CGFloat = 0) {
        c.setLineCap(.round); c.setLineJoin(.round)
        if outline > 0 { c.addPath(p); c.setStrokeColor(NSColor.black.cgColor); c.setLineWidth(w + outline); c.strokePath() }
        c.addPath(p); c.setStrokeColor(col.cgColor); c.setLineWidth(w); c.strokePath()
    }

    private static func curve(_ pts: [CGPoint]) -> CGPath {
        // A smooth line through the points (quad curves via the midpoints).
        let p = CGMutablePath()
        guard pts.count > 1 else { return p }
        p.move(to: pts[0])
        for i in 1..<pts.count - 1 {
            let mid = CGPoint(x: (pts[i].x + pts[i + 1].x) / 2, y: (pts[i].y + pts[i + 1].y) / 2)
            p.addQuadCurve(to: mid, control: pts[i])
        }
        p.addLine(to: pts[pts.count - 1])
        return p
    }

    private static func star(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ col: NSColor, points: Int = 5, inner: CGFloat = 0.45, line: CGFloat = 3) {
        let p = CGMutablePath()
        for i in 0..<points * 2 {
            let a = CGFloat(i) / CGFloat(points * 2) * 2 * .pi + .pi / 2, rr = i % 2 == 0 ? r : r * inner
            let q = CGPoint(x: x + cos(a) * rr, y: y + sin(a) * rr)
            if i == 0 { p.move(to: q) } else { p.addLine(to: q) }
        }
        p.closeSubpath()
        inked(c, p, col, line: line)
    }

    static func cornerOrnament(act: String) -> SKTexture? {
        let known = ["pirates", "halloween", "maerchen", "tiefsee", "baumhaus", "lizum", "goa"]
        guard known.contains(act) else { return nil }
        return texture("corner-\(act)", cornerSize, scale: 1) { c in
            switch act {
            case "pirates": pirateCorner(c)
            case "halloween": webCorner(c)
            case "maerchen": fairyCorner(c)
            case "tiefsee": seaCorner(c)
            case "baumhaus": forestCorner(c)
            case "lizum": snowCorner(c)
            default: goaCorner(c)
            }
        }
    }

    private static func pirateCorner(_ c: CGContext) {
        // A rope along the corner, with its twist drawn on, and an anchor.
        let rope = curve([CGPoint(x: 0, y: 300), CGPoint(x: 40, y: 150), CGPoint(x: 150, y: 40), CGPoint(x: 300, y: 0)])
        stroke(c, rope, hx(0xC8A05A), 22, outline: 8)
        c.addPath(rope); c.setStrokeColor(hx(0x7A5A2A).cgColor); c.setLineWidth(22); c.setLineDash(phase: 0, lengths: [5, 13]); c.strokePath(); c.setLineDash(phase: 0, lengths: [])
        let iron = hx(0x3B4752)
        let a = CGPoint(x: 92, y: 92)
        c.saveGState(); c.translateBy(x: a.x, y: a.y); c.rotate(by: -.pi / 4)
        inked(c, CGPath(roundedRect: CGRect(x: -7, y: -55, width: 14, height: 105), cornerWidth: 6, cornerHeight: 6, transform: nil), iron, line: 4)
        inked(c, CGPath(roundedRect: CGRect(x: -32, y: 26, width: 64, height: 12), cornerWidth: 6, cornerHeight: 6, transform: nil), iron, line: 4)
        let ring = CGMutablePath(); ring.addEllipse(in: CGRect(x: -14, y: 48, width: 28, height: 28))
        stroke(c, ring, iron, 8, outline: 6)
        let arms = CGMutablePath(); arms.addArc(center: CGPoint(x: 0, y: -10), radius: 48, startAngle: .pi * 1.05, endAngle: .pi * 1.95, clockwise: false)
        stroke(c, arms, iron, 12, outline: 7)
        for s in [-1.0, 1.0] as [CGFloat] {
            let f = CGMutablePath(); f.move(to: CGPoint(x: s * 46, y: -26)); f.addLine(to: CGPoint(x: s * 58, y: 2)); f.addLine(to: CGPoint(x: s * 30, y: -14)); f.closeSubpath()
            inked(c, f, iron, line: 4)
        }
        c.restoreGState()
    }

    private static func webCorner(_ c: CGContext) {
        let silk = NSColor(white: 0.92, alpha: 0.9)
        let angles = (0...6).map { CGFloat($0) / 6 * .pi / 2 }
        for a in angles {
            let p = CGMutablePath(); p.move(to: .zero); p.addLine(to: CGPoint(x: cos(a) * 330, y: sin(a) * 330))
            stroke(c, p, silk, 3)
        }
        for r in stride(from: CGFloat(55), through: 300, by: 50) {
            let p = CGMutablePath()
            for i in 0..<angles.count - 1 {
                let a0 = angles[i], a1 = angles[i + 1], am = (a0 + a1) / 2
                let p0 = CGPoint(x: cos(a0) * r, y: sin(a0) * r), p1 = CGPoint(x: cos(a1) * r, y: sin(a1) * r)
                if i == 0 { p.move(to: p0) }
                p.addQuadCurve(to: p1, control: CGPoint(x: cos(am) * r * 0.86, y: sin(am) * r * 0.86))
            }
            stroke(c, p, silk, 2.5)
        }
        // The spider on its thread.
        let thread = CGMutablePath(); thread.move(to: CGPoint(x: 150, y: 150)); thread.addLine(to: CGPoint(x: 175, y: 120))
        stroke(c, thread, silk, 2)
        c.setStrokeColor(NSColor.black.cgColor); c.setLineWidth(5); c.setLineCap(.round)
        for s in [-1.0, 1.0] as [CGFloat] {
            for k in 0..<4 {
                let y = 112 - CGFloat(k) * 7
                c.move(to: CGPoint(x: 175, y: y)); c.addQuadCurve(to: CGPoint(x: 175 + s * 34, y: y - 18 + CGFloat(k) * 4), control: CGPoint(x: 175 + s * 24, y: y + 14))
                c.strokePath()
            }
        }
        inked(c, ellipse(175, 102, 17, 20), hx(0x1A1A1A), line: 3)
        inked(c, ellipse(175, 124, 11, 10), hx(0x1A1A1A), line: 3)
        c.setFillColor(hx(0xFF3B1F).cgColor)
        c.fillEllipse(in: CGRect(x: 168, y: 122, width: 5, height: 5)); c.fillEllipse(in: CGRect(x: 177, y: 122, width: 5, height: 5))
    }

    private static func fairyCorner(_ c: CGContext) {
        let gold = hx(0xE8B83A)
        // Two scrolls rolling into a curl near the corner.
        for flip in [false, true] {
            c.saveGState()
            if flip { c.concatenate(CGAffineTransform(a: 0, b: 1, c: 1, d: 0, tx: 0, ty: 0)) }
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 310, y: 18))
            p.addCurve(to: CGPoint(x: 90, y: 40), control1: CGPoint(x: 230, y: 10), control2: CGPoint(x: 150, y: 70))
            p.addCurve(to: CGPoint(x: 70, y: 90), control1: CGPoint(x: 50, y: 20), control2: CGPoint(x: 30, y: 80))
            p.addCurve(to: CGPoint(x: 100, y: 70), control1: CGPoint(x: 95, y: 100), control2: CGPoint(x: 112, y: 80))
            stroke(c, p, gold, 10, outline: 7)
            for (x, y, a) in [(220.0, 32.0, 0.5), (170, 48, -0.4)] as [(CGFloat, CGFloat, CGFloat)] {
                c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: a)
                inked(c, ellipse(0, 18, 9, 18), hx(0x58A84A), line: 4)
                c.restoreGState()
            }
            c.restoreGState()
        }
        star(c, 45, 45, 26, gold, line: 5)
        star(c, 150, 120, 12, hx(0xFFF3B0), line: 3)
        star(c, 112, 175, 9, hx(0xFFF3B0), line: 3)
        c.setFillColor(hx(0xFFF3B0).cgColor)
        for (x, y) in [(200.0, 95.0), (95, 230), (240, 150)] as [(CGFloat, CGFloat)] { c.fillEllipse(in: CGRect(x: x - 4, y: y - 4, width: 8, height: 8)) }
    }

    private static func seaCorner(_ c: CGContext) {
        // Seaweed swaying up, a pink coral, a starfish and a shell.
        for (x, h, col) in [(30.0, 300.0, 0x2E9E5B), (70, 220, 0x3DBB6B), (14, 180, 0x24804A)] as [(CGFloat, CGFloat, Int)] {
            var pts: [CGPoint] = []
            for i in 0...6 { pts.append(CGPoint(x: x + (i % 2 == 0 ? -10 : 14), y: CGFloat(i) / 6 * h)) }
            stroke(c, curve(pts), hx(col), 16, outline: 7)
        }
        let coral = hx(0xFF6F91)
        func branch(_ p: CGPoint, _ a: CGFloat, _ len: CGFloat, _ depth: Int) {
            let q = CGPoint(x: p.x + cos(a) * len, y: p.y + sin(a) * len)
            let path = CGMutablePath(); path.move(to: p); path.addLine(to: q)
            stroke(c, path, coral, CGFloat(depth) * 4 + 4, outline: 6)
            if depth > 0 { branch(q, a - 0.45, len * 0.72, depth - 1); branch(q, a + 0.4, len * 0.7, depth - 1) }
        }
        branch(CGPoint(x: 160, y: 0), .pi / 2 - 0.2, 60, 3)
        star(c, 250, 30, 30, hx(0xFF9A3C), inner: 0.42, line: 5)
        let shell = CGMutablePath(); shell.move(to: CGPoint(x: 95, y: 8)); shell.addArc(center: CGPoint(x: 115, y: 8), radius: 20, startAngle: .pi, endAngle: 0, clockwise: true); shell.closeSubpath()
        inked(c, shell, hx(0xFFE0C2), line: 4)
    }

    private static func forestCorner(_ c: CGContext) {
        // A vine with leaves along both edges, and a red toadstool in the corner.
        let vine = curve([CGPoint(x: 0, y: 320), CGPoint(x: 30, y: 180), CGPoint(x: 60, y: 60), CGPoint(x: 180, y: 30), CGPoint(x: 320, y: 6)])
        stroke(c, vine, hx(0x5B3A1E), 9, outline: 6)
        let greens = [0x3FA34D, 0x2E7D32, 0x7CC444]
        for (i, (x, y, a)) in ([(26, 250, 0.4), (36, 190, -0.5), (46, 130, 0.6), (120, 42, -1.2), (200, 30, 1.9), (270, 16, -1.4), (20, 290, -0.3)] as [(CGFloat, CGFloat, CGFloat)]).enumerated() {
            c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: a)
            inked(c, ellipse(0, 22, 13, 24), hx(greens[i % 3]), line: 4)
            c.restoreGState()
        }
        inked(c, CGPath(roundedRect: CGRect(x: 82, y: 14, width: 24, height: 50), cornerWidth: 10, cornerHeight: 10, transform: nil), hx(0xF5ECD5), line: 5)
        let cap = CGMutablePath(); cap.move(to: CGPoint(x: 52, y: 58)); cap.addCurve(to: CGPoint(x: 136, y: 58), control1: CGPoint(x: 56, y: 118), control2: CGPoint(x: 132, y: 118)); cap.closeSubpath()
        inked(c, cap, hx(0xD7262E), line: 5)
        c.setFillColor(NSColor.white.cgColor)
        for (x, y, r) in [(76.0, 78.0, 7.0), (102, 92, 8), (122, 70, 5), (88, 64, 4)] as [(CGFloat, CGFloat, CGFloat)] { c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
    }

    private static func snowCorner(_ c: CGContext) {
        // A drift heaped into the corner, and some big flakes.
        let drift = CGMutablePath()
        drift.move(to: CGPoint(x: 0, y: 230))
        drift.addCurve(to: CGPoint(x: 90, y: 110), control1: CGPoint(x: 40, y: 220), control2: CGPoint(x: 40, y: 130))
        drift.addCurve(to: CGPoint(x: 170, y: 60), control1: CGPoint(x: 130, y: 100), control2: CGPoint(x: 130, y: 60))
        drift.addCurve(to: CGPoint(x: 260, y: 0), control1: CGPoint(x: 220, y: 60), control2: CGPoint(x: 240, y: 10))
        drift.addLine(to: .zero); drift.closeSubpath()
        inked(c, drift, hx(0xF4F9FF), line: 6)
        let shade = CGMutablePath(); shade.move(to: CGPoint(x: 20, y: 60)); shade.addQuadCurve(to: CGPoint(x: 110, y: 20), control: CGPoint(x: 50, y: 30))
        stroke(c, shade, hx(0xBCD6EE), 8)
        for (x, y, r) in [(80.0, 200.0, 22.0), (200, 110, 18), (150, 250, 14), (260, 70, 12)] as [(CGFloat, CGFloat, CGFloat)] {
            let f = CGMutablePath()
            for k in 0..<3 {
                let a = CGFloat(k) / 3 * .pi
                f.move(to: CGPoint(x: x - cos(a) * r, y: y - sin(a) * r)); f.addLine(to: CGPoint(x: x + cos(a) * r, y: y + sin(a) * r))
            }
            stroke(c, f, .white, 5, outline: 4)
        }
    }

    private static func goaCorner(_ c: CGContext) {
        // A quarter of a neon string-art mandala around the corner, with marigolds along its rim.
        let neon = [0xFF3CF0, 0x39FF14, 0x00E5FF, 0xFFF01F, 0xFF7A00, 0x9D4DFF]
        for (i, r) in [250.0, 190, 130, 75].enumerated() {
            let arc = CGMutablePath(); arc.addArc(center: .zero, radius: r, startAngle: 0, endAngle: .pi / 2, clockwise: false)
            c.setShadow(offset: .zero, blur: 10, color: hx(neon[i]).cgColor)
            stroke(c, arc, hx(neon[i]), 5)
        }
        let n = 9
        let lines = CGMutablePath()
        for i in 0...n {
            let a0 = CGFloat(i) / CGFloat(n) * .pi / 2, a1 = CGFloat(min(n, i + 3)) / CGFloat(n) * .pi / 2
            lines.move(to: CGPoint(x: cos(a0) * 250, y: sin(a0) * 250)); lines.addLine(to: CGPoint(x: cos(a1) * 130, y: sin(a1) * 130))
        }
        c.setShadow(offset: .zero, blur: 8, color: hx(neon[4]).cgColor)
        stroke(c, lines, hx(neon[4]), 3)
        c.setShadow(offset: .zero, blur: 0, color: nil)
        let flowers = (0..<3).map { goaMarigold($0).cgImage() }
        for i in 0...6 {
            let a = CGFloat(i) / 6 * .pi / 2, r: CGFloat = 288
            c.draw(flowers[i % 3], in: CGRect(x: cos(a) * r - 24, y: sin(a) * r - 24, width: 48, height: 48))
        }
        c.setFillColor(hx(neon[0]).cgColor); c.fillEllipse(in: CGRect(x: -40, y: -40, width: 80, height: 80))
        c.setFillColor(hx(neon[2]).cgColor); c.fillEllipse(in: CGRect(x: -22, y: -22, width: 44, height: 44))
    }
}
