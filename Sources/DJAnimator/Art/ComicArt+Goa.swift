import DJAnimatorCore
import AppKit
import SpriteKit

/// Art for the Goa act: Anjuna beach under the full moon, UV string-art mandalas and tapestries glowing in the
/// jungle, the Wednesday flea market, Chapora Fort at sunset, the Hilltop stage at Vagator and sunrise on the beach.
extension ComicArt {
    enum Goa {
        static func rgb(_ hex: Int) -> NSColor {
            NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
        static let sand = rgb(0xF2D29B), trunk = rgb(0x9A6B3E), trunkDark = rgb(0x6E4826), frond = rgb(0x3FA34D), frondDark = rgb(0x24702F)
        static let neon = [rgb(0xFF3CF0), rgb(0x39FF14), rgb(0x00E5FF), rgb(0xFFF01F), rgb(0xFF7A00), rgb(0x9D4DFF)]
        static let laterite = rgb(0xB5552F), lateriteDark = rgb(0x7E3518), lateriteLight = rgb(0xD27A4E)
        static let bamboo = rgb(0xD8B25A), bambooDark = rgb(0x9C7628)
        static let fabrics = [rgb(0xE8336B), rgb(0xF59E1B), rgb(0x2DB3A0), rgb(0x7A4CC2), rgb(0x2F7FE0), rgb(0xE5D21E)]
        static let night = rgb(0x1A0F2E)
    }

    private typealias G = Goa

    private static func gpath(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) })
        p.closeSubpath()
        return p
    }

    private static func gline(_ c: CGContext, _ a: CGPoint, _ b: CGPoint, control: CGPoint? = nil, _ color: NSColor, _ width: CGFloat) {
        c.move(to: a)
        if let control { c.addQuadCurve(to: b, control: control) } else { c.addLine(to: b) }
        c.setStrokeColor(color.cgColor); c.setLineWidth(width); c.setLineCap(.round); c.strokePath()
    }

    private static func glabel(_ c: CGContext, _ text: String, at p: CGPoint, size: CGFloat, color: NSColor = .white) {
        let font = NSFont(name: "Impact", size: size) ?? NSFont.boldSystemFont(ofSize: size)
        let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let w = s.size().width
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
        s.draw(at: CGPoint(x: p.x - w / 2, y: p.y))
        NSGraphicsContext.restoreGraphicsState()
    }

    /// A neon line: a soft wide glow under a bright thin core.
    private static func glow(_ c: CGContext, _ path: CGPath, _ col: NSColor, _ w: CGFloat) {
        c.setLineCap(.round); c.setLineJoin(.round)
        c.addPath(path); c.setStrokeColor(col.withAlphaComponent(0.25).cgColor); c.setLineWidth(w * 4); c.strokePath()
        c.addPath(path); c.setStrokeColor(col.cgColor); c.setLineWidth(w); c.strokePath()
        c.addPath(path); c.setStrokeColor(NSColor.white.withAlphaComponent(0.6).cgColor); c.setLineWidth(max(1, w * 0.3)); c.strokePath()
    }

    // MARK: - Beach

    static let goaSandFloorSize = CGSize(width: 1920, height: 600)

    /// The beach (0 day, 1 night, 2 dawn): a wavy edge at the top, footprints, shells and a strip of wet sand.
    static func goaSandFloor(_ kind: Int) -> SKTexture {
        texture("goa-sand-\(kind % 3)", goaSandFloorSize, scale: 1) { c in
            let base = [G.sand, G.rgb(0x6A5F8E), G.rgb(0xEDBF98)][kind % 3], dk = dark(base, 0.14)
            let p = CGMutablePath()
            p.move(to: .zero)
            for x in stride(from: CGFloat(0), through: 1920, by: 60) { p.addLine(to: CGPoint(x: x, y: 560 + 12 * sin(x / 110))) }
            p.addLine(to: CGPoint(x: 1920, y: 0))
            p.closeSubpath()
            inked(c, p, base)
            c.saveGState(); c.addPath(p); c.clip()
            // Wet sand along the waterline
            c.setFillColor(dark(base, 0.07).cgColor)
            c.fill(CGRect(x: 0, y: 515, width: 1920, height: 60))
            var rng = SplitMix64(seed: 11 + UInt64(kind))
            func r(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * CGFloat(rng.nextDouble()) }
            c.setFillColor(dk.cgColor)
            for _ in 0..<160 { c.fillEllipse(in: CGRect(x: r(0, 1920), y: r(10, 500), width: r(4, 9), height: r(3, 6))) }
            for _ in 0..<30 {
                let x = r(40, 1880), y = r(30, 480)
                for k in 0..<3 { c.fillEllipse(in: CGRect(x: x + CGFloat(k) * 22, y: y + CGFloat(k % 2) * 14, width: 10, height: 17)) }
            }
            for i in 0..<16 {
                let x = r(40, 1880), y = r(20, 480)
                inked(c, ellipse(x, y, 12, 9), [G.rgb(0xFFF3E0), G.rgb(0xFFC9B8), G.rgb(0xF7E1A8)][i % 3], line: 3)
                gline(c, CGPoint(x: x - 6, y: y - 4), CGPoint(x: x, y: y + 6), dk, 2)
                gline(c, CGPoint(x: x + 6, y: y - 4), CGPoint(x: x, y: y + 6), dk, 2)
            }
            c.restoreGState()
        }
    }

    static let goaPalmSize = CGSize(width: 520, height: 860)

    /// A coconut palm leaning to one side (three shapes).
    static func goaPalm(_ kind: Int) -> SKTexture {
        texture("goa-palm-\(kind % 3)", goaPalmSize, scale: 1) { c in
            let bend: CGFloat = [80, -70, 130][kind % 3]
            let p0 = CGPoint(x: 260, y: 0), p1 = CGPoint(x: 260 + bend * 0.1, y: 380), p2 = CGPoint(x: 260 + bend, y: 660)
            func at(_ u: CGFloat) -> CGPoint {
                let a = (1 - u) * (1 - u), b = 2 * (1 - u) * u, d = u * u
                return CGPoint(x: a * p0.x + b * p1.x + d * p2.x, y: a * p0.y + b * p1.y + d * p2.y)
            }
            let trunk = CGMutablePath()
            let n = 24
            for i in 0...n { let u = CGFloat(i) / CGFloat(n), q = at(u), w = 30 - 14 * u; i == 0 ? trunk.move(to: CGPoint(x: q.x - w, y: q.y)) : trunk.addLine(to: CGPoint(x: q.x - w, y: q.y)) }
            for i in stride(from: n, through: 0, by: -1) { let u = CGFloat(i) / CGFloat(n), q = at(u), w = 30 - 14 * u; trunk.addLine(to: CGPoint(x: q.x + w, y: q.y)) }
            trunk.closeSubpath()
            inked(c, trunk, G.trunk)
            for i in 1..<16 {
                let u = CGFloat(i) / 16, q = at(u), w = 30 - 14 * u
                gline(c, CGPoint(x: q.x - w + 2, y: q.y), CGPoint(x: q.x + w - 2, y: q.y - 6), control: CGPoint(x: q.x, y: q.y + 8), G.trunkDark, 4)
            }
            // Fronds: drooping leaves all round the crown, with a midrib and leaflet strokes
            let top = p2
            let angles: [CGFloat] = [-0.14, 0.05, 0.25, 0.42, 0.58, 0.75, 0.95, 1.14]
            for (i, k) in angles.enumerated() {
                let a = k * .pi, len: CGFloat = i % 2 == 0 ? 250 : 215
                let tip = CGPoint(x: top.x + cos(a) * len, y: top.y + sin(a) * len * 0.45 - 70 * abs(cos(a)) - 20)
                let mid = CGPoint(x: (top.x + tip.x) / 2, y: (top.y + tip.y) / 2 + 60)
                let nx = -(tip.y - top.y), ny = tip.x - top.x, nl = max(1, hypot(nx, ny))
                let w: CGFloat = 34
                let leaf = CGMutablePath()
                leaf.move(to: top)
                leaf.addQuadCurve(to: tip, control: CGPoint(x: mid.x + nx / nl * w, y: mid.y + ny / nl * w))
                leaf.addQuadCurve(to: top, control: CGPoint(x: mid.x - nx / nl * w, y: mid.y - ny / nl * w))
                inked(c, leaf, i % 2 == 0 ? G.frond : lite(G.frond, 0.12), line: 5)
                gline(c, top, tip, control: mid, G.frondDark, 4)
                for s in 1..<6 {
                    let u = CGFloat(s) / 6
                    let q = CGPoint(x: (1 - u) * (1 - u) * top.x + 2 * (1 - u) * u * mid.x + u * u * tip.x, y: (1 - u) * (1 - u) * top.y + 2 * (1 - u) * u * mid.y + u * u * tip.y)
                    let l = (1 - u) * 26 + 6
                    gline(c, q, CGPoint(x: q.x + nx / nl * l, y: q.y + ny / nl * l - 8), G.frondDark, 2.5)
                    gline(c, q, CGPoint(x: q.x - nx / nl * l, y: q.y - ny / nl * l - 8), G.frondDark, 2.5)
                }
            }
            for (dx, dy) in [(-18, -16), (10, -22), (-2, -6)] as [(CGFloat, CGFloat)] {
                inked(c, ellipse(top.x + dx, top.y + dy, 16, 15), G.rgb(0x6B4A22), line: 4)
            }
        }
    }

    static let goaSpeakerStackSize = CGSize(width: 300, height: 560)

    /// A Goa-style stack: three bass bins and a horn top, neon tape on the edges.
    static func goaSpeakerStack() -> SKTexture {
        texture("goa-stack", goaSpeakerStackSize, scale: 1) { c in
            let box = G.rgb(0x22202A)
            for i in 0..<3 {
                let y = CGFloat(i) * 150
                inked(c, CGPath(roundedRect: CGRect(x: 14, y: y + 4, width: 272, height: 142), cornerWidth: 10, cornerHeight: 10, transform: nil), box)
                for x in [CGFloat(84), 216] {
                    inked(c, ellipse(x, y + 75, 56, 56), G.rgb(0x3A3846), line: 5)
                    inked(c, ellipse(x, y + 75, 38, 38), G.rgb(0x55525F), line: 4)
                    inked(c, ellipse(x, y + 75, 13, 13), G.rgb(0x15141A), line: 3)
                }
                c.setFillColor(G.neon[i * 2 % 6].cgColor)
                c.fill(CGRect(x: 18, y: y + 136, width: 264, height: 6))
            }
            inked(c, CGPath(roundedRect: CGRect(x: 30, y: 454, width: 240, height: 100), cornerWidth: 10, cornerHeight: 10, transform: nil), box)
            for x in [CGFloat(90), 210] { inked(c, gpath([(x - 46, 470), (x + 46, 470), (x + 30, 540), (x - 30, 540)]), G.rgb(0x4A4756), line: 4) }
            c.setFillColor(G.neon[2].cgColor); c.fill(CGRect(x: 34, y: 456, width: 232, height: 5))
        }
    }

    static let goaBoothSize = CGSize(width: 640, height: 430)
    /// Where the DJ's table top is, from the booth's bottom.
    static let goaBoothTable: CGFloat = 150

    /// A bamboo DJ booth with a palm-leaf roof and a tie-dye cloth over the table; `sign` on the roof.
    static func goaBambooBooth(_ sign: String) -> SKTexture {
        texture("goa-booth-\(sign)", goaBoothSize, scale: 1) { c in
            // Poles with nodes
            for x in [CGFloat(40), 600] {
                inked(c, CGPath(roundedRect: CGRect(x: x - 16, y: 0, width: 32, height: 350), cornerWidth: 12, cornerHeight: 12, transform: nil), G.bamboo, line: 5)
                for y in stride(from: CGFloat(60), to: 340, by: 70) { gline(c, CGPoint(x: x - 14, y: y), CGPoint(x: x + 14, y: y), G.bambooDark, 4) }
            }
            // Thatched roof
            inked(c, gpath([(0, 330), (640, 330), (590, 400), (50, 400)]), G.rgb(0xC9A45A))
            for x in stride(from: CGFloat(20), to: 640, by: 26) { gline(c, CGPoint(x: x, y: 334), CGPoint(x: x + 14, y: 396), G.rgb(0x8E6E2E), 3) }
            // The name board (left empty for the DJ's own sign on top, see `GoaScene.boothSign`).
            if !sign.isEmpty {
                inked(c, CGPath(roundedRect: CGRect(x: 170, y: 368, width: 300, height: 58), cornerWidth: 10, cornerHeight: 10, transform: nil), G.night, line: 5)
                glabel(c, sign, at: CGPoint(x: 320, y: 376), size: 40, color: G.neon[3])
            }
            // The table, with a tie-dye spiral cloth
            let cloth = CGPath(roundedRect: CGRect(x: 60, y: 0, width: 520, height: goaBoothTable), cornerWidth: 8, cornerHeight: 8, transform: nil)
            inked(c, cloth, G.fabrics[3])
            c.saveGState(); c.addPath(cloth); c.clip()
            let m = CGPoint(x: 320, y: 70)
            for k in 0..<5 {
                let s = CGMutablePath()
                for i in 0...80 {
                    let t = CGFloat(i) / 80 * 4 * .pi, r = 8 + t * 22
                    let p = CGPoint(x: m.x + cos(t + CGFloat(k) * 1.256) * r, y: m.y + sin(t + CGFloat(k) * 1.256) * r * 0.7)
                    i == 0 ? s.move(to: p) : s.addLine(to: p)
                }
                c.addPath(s); c.setStrokeColor(G.fabrics[k].cgColor); c.setLineWidth(14); c.strokePath()
            }
            c.restoreGState()
            c.addPath(cloth); c.setStrokeColor(ink.cgColor); c.setLineWidth(6); c.strokePath()
            // Decks on top
            for x in [CGFloat(200), 440] { inked(c, CGPath(roundedRect: CGRect(x: x - 70, y: goaBoothTable - 4, width: 140, height: 22), cornerWidth: 6, cornerHeight: 6, transform: nil), G.rgb(0x2E2C38), line: 4) }
        }
    }

    // MARK: - UV

    static let goaMandalaSize = CGSize(width: 520, height: 520)

    /// Fluorescent string art in the UV light: threads stretched between rings of nails, petals and an eye.
    static func goaMandala(_ kind: Int) -> SKTexture {
        texture("goa-goaMandala-\(kind % 4)", goaMandalaSize, scale: 1) { c in
            let m = CGPoint(x: 260, y: 260), n = [12, 16, 9, 20][kind % 4]
            let cols = (0..<6).map { G.neon[($0 + kind) % 6] }
            func pt(_ r: CGFloat, _ i: Int, _ off: CGFloat = 0) -> CGPoint {
                let a = CGFloat(i) / CGFloat(n) * 2 * .pi + off
                return CGPoint(x: m.x + cos(a) * r, y: m.y + sin(a) * r)
            }
            let rings: [(CGFloat, CGFloat, Int)] = [(240, 150, 3), (150, 75, 2), (240, 240, n / 3)]
            for (j, ring) in rings.enumerated() {
                let p = CGMutablePath()
                for i in 0..<n { p.move(to: pt(ring.0, i)); p.addLine(to: pt(ring.1, i + ring.2, .pi / CGFloat(n))) }
                glow(c, p, cols[j], 3)
            }
            let petals = CGMutablePath()
            for i in 0..<n { petals.move(to: pt(105, i)); petals.addQuadCurve(to: pt(105, i + 1), control: pt(185, i, .pi / CGFloat(n))) }
            glow(c, petals, cols[3], 4)
            let rim = CGMutablePath(); rim.addEllipse(in: CGRect(x: m.x - 248, y: m.y - 248, width: 496, height: 496))
            glow(c, rim, cols[4], 4)
            c.setFillColor(cols[5].cgColor); c.fillEllipse(in: CGRect(x: m.x - 40, y: m.y - 40, width: 80, height: 80))
            c.setFillColor(cols[1].cgColor); c.fillEllipse(in: CGRect(x: m.x - 24, y: m.y - 24, width: 48, height: 48))
            c.setFillColor(NSColor.black.cgColor); c.fillEllipse(in: CGRect(x: m.x - 11, y: m.y - 11, width: 22, height: 22))
        }
    }

    static let goaTapestrySize = CGSize(width: 360, height: 500)

    /// A black cloth on a bamboo rod painted in UV colors (0 mushroom, 1 spiral, 2 alien, 3 sun face), fringed.
    static func goaTapestry(_ kind: Int) -> SKTexture {
        texture("goa-goaTapestry-\(kind % 4)", goaTapestrySize, scale: 1) { c in
            let cloth = gpath([(20, 40), (340, 40), (340, 470), (20, 470)])
            inked(c, cloth, G.night)
            for x in stride(from: CGFloat(28), to: 336, by: 16) { gline(c, CGPoint(x: x, y: 40), CGPoint(x: x + 2, y: 10), G.neon[Int(x) / 16 % 6], 3) }
            inked(c, CGPath(roundedRect: CGRect(x: 0, y: 462, width: 360, height: 22), cornerWidth: 10, cornerHeight: 10, transform: nil), G.bamboo, line: 4)
            gline(c, CGPoint(x: 60, y: 484), CGPoint(x: 180, y: 500), G.bambooDark, 3)
            gline(c, CGPoint(x: 300, y: 484), CGPoint(x: 180, y: 500), G.bambooDark, 3)
            let m = CGPoint(x: 180, y: 260), k = kind % 4
            let border = CGMutablePath(); border.addRect(CGRect(x: 40, y: 60, width: 280, height: 390))
            glow(c, border, G.neon[(k + 2) % 6], 3)
            switch k {
            case 0: // mushroom
                let cap = CGMutablePath()
                cap.move(to: CGPoint(x: 60, y: 260)); cap.addQuadCurve(to: CGPoint(x: 300, y: 260), control: CGPoint(x: 180, y: 470)); cap.closeSubpath()
                glow(c, cap, G.neon[0], 5)
                let stem = gpath([(145, 260), (215, 260), (225, 110), (135, 110)])
                glow(c, stem, G.neon[3], 5)
                for (x, y) in [(120, 300), (180, 350), (240, 300), (180, 290)] as [(CGFloat, CGFloat)] {
                    let d = CGMutablePath(); d.addEllipse(in: CGRect(x: x - 14, y: y - 12, width: 28, height: 24)); glow(c, d, G.neon[2], 4)
                }
            case 1: // spiral
                let s = CGMutablePath()
                for i in 0...160 {
                    let t = CGFloat(i) / 160 * 6 * .pi, r = 6 + t * 7
                    let p = CGPoint(x: m.x + cos(t) * r, y: m.y + sin(t) * r)
                    i == 0 ? s.move(to: p) : s.addLine(to: p)
                }
                glow(c, s, G.neon[1], 5)
            case 2: // alien
                let head = CGMutablePath()
                head.move(to: CGPoint(x: 180, y: 130)); head.addQuadCurve(to: CGPoint(x: 70, y: 320), control: CGPoint(x: 70, y: 180))
                head.addQuadCurve(to: CGPoint(x: 290, y: 320), control: CGPoint(x: 180, y: 440)); head.addQuadCurve(to: CGPoint(x: 180, y: 130), control: CGPoint(x: 290, y: 180))
                glow(c, head, G.neon[1], 5)
                for s: CGFloat in [-1, 1] {
                    let e = CGMutablePath()
                    e.move(to: CGPoint(x: 180 + s * 20, y: 260)); e.addQuadCurve(to: CGPoint(x: 180 + s * 90, y: 300), control: CGPoint(x: 180 + s * 50, y: 230))
                    e.addQuadCurve(to: CGPoint(x: 180 + s * 20, y: 260), control: CGPoint(x: 180 + s * 70, y: 330))
                    c.addPath(e); c.setFillColor(G.neon[5].cgColor); c.fillPath()
                }
            default: // sun face
                let disc = CGMutablePath(); disc.addEllipse(in: CGRect(x: m.x - 80, y: m.y - 80, width: 160, height: 160))
                glow(c, disc, G.neon[4], 5)
                let rays = CGMutablePath()
                for i in 0..<16 {
                    let a = CGFloat(i) / 16 * 2 * .pi
                    rays.move(to: CGPoint(x: m.x + cos(a) * 100, y: m.y + sin(a) * 100)); rays.addLine(to: CGPoint(x: m.x + cos(a) * (i % 2 == 0 ? 150 : 125), y: m.y + sin(a) * (i % 2 == 0 ? 150 : 125)))
                }
                glow(c, rays, G.neon[3], 4)
                let face = CGMutablePath()
                face.addEllipse(in: CGRect(x: m.x - 40, y: m.y + 10, width: 22, height: 22)); face.addEllipse(in: CGRect(x: m.x + 18, y: m.y + 10, width: 22, height: 22))
                face.move(to: CGPoint(x: m.x - 40, y: m.y - 30)); face.addQuadCurve(to: CGPoint(x: m.x + 40, y: m.y - 30), control: CGPoint(x: m.x, y: m.y - 70))
                glow(c, face, G.neon[0], 4)
            }
        }
    }

    static let goaParachuteSize = CGSize(width: 1700, height: 300)

    /// A goaParachute stretched over the dance floor: colored panels with scalloped edges and the lines down to the poles.
    static func goaParachute() -> SKTexture {
        texture("goa-goaParachute", goaParachuteSize, scale: 1) { c in
            let n = 10, w = goaParachuteSize.width / CGFloat(n)
            for i in 0..<n {
                let x = CGFloat(i) * w
                let p = CGMutablePath()
                p.move(to: CGPoint(x: x, y: 300)); p.addLine(to: CGPoint(x: x + w, y: 300)); p.addLine(to: CGPoint(x: x + w, y: 170))
                p.addQuadCurve(to: CGPoint(x: x, y: 170), control: CGPoint(x: x + w / 2, y: 40)); p.closeSubpath()
                inked(c, p, G.fabrics[i % G.fabrics.count], line: 5)
                gline(c, CGPoint(x: x + w / 2, y: 290), CGPoint(x: x + w / 2, y: 120), lite(G.fabrics[i % G.fabrics.count], 0.3), 4)
            }
        }
    }

    // MARK: - Market

    static let goaStallSize = CGSize(width: 440, height: 420)

    /// A market stall's back: poles, a striped awning and sarongs and scarves hanging behind the seller.
    static func goaStallBack(_ kind: Int) -> SKTexture {
        texture("goa-stall-\(kind % 4)", goaStallSize, scale: 1) { c in
            let a = G.fabrics[kind % 6], b = G.fabrics[(kind + 2) % 6]
            for x in [CGFloat(30), 410] { inked(c, CGPath(rect: CGRect(x: x - 9, y: 0, width: 18, height: 330), transform: nil), G.rgb(0x8A5A32), line: 4) }
            // Hanging cloths on a line
            gline(c, CGPoint(x: 30, y: 300), CGPoint(x: 410, y: 300), control: CGPoint(x: 220, y: 280), G.rgb(0x5E3A1E), 4)
            for i in 0..<5 {
                let x = 50 + CGFloat(i) * 72, col = G.fabrics[(i + kind) % 6]
                let cl = gpath([(x, 296), (x + 62, 292), (x + 58, 140 + CGFloat(i % 2) * 30), (x + 4, 150 + CGFloat(i % 2) * 30)])
                inked(c, cl, col, line: 4)
                c.saveGState(); c.addPath(cl); c.clip()
                c.setFillColor(lite(col, 0.4).cgColor)
                for y in stride(from: CGFloat(150), to: 300, by: 28) { c.fillEllipse(in: CGRect(x: x + 18 + CGFloat(Int(y) % 3) * 6, y: y, width: 18, height: 14)) }
                c.restoreGState()
            }
            // Awning
            let aw = gpath([(0, 320), (440, 320), (420, 410), (20, 410)])
            inked(c, aw, a)
            c.saveGState(); c.addPath(aw); c.clip()
            c.setFillColor(b.cgColor)
            for x in stride(from: CGFloat(0), to: 440, by: 60) { c.fill(CGRect(x: x, y: 320, width: 30, height: 90)) }
            c.restoreGState()
            c.addPath(aw); c.setStrokeColor(ink.cgColor); c.setLineWidth(6); c.strokePath()
            for x in stride(from: CGFloat(10), to: 440, by: 40) { inked(c, ellipse(x + 10, 318, 14, 12), x.truncatingRemainder(dividingBy: 80) == 10 ? a : b, line: 4) }
        }
    }

    static let goaStallTableSize = CGSize(width: 440, height: 150)

    /// The stall's table with its goods (0 spice cones, 1 folded scarves, 2 brass lamps, 3 jewellery and bags).
    static func goaStallTable(_ kind: Int) -> SKTexture {
        texture("goa-table-\(kind % 4)", goaStallTableSize, scale: 1) { c in
            inked(c, CGPath(rect: CGRect(x: 10, y: 0, width: 420, height: 92), transform: nil), G.rgb(0x9C6A3A))
            for x in stride(from: CGFloat(40), to: 420, by: 60) { gline(c, CGPoint(x: x, y: 6), CGPoint(x: x, y: 86), G.rgb(0x6E4826), 3) }
            inked(c, CGPath(rect: CGRect(x: 0, y: 84, width: 440, height: 14), transform: nil), G.rgb(0xB98552), line: 4)
            switch kind % 4 {
            case 0:
                let spice = [G.rgb(0xE63B1F), G.rgb(0xF5B21B), G.rgb(0x2E9E4F), G.rgb(0x9A4A20), G.rgb(0xF27B1B), G.rgb(0xC0392B)]
                for i in 0..<6 {
                    let x = 50 + CGFloat(i) * 68
                    inked(c, ellipse(x, 102, 32, 8), G.rgb(0xD9C7A0), line: 3)
                    inked(c, gpath([(x - 28, 104), (x + 28, 104), (x, 146)]), spice[i], line: 4)
                }
            case 1:
                for i in 0..<5 {
                    for k in 0..<3 {
                        let x = 40 + CGFloat(i) * 80, y = 98 + CGFloat(k) * 14
                        inked(c, CGPath(roundedRect: CGRect(x: x, y: y, width: 66, height: 14), cornerWidth: 5, cornerHeight: 5, transform: nil), G.fabrics[(i + k) % 6], line: 3)
                    }
                }
            case 2:
                for i in 0..<5 {
                    let x = 60 + CGFloat(i) * 80, brass = G.rgb(0xD9A520)
                    inked(c, ellipse(x, 116, 26, 18), brass, line: 4)
                    inked(c, gpath([(x - 8, 132), (x + 8, 132), (x + 3, 148), (x - 3, 148)]), lite(brass, 0.2), line: 3)
                    gline(c, CGPoint(x: x + 24, y: 118), CGPoint(x: x + 40, y: 126), brass, 5)
                }
            default:
                for i in 0..<4 {
                    let x = 70 + CGFloat(i) * 100
                    inked(c, CGPath(roundedRect: CGRect(x: x - 30, y: 98, width: 60, height: 44), cornerWidth: 8, cornerHeight: 8, transform: nil), G.fabrics[(i + 3) % 6], line: 4)
                    gline(c, CGPoint(x: x - 18, y: 140), CGPoint(x: x + 18, y: 140), control: CGPoint(x: x, y: 164), G.rgb(0x5E3A1E), 3)
                    for k in 0..<5 { c.setFillColor(G.neon[(k + i) % 6].cgColor); c.fillEllipse(in: CGRect(x: x - 22 + CGFloat(k) * 10, y: 112, width: 7, height: 7)) }
                }
            }
        }
    }

    static let goaChaiSize = CGSize(width: 300, height: 340)

    /// A chai cart: a big kettle on a stove, glasses, a hand-painted sign.
    static func goaChaiStand() -> SKTexture {
        texture("goa-chai", goaChaiSize, scale: 1) { c in
            for x in [CGFloat(80), 220] { inked(c, ellipse(x, 30, 28, 28), G.rgb(0x3A3846), line: 5); inked(c, ellipse(x, 30, 9, 9), G.rgb(0xAAAAAA), line: 3) }
            inked(c, CGPath(roundedRect: CGRect(x: 20, y: 50, width: 260, height: 120), cornerWidth: 10, cornerHeight: 10, transform: nil), G.rgb(0x2F7FE0))
            for x in stride(from: CGFloat(40), to: 270, by: 46) { inked(c, ellipse(x, 110, 10, 10), G.rgb(0xF5B21B), line: 3) }
            inked(c, CGPath(rect: CGRect(x: 10, y: 166, width: 280, height: 14), transform: nil), G.rgb(0x9C6A3A), line: 4)
            // Kettle and glasses
            inked(c, gpath([(90, 180), (170, 180), (176, 250), (84, 250)]), G.rgb(0xC9CDD6))
            inked(c, ellipse(130, 254, 40, 10), G.rgb(0xAEB3BF), line: 4)
            gline(c, CGPoint(x: 174, y: 230), CGPoint(x: 214, y: 262), G.rgb(0xAEB3BF), 9)
            for x in [CGFloat(206), 236, 266] {
                inked(c, gpath([(x - 10, 180), (x + 10, 180), (x + 12, 212), (x - 12, 212)]), G.rgb(0xF2E6C9), line: 3)
                c.setFillColor(G.rgb(0xC48A4A).cgColor); c.fill(CGRect(x: x - 9, y: 184, width: 18, height: 18))
            }
            // Steam
            for k in 0..<3 { gline(c, CGPoint(x: 120 + CGFloat(k) * 14, y: 266), CGPoint(x: 116 + CGFloat(k) * 14, y: 320), control: CGPoint(x: 140 + CGFloat(k) * 14, y: 292), NSColor(white: 1, alpha: 0.85), 5) }
            inked(c, CGPath(roundedRect: CGRect(x: 30, y: 66, width: 150, height: 52), cornerWidth: 8, cornerHeight: 8, transform: nil), G.rgb(0xF5E04A), line: 4)
            glabel(c, "CHAI ₹20", at: CGPoint(x: 105, y: 72), size: 32, color: G.rgb(0xC0392B))
        }
    }

    // MARK: - Chapora

    static let goaFortSize = CGSize(width: 1400, height: 640)
    /// Height of the wall walk (where people stand) from the fort picture's bottom.
    static let goaFortWalk: CGFloat = 430

    /// Chapora Fort: a green hill with red laterite walls, battlements, a gate and a cannon pointing out to sea.
    static func goaChaporaFort() -> SKTexture {
        texture("goa-fort", goaFortSize, scale: 1) { c in
            let hill = gpath([(0, 0), (0, 150), (120, 230), (260, 300), (420, 330), (1000, 340), (1200, 300), (1400, 240), (1400, 0)])
            inked(c, hill, G.rgb(0x5E8A3A))
            c.saveGState(); c.addPath(hill); c.clip()
            c.setFillColor(G.rgb(0x4A7230).cgColor)
            for (x, y) in [(200, 200), (500, 260), (900, 230), (1200, 180), (700, 120), (350, 90), (1050, 80)] as [(CGFloat, CGFloat)] {
                c.fillEllipse(in: CGRect(x: x - 60, y: y - 25, width: 120, height: 50))
            }
            c.setFillColor(G.rgb(0xA0703E).cgColor)
            for (x, y) in [(150, 120), (620, 180), (1100, 140)] as [(CGFloat, CGFloat)] { c.fillEllipse(in: CGRect(x: x - 40, y: y - 14, width: 80, height: 28)) }
            c.restoreGState()
            // The wall with battlements
            let wall = CGMutablePath()
            wall.move(to: CGPoint(x: 300, y: 300))
            wall.addLine(to: CGPoint(x: 300, y: goaFortWalk))
            var x: CGFloat = 300
            while x < 1140 {
                wall.addLine(to: CGPoint(x: x, y: goaFortWalk + 46)); wall.addLine(to: CGPoint(x: x + 40, y: goaFortWalk + 46))
                wall.addLine(to: CGPoint(x: x + 40, y: goaFortWalk)); wall.addLine(to: CGPoint(x: x + 70, y: goaFortWalk))
                x += 70
            }
            wall.addLine(to: CGPoint(x: 1140, y: 300)); wall.closeSubpath()
            inked(c, wall, G.laterite)
            c.saveGState(); c.addPath(wall); c.clip()
            // Laterite blocks
            for (row, y) in stride(from: CGFloat(300), to: goaFortWalk, by: 28).enumerated() {
                gline(c, CGPoint(x: 300, y: y), CGPoint(x: 1140, y: y), G.lateriteDark, 3)
                for bx in stride(from: CGFloat(300 + (row % 2 == 0 ? 0 : 30)), to: 1140, by: 60) { gline(c, CGPoint(x: bx, y: y), CGPoint(x: bx, y: y + 28), G.lateriteDark, 3) }
            }
            c.setFillColor(G.lateriteLight.withAlphaComponent(0.5).cgColor)
            for (px, py) in [(400, 360), (640, 400), (900, 350), (1050, 410)] as [(CGFloat, CGFloat)] { c.fillEllipse(in: CGRect(x: px, y: py, width: 40, height: 14)) }
            c.restoreGState()
            // Gate
            let gate = CGMutablePath()
            gate.move(to: CGPoint(x: 660, y: 300)); gate.addLine(to: CGPoint(x: 660, y: 370)); gate.addQuadCurve(to: CGPoint(x: 760, y: 370), control: CGPoint(x: 710, y: 420))
            gate.addLine(to: CGPoint(x: 760, y: 300)); gate.closeSubpath()
            inked(c, gate, G.rgb(0x2A1A12))
            // Cannon on the left bastion, pointing out to sea
            inked(c, gpath([(250, goaFortWalk + 30), (330, goaFortWalk + 42), (330, goaFortWalk + 18)]), G.rgb(0x2E2C38), line: 4)
            inked(c, ellipse(320, goaFortWalk + 14, 16, 16), G.rgb(0x5E3A1E), line: 4)
        }
    }

    static let goaBoatSize = CGSize(width: 420, height: 220)

    /// A painted fishing boat with an outrigger and a little flag.
    static func goaFishingBoat(_ kind: Int) -> SKTexture {
        texture("goa-boat-\(kind % 3)", goaBoatSize, scale: 1) { c in
            let col = [G.fabrics[4], G.fabrics[0], G.fabrics[2]][kind % 3]
            gline(c, CGPoint(x: 120, y: 70), CGPoint(x: 160, y: 20), G.rgb(0x6E4826), 6)
            gline(c, CGPoint(x: 300, y: 70), CGPoint(x: 260, y: 20), G.rgb(0x6E4826), 6)
            inked(c, CGPath(roundedRect: CGRect(x: 100, y: 6, width: 220, height: 20), cornerWidth: 10, cornerHeight: 10, transform: nil), G.rgb(0x9C6A3A), line: 4)
            let hull = CGMutablePath()
            hull.move(to: CGPoint(x: 10, y: 120)); hull.addQuadCurve(to: CGPoint(x: 410, y: 120), control: CGPoint(x: 210, y: 0)); hull.closeSubpath()
            inked(c, hull, col)
            c.saveGState(); c.addPath(hull); c.clip()
            c.setFillColor(G.rgb(0xF5E04A).cgColor); c.fill(CGRect(x: 0, y: 96, width: 420, height: 12))
            c.setFillColor(lite(col, 0.4).cgColor); c.fill(CGRect(x: 0, y: 70, width: 420, height: 8))
            c.restoreGState()
            gline(c, CGPoint(x: 210, y: 118), CGPoint(x: 210, y: 214), G.rgb(0x5E3A1E), 6)
            inked(c, gpath([(212, 210), (262, 196), (212, 180)]), G.fabrics[(kind + 1) % 6], line: 4)
        }
    }

    // MARK: - Hilltop and sunrise

    static let goaHilltopSize = CGSize(width: 1000, height: 540)
    /// Height of the stage floor (where the DJ stands) from the picture's bottom.
    static let goaHilltopDeck: CGFloat = 140

    /// The Hilltop stage: a wooden platform with UV triangles on its skirt and a black back wall framed in neon.
    static func goaHilltopStage() -> SKTexture {
        texture("goa-hilltop", goaHilltopSize, scale: 1) { c in
            let back = CGPath(rect: CGRect(x: 80, y: goaHilltopDeck, width: 840, height: 380), transform: nil)
            inked(c, back, G.night)
            let frame = CGMutablePath()
            for i in 0..<14 {
                let x = 90 + CGFloat(i) * 60
                frame.move(to: CGPoint(x: x, y: 506)); frame.addLine(to: CGPoint(x: x + 30, y: 476)); frame.addLine(to: CGPoint(x: x + 60, y: 506))
            }
            glow(c, frame, G.neon[0], 4)
            for (s, x) in [(-1, CGFloat(110)), (1, 890)] as [(CGFloat, CGFloat)] {
                let side = CGMutablePath(); side.move(to: CGPoint(x: x, y: goaHilltopDeck + 20)); side.addLine(to: CGPoint(x: x, y: 460))
                glow(c, side, G.neon[s < 0 ? 2 : 1], 5)
            }
            inked(c, CGPath(roundedRect: CGRect(x: 360, y: 496, width: 280, height: 50), cornerWidth: 10, cornerHeight: 10, transform: nil), G.rgb(0x2E2C38), line: 5)
            glabel(c, "HILLTOP", at: CGPoint(x: 500, y: 501), size: 38, color: G.neon[3])
            // Platform and skirt
            inked(c, CGPath(rect: CGRect(x: 0, y: 0, width: 1000, height: goaHilltopDeck), transform: nil), G.rgb(0x5E3A1E))
            for x in stride(from: CGFloat(0), to: 1000, by: 50) { gline(c, CGPoint(x: x, y: goaHilltopDeck - 4), CGPoint(x: x, y: goaHilltopDeck - 22), G.rgb(0x3E2410), 3) }
            let tri = CGMutablePath()
            for i in 0..<10 {
                let x = CGFloat(i) * 100
                tri.move(to: CGPoint(x: x + 10, y: 16)); tri.addLine(to: CGPoint(x: x + 50, y: 100)); tri.addLine(to: CGPoint(x: x + 90, y: 16)); tri.closeSubpath()
            }
            glow(c, tri, G.neon[3], 4)
        }
    }

    static let goaEnfieldSize = CGSize(width: 340, height: 210)

    /// A classic single-cylinder motorbike parked on its stand, the way everybody gets to the party.
    static func goaEnfield() -> SKTexture {
        texture("goa-goaEnfield", goaEnfieldSize, scale: 1) { c in
            for x in [CGFloat(70), 270] {
                inked(c, ellipse(x, 56, 52, 52), G.rgb(0x22202A), line: 5)
                inked(c, ellipse(x, 56, 36, 36), G.rgb(0xC9CDD6), line: 3)
                for k in 0..<8 { let a = CGFloat(k) * .pi / 4; gline(c, CGPoint(x: x, y: 56), CGPoint(x: x + cos(a) * 34, y: 56 + sin(a) * 34), G.rgb(0x8A8D96), 2) }
                inked(c, ellipse(x, 56, 8, 8), G.rgb(0x8A8D96), line: 3)
            }
            gline(c, CGPoint(x: 70, y: 56), CGPoint(x: 160, y: 96), G.rgb(0x2E2C38), 10)
            gline(c, CGPoint(x: 270, y: 56), CGPoint(x: 244, y: 160), G.rgb(0xC9CDD6), 8)
            inked(c, CGPath(roundedRect: CGRect(x: 130, y: 64, width: 70, height: 60), cornerWidth: 12, cornerHeight: 12, transform: nil), G.rgb(0x6B6E78), line: 4)
            gline(c, CGPoint(x: 130, y: 70), CGPoint(x: 20, y: 60), G.rgb(0xC9CDD6), 9)
            inked(c, CGPath(roundedRect: CGRect(x: 170, y: 120, width: 90, height: 44), cornerWidth: 20, cornerHeight: 20, transform: nil), G.rgb(0x1E1C24))
            c.setFillColor(G.rgb(0xD9A520).cgColor); c.fill(CGRect(x: 180, y: 138, width: 70, height: 5))
            inked(c, CGPath(roundedRect: CGRect(x: 80, y: 120, width: 96, height: 22), cornerWidth: 10, cornerHeight: 10, transform: nil), G.rgb(0x5E3A1E), line: 4)
            gline(c, CGPoint(x: 236, y: 172), CGPoint(x: 286, y: 186), G.rgb(0x2E2C38), 7)
            inked(c, ellipse(276, 150, 14, 14), G.rgb(0xFFF3B0), line: 4)
            gline(c, CGPoint(x: 150, y: 10), CGPoint(x: 170, y: 64), G.rgb(0x5E5E66), 5)
        }
    }

    static let goaDjembeSize = CGSize(width: 120, height: 170)

    /// A goaDjembe: goblet-shaped wooden drum, rope tuning and a skin head.
    static func goaDjembe(_ kind: Int) -> SKTexture {
        texture("goa-goaDjembe-\(kind % 2)", goaDjembeSize, scale: 1) { c in
            let wood = [G.rgb(0x9A5A2A), G.rgb(0x6E3E1C)][kind % 2]
            inked(c, gpath([(30, 0), (90, 0), (74, 70), (108, 150), (12, 150), (46, 70)]), wood)
            for y in stride(from: CGFloat(80), to: 148, by: 12) { gline(c, CGPoint(x: 26 + (150 - y) * 0.15, y: y), CGPoint(x: 94 - (150 - y) * 0.15, y: y + 10), G.rgb(0xEADBB8), 3) }
            inked(c, ellipse(60, 154, 52, 13), G.rgb(0xF2E2C0), line: 5)
            c.setFillColor(G.fabrics[kind * 3 % 6].cgColor); c.fill(CGRect(x: 40, y: 20, width: 40, height: 10))
        }
    }

    static let goaMarigoldSize = CGSize(width: 44, height: 44)

    /// A goaMarigold blossom (orange or yellow), raining down on the drop.
    static func goaMarigold(_ kind: Int) -> SKTexture {
        texture("goa-goaMarigold-\(kind % 3)", goaMarigoldSize, scale: 1) { c in
            let col = [G.rgb(0xF57C00), G.rgb(0xFFC107), G.rgb(0xE8336B)][kind % 3]
            for i in 0..<10 {
                let a = CGFloat(i) / 10 * 2 * .pi
                c.setFillColor((i % 2 == 0 ? col : lite(col, 0.25)).cgColor)
                c.fillEllipse(in: CGRect(x: 22 + cos(a) * 11 - 8, y: 22 + sin(a) * 11 - 8, width: 16, height: 16))
            }
            c.setFillColor(dark(col, 0.25).cgColor); c.fillEllipse(in: CGRect(x: 15, y: 15, width: 14, height: 14))
        }
    }

    // MARK: - Hats

    /// Goa headgear for the tree folk (0 tie-dye headband, 1 goaMarigold wreath, 2 straw hat with a neon band, 3 crochet cap).
    static func goaHat(_ kind: Int) -> SKTexture {
        texture("goa-hat-\(kind % 4)", folkHatSize) { c in
            switch kind % 4 {
            case 0:
                let band = CGPath(roundedRect: CGRect(x: 28, y: 6, width: 114, height: 22), cornerWidth: 10, cornerHeight: 10, transform: nil)
                inked(c, band, G.fabrics[0], line: 4)
                c.saveGState(); c.addPath(band); c.clip()
                for (i, x) in stride(from: CGFloat(28), to: 142, by: 16).enumerated() { c.setFillColor(G.fabrics[i % 6].cgColor); c.fill(CGRect(x: x, y: 6, width: 8, height: 22)) }
                c.restoreGState()
                gline(c, CGPoint(x: 140, y: 16), CGPoint(x: 160, y: 0), G.fabrics[3], 6)
                gline(c, CGPoint(x: 140, y: 18), CGPoint(x: 166, y: 8), G.fabrics[1], 6)
            case 1:
                for i in 0..<8 {
                    let x = 22 + CGFloat(i) * 18, y = 20 + 9 * sin(CGFloat(i) / 7 * .pi)
                    inked(c, ellipse(x, y, 13, 12), i % 2 == 0 ? G.rgb(0xF57C00) : G.rgb(0xFFC107), line: 3)
                    c.setFillColor(G.rgb(0xB34700).cgColor); c.fillEllipse(in: CGRect(x: x - 4, y: y - 4, width: 8, height: 8))
                }
            case 2:
                inked(c, ellipse(85, 20, 84, 15), G.rgb(0xE3C07A))
                inked(c, gpath([(44, 22), (56, 78), (85, 86), (114, 78), (126, 22)]), G.rgb(0xEACB86))
                c.setFillColor(G.neon[0].cgColor); c.fill(CGRect(x: 46, y: 28, width: 78, height: 12))
            default:
                inked(c, CGPath(roundedRect: CGRect(x: 34, y: 6, width: 102, height: 70), cornerWidth: 48, cornerHeight: 42, transform: nil), G.fabrics[5])
                for (i, y) in [CGFloat(14), 30, 46].enumerated() {
                    c.setFillColor([G.fabrics[0], G.fabrics[2], G.fabrics[3]][i].cgColor)
                    c.fill(CGRect(x: 40 + CGFloat(i) * 4, y: y, width: 90 - CGFloat(i) * 8, height: 9))
                }
            }
        }
    }
}
