import AppKit
import SpriteKit

/// Art for the Baumhaus act: a village of tree houses in a big friendly forest, its people (who wear crew
/// faces), rope bridges, swings, a zip line, a waterfall lagoon and a party deck up in the treetops.
extension ComicArt {
    enum Forest {
        static func rgb(_ hex: Int) -> NSColor {
            NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
        static let bark = rgb(0x7A4E2D), barkDark = rgb(0x4E2F1A), barkLight = rgb(0xA0703F)
        static let plank = rgb(0xC98F4E), plankDark = rgb(0x9A6532), rope = rgb(0xE3C27A)
        static let leaf = rgb(0x3E9B3A), leafDark = rgb(0x26702A), leafLight = rgb(0x79C64A), moss = rgb(0x9CCB4F)
        static let roofs: [NSColor] = [rgb(0xE2533B), rgb(0x3A7BD5), rgb(0xF2B630), rgb(0x9B59B6)]
        static let shirts: [NSColor] = [rgb(0xE2533B), rgb(0x3A7BD5), rgb(0xF2B630), rgb(0x2FA36B), rgb(0xFF8FB8), rgb(0x8A5BD1), rgb(0xFF9A3C)]
        static let pants: [NSColor] = [rgb(0x31405C), rgb(0x6B4E2E), rgb(0x2F6F4F), rgb(0x4A4A7A)]
        static let hair: [NSColor] = [rgb(0x2B1B10), rgb(0x6B3E1E), rgb(0xD9A441), rgb(0xB5482A), rgb(0x1A1A1A)]
        static let water = rgb(0x5EC8F0), waterDark = rgb(0x2E8FC8), foam = rgb(0xF4FBFF)
        static let rock = rgb(0x8C8F99), rockDark = rgb(0x5E616B)
    }

    private typealias F = Forest

    private static func fpath(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) })
        p.closeSubpath()
        return p
    }

    private static func fline(_ c: CGContext, _ a: CGPoint, _ b: CGPoint, control: CGPoint? = nil, _ color: NSColor, _ width: CGFloat) {
        c.move(to: a)
        if let control { c.addQuadCurve(to: b, control: control) } else { c.addLine(to: b) }
        c.setStrokeColor(color.cgColor); c.setLineWidth(width); c.setLineCap(.round); c.strokePath()
    }

    /// An inked rope (dark outline, light core).
    private static func fRope(_ c: CGContext, _ a: CGPoint, _ b: CGPoint, sag: CGFloat = 0, width: CGFloat = 6) {
        let ctl = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 - sag)
        fline(c, a, b, control: ctl, ink, width + 5)
        fline(c, a, b, control: ctl, F.rope, width)
    }

    // MARK: - Backdrops

    static let forestBackSize = CGSize(width: 1920, height: 760)

    /// Rows of rounded far-away trees (0 day, 1 night, 2 sunset).
    static func forestBack(_ kind: Int) -> SKTexture {
        texture("forest-back-\(kind)", forestBackSize, scale: 1) { c in
            let tones: [[NSColor]] = [
                [F.rgb(0x8CC9A0), F.rgb(0x5FAE73), F.rgb(0x3F8F52)],
                [F.rgb(0x1E2F55), F.rgb(0x172747), F.rgb(0x101C36)],
                [F.rgb(0xC98A9A), F.rgb(0x9A5F7E), F.rgb(0x6B3F66)],
                [F.rgb(0x8A3A22), F.rgb(0x5E2418), F.rgb(0x3A1610)],
                [F.rgb(0x4F6B66), F.rgb(0x3A524F), F.rgb(0x263A38)],
            ]
            for (row, color) in tones[kind % 5].enumerated() {
                let base = CGFloat(260 - row * 90), h = CGFloat(360 - row * 60)
                var x: CGFloat = CGFloat(row * 47) - 120
                var i = 0
                c.setFillColor(color.cgColor)
                while x < 2040 {
                    let w = CGFloat(150 + (i * 37 + row * 13) % 90), top = base + h * CGFloat(0.75 + 0.25 * sin(Double(i) * 1.7 + Double(row)))
                    c.fill(CGRect(x: x + w / 2 - 12, y: 0, width: 24, height: base + 40))
                    c.fillEllipse(in: CGRect(x: x, y: top - w * 0.9, width: w, height: w * 1.05))
                    c.fillEllipse(in: CGRect(x: x + w * 0.15, y: top - w * 1.5, width: w * 0.7, height: w * 0.9))
                    c.fill(CGRect(x: x, y: 0, width: w, height: top - w * 0.6))
                    x += w * 0.72
                    i += 1
                }
            }
        }
    }

    static let forestFloorSize = CGSize(width: 1920, height: 420)

    /// Grass with a dirt path, little flowers and pebbles (0 day, 1 night, 2 canopy deck = planks).
    static func forestFloor(_ kind: Int) -> SKTexture {
        texture("forest-floor-\(kind)", forestFloorSize, scale: 1) { c in
            if kind == 2 {
                // The party deck up in the canopy: wide planks, nails, a railing post here and there.
                for i in 0..<7 {
                    let y = CGFloat(i) * 52
                    inked(c, CGPath(rect: CGRect(x: -10, y: y, width: 1940, height: 52), transform: nil), i % 2 == 0 ? F.plank : lite(F.plank, 0.1), line: 4)
                    for x in stride(from: CGFloat((i * 173) % 240), to: 1920, by: 240) {
                        fline(c, CGPoint(x: x, y: y + 4), CGPoint(x: x, y: y + 48), F.plankDark, 4)
                        c.setFillColor(F.barkDark.cgColor)
                        c.fillEllipse(in: CGRect(x: x + 8, y: y + 20, width: 7, height: 7))
                    }
                }
                inked(c, CGPath(rect: CGRect(x: -10, y: 364, width: 1940, height: 26), transform: nil), F.plankDark, line: 5)
                return
            }
            let night = kind == 1
            let grass = night ? F.rgb(0x2E5A3A) : F.rgb(0x6CC04A), dark = night ? F.rgb(0x22452D) : F.rgb(0x4FA23A)
            let top = CGMutablePath()
            top.move(to: CGPoint(x: -10, y: 0))
            top.addLine(to: CGPoint(x: -10, y: 330))
            for i in 0...20 { top.addQuadCurve(to: CGPoint(x: CGFloat(i) * 100, y: 330 + (i % 2 == 0 ? 0 : 6)), control: CGPoint(x: CGFloat(i) * 100 - 50, y: 352)) }
            top.addLine(to: CGPoint(x: 1930, y: 0))
            top.closeSubpath()
            inked(c, top, grass)
            // The path winding to the back
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 700, y: -10))
            path.addCurve(to: CGPoint(x: 940, y: 330), control1: CGPoint(x: 820, y: 140), control2: CGPoint(x: 1060, y: 230))
            path.addLine(to: CGPoint(x: 1010, y: 330))
            path.addCurve(to: CGPoint(x: 1240, y: -10), control1: CGPoint(x: 1150, y: 230), control2: CGPoint(x: 1050, y: 140))
            path.closeSubpath()
            inked(c, path, night ? F.rgb(0x5A4A3A) : F.rgb(0xD9B27A), line: 4)
            var seed: UInt32 = 7
            func rnd() -> CGFloat { seed = seed &* 1_664_525 &+ 1_013_904_223; return CGFloat(seed >> 8) / CGFloat(1 << 24) }
            for _ in 0..<160 {
                let x = rnd() * 1920, y = rnd() * 320
                fline(c, CGPoint(x: x, y: y), CGPoint(x: x + 6, y: y + 18), dark, 4)
                fline(c, CGPoint(x: x + 10, y: y), CGPoint(x: x + 8, y: y + 14), dark, 4)
            }
            let petals = night ? [F.rgb(0x9FB3E8), F.rgb(0xE8E0A0)] : [F.rgb(0xFFFFFF), F.rgb(0xFFD53D), F.rgb(0xFF8FB8), F.rgb(0x9DB7F5)]
            for i in 0..<46 {
                let x = rnd() * 1920, y = rnd() * 310
                if x > 690 && x < 1250 && y < 200 { continue }
                c.setFillColor(petals[i % petals.count].cgColor)
                for k in 0..<5 {
                    let a = CGFloat(k) / 5 * 2 * .pi
                    c.fillEllipse(in: CGRect(x: x + cos(a) * 7 - 6, y: y + sin(a) * 7 - 6, width: 12, height: 12))
                }
                c.setFillColor(F.rgb(0xF2B630).cgColor)
                c.fillEllipse(in: CGRect(x: x - 4, y: y - 4, width: 8, height: 8))
            }
        }
    }

    // MARK: - Trees and houses

    static let bigTreeSize = CGSize(width: 620, height: 1080)

    /// A huge tree, anchored at the trunk's foot (trunk centre at x 310). 0 oak, 1 birch-ish, 2 night.
    static func bigTree(_ kind: Int) -> SKTexture {
        texture("forest-bigtree-\(kind)", bigTreeSize) { c in
            let bark = kind == 1 ? F.rgb(0xB98B5E) : (kind == 2 ? F.rgb(0x3E2B22) : F.bark)
            let trunk = CGMutablePath()
            trunk.move(to: CGPoint(x: 170, y: 0))
            trunk.addQuadCurve(to: CGPoint(x: 250, y: 120), control: CGPoint(x: 250, y: 30))
            trunk.addLine(to: CGPoint(x: 262, y: 760))
            trunk.addLine(to: CGPoint(x: 358, y: 760))
            trunk.addLine(to: CGPoint(x: 370, y: 120))
            trunk.addQuadCurve(to: CGPoint(x: 460, y: 0), control: CGPoint(x: 372, y: 30))
            trunk.closeSubpath()
            inked(c, trunk, bark)
            // Two branches
            for (a, b) in [(CGPoint(x: 280, y: 620), CGPoint(x: 90, y: 800)), (CGPoint(x: 340, y: 560), CGPoint(x: 540, y: 760))] {
                fline(c, a, b, control: CGPoint(x: (a.x + b.x) / 2, y: a.y + 40), ink, 52)
                fline(c, a, b, control: CGPoint(x: (a.x + b.x) / 2, y: a.y + 40), bark, 40)
            }
            for i in 0..<9 {
                let y = CGFloat(60 + i * 75)
                fline(c, CGPoint(x: 280 + CGFloat(i % 3) * 18, y: y), CGPoint(x: 290 + CGFloat(i % 3) * 18, y: y + 40), dark(bark, 0.35), 5)
            }
            let leaves = kind == 2 ? F.rgb(0x1F4A33) : (kind == 1 ? F.rgb(0x8BC34A) : F.leaf)
            let blobs: [CGPath] = [ellipse(310, 900, 240, 150), ellipse(130, 820, 130, 110), ellipse(490, 820, 130, 110),
                                   ellipse(220, 990, 140, 90), ellipse(420, 990, 140, 90), ellipse(310, 760, 160, 80)]
            blob(c, blobs, leaves)
            c.setFillColor(lite(leaves, 0.25).cgColor)
            for (x, y, r) in [(230.0, 960.0, 46.0), (400.0, 930.0, 38.0), (110.0, 850.0, 32.0), (500.0, 860.0, 30.0)] {
                c.fillEllipse(in: CGRect(x: x - r, y: y - r * 0.7, width: r * 2, height: r * 1.4))
            }
            if kind != 2 {
                c.setFillColor(F.rgb(0xE2412F).cgColor)
                for (x, y) in [(180.0, 880.0), (380.0, 990.0), (470.0, 820.0), (260.0, 790.0), (90.0, 790.0)] {
                    c.fillEllipse(in: CGRect(x: x - 10, y: y - 10, width: 20, height: 20))
                }
            }
        }
    }

    static let treehouseSize = CGSize(width: 440, height: 380)
    /// Height of the deck the people stand on, from the texture's bottom.
    static let treehouseDeck: CGFloat = 74

    /// A house on a deck with a railing, anchored at the deck's underside centre. Four styles.
    static func treehouse(_ kind: Int, night: Bool = false) -> SKTexture {
        texture("forest-house-\(kind)-\(night)", treehouseSize) { c in
            let roof = F.roofs[kind % 4]
            // Struts down to the trunk
            fline(c, CGPoint(x: 120, y: 30), CGPoint(x: 210, y: -40), ink, 20)
            fline(c, CGPoint(x: 120, y: 30), CGPoint(x: 210, y: -40), F.barkDark, 12)
            fline(c, CGPoint(x: 320, y: 30), CGPoint(x: 230, y: -40), ink, 20)
            fline(c, CGPoint(x: 320, y: 30), CGPoint(x: 230, y: -40), F.barkDark, 12)
            // The hut
            let wall = kind % 2 == 0 ? F.plank : F.rgb(0xE8D3A8)
            let hut = CGRect(x: 120, y: 74, width: 220, height: 150)
            switch kind % 4 {
            case 1: // round hut with a straw cone
                inked(c, CGPath(roundedRect: hut, cornerWidth: 60, cornerHeight: 40, transform: nil), wall)
                inked(c, fpath([(96, 200), (230, 350), (364, 200)]), F.rgb(0xE3C27A))
                for x in stride(from: CGFloat(130), to: 340, by: 26) { fline(c, CGPoint(x: x, y: 206), CGPoint(x: 230, y: 340), F.rgb(0xB8964F), 3) }
            case 2: // a barrel turned on its side
                inked(c, ellipse(230, 160, 120, 90), wall)
                for dx in [-60.0, 0, 60] { fline(c, CGPoint(x: 230 + dx, y: 74), CGPoint(x: 230 + dx, y: 246), F.plankDark, 4) }
                fline(c, CGPoint(x: 110, y: 160), CGPoint(x: 350, y: 160), F.barkDark, 8)
                inked(c, fpath([(150, 236), (230, 300), (310, 236)]), roof)
            default: // cabin with a pointed roof and a chimney
                inked(c, CGPath(rect: hut, transform: nil), wall)
                for y in stride(from: CGFloat(100), to: 224, by: 28) { fline(c, CGPoint(x: 124, y: y), CGPoint(x: 336, y: y), dark(wall, 0.2), 3) }
                inked(c, CGPath(rect: CGRect(x: 280, y: 250, width: 30, height: 70), transform: nil), F.rock)
                inked(c, fpath([(90, 214), (230, 330), (370, 214)]), roof)
                fline(c, CGPoint(x: 100, y: 222), CGPoint(x: 360, y: 222), dark(roof, 0.3), 6)
            }
            // Door and a window (lit at night)
            let glass = night ? F.rgb(0xFFD56B) : F.rgb(0x9FD8F5)
            inked(c, CGPath(roundedRect: CGRect(x: 150, y: 74, width: 54, height: 92), cornerWidth: 26, cornerHeight: 26, transform: nil), F.plankDark, line: 4)
            c.setFillColor(F.rgb(0xF2B630).cgColor)
            c.fillEllipse(in: CGRect(x: 190, y: 116, width: 8, height: 8))
            inked(c, ellipse(282, 150, 32, 30), glass, line: 5)
            fline(c, CGPoint(x: 250, y: 150), CGPoint(x: 314, y: 150), ink, 4)
            fline(c, CGPoint(x: 282, y: 120), CGPoint(x: 282, y: 180), ink, 4)
            // The deck and its railing
            inked(c, CGPath(rect: CGRect(x: 10, y: 36, width: 420, height: 40), transform: nil), F.plank)
            for x in stride(from: CGFloat(40), to: 430, by: 52) { fline(c, CGPoint(x: x, y: 40), CGPoint(x: x, y: 72), F.plankDark, 3) }
            for x in [CGFloat(22), 418] {
                inked(c, CGPath(rect: CGRect(x: x - 7, y: 70, width: 14, height: 70), transform: nil), F.barkDark, line: 4)
            }
            fRope(c, CGPoint(x: 22, y: 132), CGPoint(x: 120, y: 132), sag: 14, width: 5)
            fRope(c, CGPoint(x: 340, y: 132), CGPoint(x: 418, y: 132), sag: 12, width: 5)
            // A little flag or flower pot
            inked(c, CGPath(rect: CGRect(x: 356, y: 76, width: 34, height: 28), transform: nil), F.rgb(0xD9673A), line: 4)
            c.setFillColor(F.rgb(0xFF8FB8).cgColor)
            for k in 0..<3 { c.fillEllipse(in: CGRect(x: 358 + CGFloat(k) * 10, y: 102 + CGFloat(k % 2) * 8, width: 14, height: 14)) }
        }
    }

    static let ropeBridgeSize = CGSize(width: 600, height: 170)
    /// Where the bridge's deck sags lowest, from its bottom.
    static let ropeBridgeLow: CGFloat = 40

    /// A sagging bridge of planks between two decks, anchored bottom-centre (ends at deck height 110).
    static func ropeBridge() -> SKTexture {
        texture("forest-bridge", ropeBridgeSize) { c in
            func y(_ x: CGFloat) -> CGFloat { 110 - 70 * (1 - pow((x - 300) / 300, 2)) }
            fRope(c, CGPoint(x: 0, y: 170), CGPoint(x: 600, y: 170), sag: 140, width: 5)
            for x in stride(from: CGFloat(6), to: 600, by: 34) {
                fline(c, CGPoint(x: x + 6, y: y(x + 6)), CGPoint(x: x + 6, y: 170 - 70 * (1 - pow((x + 6 - 300) / 300, 2))), F.rope, 3)
                inked(c, CGPath(rect: CGRect(x: x, y: y(x) - 10, width: 26, height: 14), transform: nil), F.plank, line: 3)
            }
            fRope(c, CGPoint(x: 0, y: 110), CGPoint(x: 600, y: 110), sag: 140, width: 4)
        }
    }

    static let ropeLadderSize = CGSize(width: 90, height: 420)

    /// A rope ladder hanging down (anchored at its top).
    static func ropeLadder() -> SKTexture {
        texture("forest-ladder", ropeLadderSize) { c in
            fRope(c, CGPoint(x: 18, y: 420), CGPoint(x: 22, y: 0), sag: 0, width: 5)
            fRope(c, CGPoint(x: 72, y: 420), CGPoint(x: 68, y: 0), sag: 0, width: 5)
            for y in stride(from: CGFloat(20), to: 410, by: 44) {
                inked(c, CGPath(rect: CGRect(x: 12, y: y, width: 66, height: 12), transform: nil), F.plank, line: 3)
            }
        }
    }

    static let lanternSize = CGSize(width: 76, height: 86)

    /// One paper lantern of a garland (colour `kind`), anchored at the top of its little cord; `on` = glowing.
    static func lantern(_ kind: Int, on: Bool) -> SKTexture {
        texture("forest-lantern-\(kind % 5)-\(on)", lanternSize) { c in
            let colors = [F.rgb(0xFF6F61), F.rgb(0xFFD53D), F.rgb(0x7FD1AE), F.rgb(0xFF8FB8), F.rgb(0x9DB7F5)]
            let base = colors[kind % 5], col = on ? lite(base, 0.35) : dark(base, 0.15)
            let x: CGFloat = 38, y: CGFloat = 46
            if on {
                c.setFillColor(base.withAlphaComponent(0.35).cgColor)
                c.fillEllipse(in: CGRect(x: x - 36, y: y - 38, width: 72, height: 72))
            }
            fline(c, CGPoint(x: x, y: 84), CGPoint(x: x, y: y + 20), ink, 3)
            inked(c, ellipse(x, y, 20, 24), col, line: 4)
            fline(c, CGPoint(x: x - 12, y: y), CGPoint(x: x + 12, y: y), dark(col, 0.3), 2)
        }
    }

    // MARK: - Water

    static let waterfallSize = CGSize(width: 520, height: 900)
    /// The falling water's column (in the texture), for the moving streaks.
    static let waterfallColumn = CGRect(x: 190, y: 120, width: 150, height: 640)

    /// A mossy cliff with the water's column cut out (the streaks run behind it), anchored bottom-centre.
    static func waterfallCliff() -> SKTexture {
        texture("forest-cliff", waterfallSize) { c in
            let cliff = fpath([(0, 0), (20, 600), (90, 800), (230, 790), (300, 840), (460, 800), (520, 520), (520, 0)])
            inked(c, cliff, F.rock)
            c.saveGState(); c.addPath(cliff); c.clip()
            c.setFillColor(F.rockDark.cgColor)
            for (x, y, w, h) in [(40.0, 200.0, 90.0, 40.0), (380.0, 340.0, 110.0, 50.0), (60.0, 520.0, 80.0, 36.0), (400.0, 620.0, 70.0, 30.0)] {
                c.fillEllipse(in: CGRect(x: x, y: y, width: w, height: h))
            }
            c.setFillColor(F.moss.cgColor)
            c.fillEllipse(in: CGRect(x: 60, y: 760, width: 220, height: 70))
            c.fillEllipse(in: CGRect(x: 300, y: 780, width: 180, height: 60))
            c.restoreGState()
            c.setBlendMode(.clear)
            c.fill(waterfallColumn)
            c.setBlendMode(.normal)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(6)
            c.stroke(waterfallColumn.insetBy(dx: -3, dy: 0))
        }
    }

    static let waterStreakSize = CGSize(width: 150, height: 640)

    static func waterStreaks() -> SKTexture {
        texture("forest-streaks", waterStreakSize) { c in
            c.setFillColor(F.water.cgColor); c.fill(CGRect(origin: .zero, size: waterStreakSize))
            for i in 0..<9 {
                let x = CGFloat(10 + i * 16)
                for k in 0..<4 {
                    let y = CGFloat((i * 97 + k * 170) % 640)
                    fline(c, CGPoint(x: x, y: y), CGPoint(x: x, y: y + 90), i % 2 == 0 ? F.foam : F.waterDark, 5)
                }
            }
        }
    }

    static let pondSize = CGSize(width: 1100, height: 240)

    static func pond() -> SKTexture {
        texture("forest-pond", pondSize) { c in
            inked(c, ellipse(550, 120, 540, 110), F.rock, line: 5)
            inked(c, ellipse(550, 124, 500, 92), F.water, line: 4)
            c.setStrokeColor(F.foam.withAlphaComponent(0.8).cgColor); c.setLineWidth(5)
            for (x, y, w) in [(380.0, 140.0, 90.0), (620.0, 100.0, 120.0), (780.0, 160.0, 70.0), (300.0, 90.0, 60.0)] {
                c.strokeEllipse(in: CGRect(x: x - w, y: y - w * 0.18, width: w * 2, height: w * 0.36))
            }
            c.setFillColor(F.leafLight.cgColor)
            for (x, y) in [(220.0, 140.0), (870.0, 110.0), (700.0, 170.0)] { c.fillEllipse(in: CGRect(x: x - 30, y: y - 12, width: 60, height: 24)) }
        }
    }

    static let rainbowSize = CGSize(width: 1400, height: 720)

    static func rainbow() -> SKTexture {
        texture("forest-rainbow", rainbowSize, scale: 1) { c in
            let colors = [0xE2412F, 0xFF9A3C, 0xFFD53D, 0x6CC04A, 0x3A7BD5, 0x8A5BD1].map(F.rgb)
            for (i, col) in colors.enumerated() {
                c.setStrokeColor(col.withAlphaComponent(0.75).cgColor)
                c.setLineWidth(40)
                c.addArc(center: CGPoint(x: 700, y: 0), radius: 660 - CGFloat(i) * 40, startAngle: 0, endAngle: .pi, clockwise: false)
                c.strokePath()
            }
        }
    }

    // MARK: - Small things

    static let butterflySize = CGSize(width: 80, height: 64)

    static func butterfly(_ kind: Int) -> SKTexture {
        texture("forest-butterfly-\(kind % 4)", butterflySize) { c in
            let col = [F.rgb(0xFF9A3C), F.rgb(0x5EC8F0), F.rgb(0xFF8FB8), F.rgb(0xFFD53D)][kind % 4]
            for s in [-1.0, 1.0] {
                inked(c, ellipse(40 + s * 20, 40, 20, 18), col, line: 4)
                inked(c, ellipse(40 + s * 15, 18, 13, 12), lite(col, 0.3), line: 4)
            }
            inked(c, CGPath(roundedRect: CGRect(x: 36, y: 8, width: 8, height: 46), cornerWidth: 4, cornerHeight: 4, transform: nil), ink, line: 1)
        }
    }

    static let leafSize = CGSize(width: 40, height: 30)

    static func fallingLeaf(_ kind: Int) -> SKTexture {
        texture("forest-leaf-\(kind % 3)", leafSize) { c in
            let col = [F.leafLight, F.rgb(0xF2B630), F.rgb(0xE2533B)][kind % 3]
            inked(c, ellipse(20, 15, 16, 10), col, line: 3)
            fline(c, CGPoint(x: 6, y: 15), CGPoint(x: 34, y: 15), dark(col, 0.4), 2)
        }
    }

    static let stumpBoothSize = CGSize(width: 420, height: 260)

    /// A huge hollow stump turned DJ booth: two turntables, a speaker cone on each side, a moss rim.
    static func stumpBooth() -> SKTexture {
        texture("forest-booth", stumpBoothSize) { c in
            let stump = fpath([(20, 0), (40, 180), (380, 180), (400, 0)])
            inked(c, stump, F.bark)
            for x in stride(from: CGFloat(80), to: 360, by: 50) { fline(c, CGPoint(x: x, y: 10), CGPoint(x: x + 6, y: 170), F.barkDark, 5) }
            inked(c, ellipse(210, 182, 180, 30), F.barkLight)
            c.setStrokeColor(F.plankDark.cgColor); c.setLineWidth(3)
            for r in [40.0, 80.0, 120.0] { c.strokeEllipse(in: CGRect(x: 210 - r, y: 182 - r / 6, width: r * 2, height: r / 3)) }
            for x in [CGFloat(130), 290] {
                inked(c, ellipse(x, 196, 56, 14), F.rgb(0x31405C), line: 4)
                c.setFillColor(F.rgb(0xE2412F).cgColor)
                c.fillEllipse(in: CGRect(x: x - 8, y: 192, width: 16, height: 8))
            }
            for x in [CGFloat(90), 330] {
                inked(c, ellipse(x, 90, 42, 42), F.rgb(0x2B2B33), line: 5)
                inked(c, ellipse(x, 90, 18, 18), F.rgb(0x55555F), line: 4)
            }
            c.setFillColor(F.moss.cgColor)
            c.fillEllipse(in: CGRect(x: 20, y: 160, width: 120, height: 34))
            c.fillEllipse(in: CGRect(x: 280, y: 166, width: 110, height: 28))
        }
    }

    static let swingSize = CGSize(width: 130, height: 520)

    /// Two ropes and a seat plank, anchored at the top (the branch).
    static func swing() -> SKTexture {
        texture("forest-swing", swingSize) { c in
            fRope(c, CGPoint(x: 20, y: 520), CGPoint(x: 20, y: 30))
            fRope(c, CGPoint(x: 110, y: 520), CGPoint(x: 110, y: 30))
            inked(c, CGPath(rect: CGRect(x: 4, y: 14, width: 122, height: 24), transform: nil), F.plank, line: 4)
        }
    }

    static let hangingBranchSize = CGSize(width: 1920, height: 260)

    /// Leafy branches reaching in from the top of the picture (canopy set), anchored at the top.
    static func hangingBranches() -> SKTexture {
        texture("forest-branches", hangingBranchSize, scale: 1) { c in
            fline(c, CGPoint(x: -20, y: 200), CGPoint(x: 1940, y: 210), control: CGPoint(x: 960, y: 120), ink, 46)
            fline(c, CGPoint(x: -20, y: 200), CGPoint(x: 1940, y: 210), control: CGPoint(x: 960, y: 120), F.bark, 34)
            var paths: [CGPath] = []
            for i in 0..<14 {
                let x = CGFloat(i) * 145 + 30, y: CGFloat = 220 + CGFloat(i % 3) * 14
                paths.append(ellipse(x, y, 110, 54))
            }
            blob(c, paths, F.leaf)
            c.setFillColor(F.leafLight.cgColor)
            for i in 0..<14 { c.fillEllipse(in: CGRect(x: CGFloat(i) * 145, y: 232, width: 60, height: 22)) }
        }
    }

    // MARK: - Tree folk (wear crew faces)

    static let folkBodySize = CGSize(width: 120, height: 130)

    /// Shirt, dungarees or shorts with a leaf badge; anchored at the hips (bottom centre).
    static func treeFolkBody(_ look: Int) -> SKTexture {
        texture("forest-folkbody-\(look % 28)", folkBodySize) { c in
            let shirt = F.shirts[look % F.shirts.count], pants = F.pants[look / 7 % F.pants.count]
            inked(c, CGPath(roundedRect: CGRect(x: 18, y: 26, width: 84, height: 98), cornerWidth: 30, cornerHeight: 30, transform: nil), shirt)
            inked(c, CGPath(roundedRect: CGRect(x: 20, y: 0, width: 80, height: 48), cornerWidth: 14, cornerHeight: 14, transform: nil), pants)
            if look % 2 == 0 {
                // Dungaree bib and straps
                inked(c, CGPath(rect: CGRect(x: 38, y: 40, width: 44, height: 40), transform: nil), pants, line: 4)
                fline(c, CGPoint(x: 42, y: 78), CGPoint(x: 34, y: 120), pants, 8)
                fline(c, CGPoint(x: 78, y: 78), CGPoint(x: 86, y: 120), pants, 8)
            }
            inked(c, ellipse(60, 96, 12, 8), F.leafLight, line: 3)
        }
    }

    static let folkLimbSize = CGSize(width: 30, height: 80)

    /// An arm (sleeve and hand) or a leg (with a boot); anchored at the top.
    static func treeFolkLimb(arm: Bool, _ look: Int) -> SKTexture {
        texture("forest-limb-\(arm)-\(look % 28)", folkLimbSize) { c in
            let skin = Palette.skins[look % Palette.skins.count]
            if arm {
                inked(c, CGPath(roundedRect: CGRect(x: 8, y: 14, width: 14, height: 62), cornerWidth: 7, cornerHeight: 7, transform: nil), skin, line: 4)
                inked(c, CGPath(roundedRect: CGRect(x: 5, y: 46, width: 20, height: 32), cornerWidth: 9, cornerHeight: 9, transform: nil), F.shirts[look % F.shirts.count], line: 4)
                inked(c, ellipse(15, 14, 11, 11), skin, line: 4)
            } else {
                inked(c, CGPath(roundedRect: CGRect(x: 8, y: 16, width: 15, height: 62), cornerWidth: 7, cornerHeight: 7, transform: nil), skin, line: 4)
                inked(c, CGPath(roundedRect: CGRect(x: 2, y: 2, width: 26, height: 20), cornerWidth: 8, cornerHeight: 8, transform: nil), F.barkDark, line: 4)
            }
        }
    }

    static let folkHeadSize = CGSize(width: 120, height: 120)

    /// The drawn head (only seen when there are no crew faces at all).
    static func treeFolkHead(_ look: Int) -> SKTexture {
        texture("forest-folkhead-\(look % 28)", folkHeadSize) { c in
            let skin = Palette.skins[look % Palette.skins.count], hair = F.hair[look / 3 % F.hair.count]
            inked(c, ellipse(60, 56, 44, 48), skin)
            blob(c, [ellipse(60, 92, 46, 22), ellipse(24, 76, 14, 20), ellipse(96, 76, 14, 20)], hair)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 40, y: 56, width: 10, height: 12))
            c.fillEllipse(in: CGRect(x: 70, y: 56, width: 10, height: 12))
            fline(c, CGPoint(x: 42, y: 36), CGPoint(x: 78, y: 36), control: CGPoint(x: 60, y: 22), ink, 5)
        }
    }

    static let folkHatSize = CGSize(width: 170, height: 100)

    /// What the tree folk wear on a crew face: ranger hat, flower crown, leaf crown, bandana.
    static func treeFolkHat(_ kind: Int) -> SKTexture {
        if kind >= 100 { return goaHat(kind - 100) }
        return texture("forest-hat-\(kind % 8)", folkHatSize) { c in
            switch kind % 8 {
            case 6: // bobble beanie
                let col = F.shirts[kind / 8 % F.shirts.count]
                inked(c, CGPath(roundedRect: CGRect(x: 36, y: 10, width: 98, height: 70), cornerWidth: 46, cornerHeight: 40, transform: nil), col)
                inked(c, CGPath(rect: CGRect(x: 32, y: 8, width: 106, height: 22), transform: nil), lite(col, 0.4), line: 4)
                inked(c, ellipse(85, 86, 16, 14), NSColor.white, line: 4)
            case 7: // ski helmet with goggles
                inked(c, CGPath(roundedRect: CGRect(x: 30, y: 6, width: 110, height: 84), cornerWidth: 52, cornerHeight: 46, transform: nil), F.rgb(0x31405C))
                inked(c, CGPath(roundedRect: CGRect(x: 34, y: 0, width: 102, height: 30), cornerWidth: 14, cornerHeight: 14, transform: nil), F.rgb(0xFF9A3C), line: 5)
                c.setFillColor(NSColor.white.withAlphaComponent(0.7).cgColor)
                c.fill(CGRect(x: 48, y: 16, width: 30, height: 6))
            case 4: // firefighter helmet
                inked(c, ellipse(85, 22, 82, 14), F.rgb(0xE2412F))
                inked(c, CGPath(roundedRect: CGRect(x: 36, y: 22, width: 98, height: 66), cornerWidth: 46, cornerHeight: 46, transform: nil), F.rgb(0xE2412F))
                inked(c, CGPath(roundedRect: CGRect(x: 72, y: 40, width: 26, height: 30), cornerWidth: 6, cornerHeight: 6, transform: nil), F.rgb(0xF2B630), line: 4)
            case 5: // yellow rain hat
                inked(c, fpath([(6, 18), (40, 30), (130, 30), (164, 18), (150, 8), (20, 8)]), F.rgb(0xF2C230))
                inked(c, CGPath(roundedRect: CGRect(x: 44, y: 24, width: 82, height: 56), cornerWidth: 38, cornerHeight: 38, transform: nil), F.rgb(0xF2C230))
            case 0:
                inked(c, ellipse(85, 22, 80, 16), F.rgb(0xB5874A))
                inked(c, fpath([(42, 24), (56, 84), (85, 94), (114, 84), (128, 24)]), F.rgb(0xC99A58))
                fline(c, CGPoint(x: 44, y: 34), CGPoint(x: 126, y: 34), F.rgb(0x6B4E2E), 10)
            case 1:
                let cols = [F.rgb(0xFF8FB8), F.rgb(0xFFFFFF), F.rgb(0xFFD53D), F.rgb(0x9DB7F5)]
                for i in 0..<7 {
                    let x = 25 + CGFloat(i) * 20, y = 30 + 10 * sin(CGFloat(i) / 6 * .pi)
                    inked(c, ellipse(x, y, 16, 15), cols[i % 4], line: 3)
                    c.setFillColor(F.rgb(0xF2B630).cgColor); c.fillEllipse(in: CGRect(x: x - 5, y: y - 5, width: 10, height: 10))
                }
            case 2:
                for i in 0..<9 {
                    let a = CGFloat(i) / 8 * .pi
                    let x = 85 - cos(a) * 70, y = 20 + sin(a) * 30
                    c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: .pi / 2 - a)
                    inked(c, ellipse(0, 14, 11, 22), i % 2 == 0 ? F.leaf : F.leafLight, line: 3)
                    c.restoreGState()
                }
            default:
                inked(c, fpath([(20, 20), (40, 70), (130, 70), (150, 20), (85, 34)]), F.rgb(0xE2412F))
                c.setFillColor(NSColor.white.cgColor)
                for (x, y) in [(50.0, 50.0), (85.0, 58.0), (120.0, 50.0)] { c.fillEllipse(in: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)) }
            }
        }
    }

    // MARK: - Disasters

    static let burntTreeSize = CGSize(width: 520, height: 900)

    /// A burnt-out tree: black trunk, bare crooked branches, glowing embers. Anchored at the trunk's foot (x 260).
    static func burntTree(_ kind: Int) -> SKTexture {
        texture("forest-burnt-\(kind % 2)", burntTreeSize) { c in
            let bark = F.rgb(0x2A1E1A)
            let trunk = fpath([(170, 0), (225, 110), (232, 640), (288, 640), (295, 110), (350, 0)])
            inked(c, trunk, bark)
            let arms: [((CGFloat, CGFloat), (CGFloat, CGFloat))] = kind % 2 == 0
                ? [((240, 500), (90, 720)), ((280, 450), (450, 660)), ((260, 620), (300, 860)), ((150, 640), (60, 640))]
                : [((240, 420), (60, 560)), ((280, 540), (470, 780)), ((250, 630), (190, 870)), ((400, 700), (470, 700))]
            for (a, b) in arms {
                fline(c, CGPoint(x: a.0, y: a.1), CGPoint(x: b.0, y: b.1), control: CGPoint(x: (a.0 + b.0) / 2 + 20, y: (a.1 + b.1) / 2 + 30), ink, 34)
                fline(c, CGPoint(x: a.0, y: a.1), CGPoint(x: b.0, y: b.1), control: CGPoint(x: (a.0 + b.0) / 2 + 20, y: (a.1 + b.1) / 2 + 30), bark, 22)
            }
            c.setFillColor(F.rgb(0xFF7A2A).cgColor)
            for (x, y) in [(240.0, 200.0), (270.0, 380.0), (250.0, 520.0), (200.0, 90.0)] { c.fillEllipse(in: CGRect(x: x - 9, y: y - 5, width: 18, height: 10)) }
        }
    }

    static let planeSize = CGSize(width: 460, height: 170)

    /// The red-and-yellow water bomber, nose to the right.
    static func waterBomber() -> SKTexture {
        texture("forest-plane", planeSize) { c in
            inked(c, CGPath(roundedRect: CGRect(x: 40, y: 50, width: 380, height: 70), cornerWidth: 35, cornerHeight: 35, transform: nil), F.rgb(0xE2412F))
            inked(c, fpath([(40, 85), (10, 150), (70, 150), (110, 95)]), F.rgb(0xF2B630))
            inked(c, fpath([(170, 90), (120, 10), (190, 10), (260, 90)]), F.rgb(0xF2B630))
            inked(c, CGPath(roundedRect: CGRect(x: 160, y: 30, width: 140, height: 34), cornerWidth: 16, cornerHeight: 16, transform: nil), F.rgb(0x9FD8F5), line: 4)
            for x in [CGFloat(320), 360] { inked(c, ellipse(x, 98, 14, 12), F.rgb(0x9FD8F5), line: 4) }
            inked(c, ellipse(420, 85, 10, 40), F.rgb(0x55555F), line: 4)
        }
    }

    static let dropSize = CGSize(width: 22, height: 30)

    static func waterDrop() -> SKTexture {
        texture("forest-drop", dropSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 11, y: 28))
            p.addQuadCurve(to: CGPoint(x: 11, y: 3), control: CGPoint(x: -6, y: 2))
            p.addQuadCurve(to: CGPoint(x: 11, y: 28), control: CGPoint(x: 28, y: 2))
            inked(c, p, F.water, line: 3)
        }
    }

    static let ringSize = CGSize(width: 170, height: 70)

    /// A rubber swim ring (front half drawn over whoever floats in it).
    static func swimRing(_ kind: Int) -> SKTexture {
        texture("forest-ring-\(kind % 3)", ringSize) { c in
            let col = [F.rgb(0xFF6F61), F.rgb(0xFFD53D), F.rgb(0x7FD1AE)][kind % 3]
            inked(c, ellipse(85, 35, 80, 30), col)
            c.setFillColor(NSColor.white.cgColor)
            for x in [CGFloat(30), 85, 140] { c.fill(CGRect(x: x - 9, y: 8, width: 18, height: 52)) }
            c.setFillColor(lite(col, 0.5).cgColor)
            c.fillEllipse(in: CGRect(x: 40, y: 42, width: 50, height: 12))
        }
    }

    static let duckSize = CGSize(width: 130, height: 120)

    static func rubberDuck() -> SKTexture {
        texture("forest-duck", duckSize) { c in
            inked(c, ellipse(60, 40, 52, 34), F.rgb(0xFFD53D))
            inked(c, ellipse(84, 80, 30, 30), F.rgb(0xFFD53D))
            inked(c, ellipse(116, 74, 14, 8), F.rgb(0xFF9A3C), line: 4)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 88, y: 84, width: 9, height: 11))
        }
    }

    static let tornadoSize = CGSize(width: 560, height: 960)

    /// The funnel, wide at the top, with spiral stripes; `frame` 0/1 shifts the stripes (it spins).
    static func tornado(_ frame: Int) -> SKTexture {
        texture("forest-tornado-\(frame % 2)", tornadoSize) { c in
            let funnel = CGMutablePath()
            funnel.move(to: CGPoint(x: 250, y: 0))
            funnel.addCurve(to: CGPoint(x: 10, y: 940), control1: CGPoint(x: 190, y: 380), control2: CGPoint(x: 0, y: 600))
            funnel.addLine(to: CGPoint(x: 550, y: 940))
            funnel.addCurve(to: CGPoint(x: 310, y: 0), control1: CGPoint(x: 560, y: 600), control2: CGPoint(x: 370, y: 380))
            funnel.closeSubpath()
            inked(c, funnel, F.rgb(0x9AA5A8))
            c.saveGState(); c.addPath(funnel); c.clip()
            for i in 0..<14 {
                let y = CGFloat(i) * 70 + CGFloat(frame % 2) * 35
                let w = 40 + y * 0.28
                fline(c, CGPoint(x: 280 - w, y: y - 20), CGPoint(x: 280 + w, y: y + 24), control: CGPoint(x: 280, y: y - 40), F.rgb(0x6E7A7E), 10)
                fline(c, CGPoint(x: 280 - w * 0.8, y: y + 10), CGPoint(x: 280 + w * 0.6, y: y + 34), control: CGPoint(x: 280, y: y - 6), F.rgb(0xC8D0D2), 6)
            }
            c.restoreGState()
        }
    }

    static let cowSize = CGSize(width: 170, height: 120)

    /// A very surprised cow (it's flying).
    static func cow() -> SKTexture {
        texture("forest-cow", cowSize) { c in
            for x in [CGFloat(40), 70, 110, 136] { inked(c, CGPath(rect: CGRect(x: x - 7, y: 4, width: 14, height: 40), transform: nil), NSColor.white, line: 4) }
            inked(c, ellipse(86, 58, 66, 34), NSColor.white)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 60, y: 54, width: 34, height: 24))
            c.fillEllipse(in: CGRect(x: 110, y: 40, width: 22, height: 18))
            inked(c, ellipse(146, 80, 24, 22), NSColor.white)
            inked(c, ellipse(158, 70, 14, 10), F.rgb(0xFFB2C2), line: 4)
            c.fillEllipse(in: CGRect(x: 140, y: 86, width: 8, height: 10))
            fline(c, CGPoint(x: 134, y: 100), CGPoint(x: 126, y: 112), ink, 5)
            fline(c, CGPoint(x: 156, y: 100), CGPoint(x: 162, y: 112), ink, 5)
        }
    }

    static let debrisSize = CGSize(width: 110, height: 80)

    /// Things the storm carries off: a plank, a bucket, a garden chair, a street sign.
    static func debris(_ kind: Int) -> SKTexture {
        texture("forest-debris-\(kind % 4)", debrisSize) { c in
            switch kind % 4 {
            case 0: inked(c, CGPath(rect: CGRect(x: 6, y: 30, width: 98, height: 20), transform: nil), F.plank, line: 4)
            case 1:
                inked(c, fpath([(30, 10), (22, 60), (88, 60), (80, 10)]), F.rgb(0x3A7BD5))
                fline(c, CGPoint(x: 22, y: 60), CGPoint(x: 88, y: 60), control: CGPoint(x: 55, y: 90), ink, 4)
            case 2:
                inked(c, CGPath(rect: CGRect(x: 20, y: 30, width: 70, height: 12), transform: nil), F.rgb(0x2FA36B), line: 4)
                inked(c, CGPath(rect: CGRect(x: 20, y: 40, width: 12, height: 36), transform: nil), F.rgb(0x2FA36B), line: 4)
                for x in [CGFloat(24), 84] { fline(c, CGPoint(x: x, y: 30), CGPoint(x: x, y: 4), ink, 6) }
            default:
                inked(c, CGPath(rect: CGRect(x: 50, y: 0, width: 10, height: 50), transform: nil), F.rock, line: 3)
                inked(c, CGPath(roundedRect: CGRect(x: 10, y: 40, width: 90, height: 36), cornerWidth: 6, cornerHeight: 6, transform: nil), F.rgb(0xF2B630), line: 4)
                inked(c, fpath([(55, 48), (40, 60), (70, 60)]), ink, line: 1)
            }
        }
    }

    static let boltSize = CGSize(width: 160, height: 520)

    /// A lightning bolt, anchored at its top.
    static func bolt() -> SKTexture {
        texture("forest-bolt", boltSize) { c in
            inked(c, fpath([(100, 520), (40, 300), (90, 300), (20, 0), (140, 330), (90, 330), (150, 520)]), F.rgb(0xFFF27A))
        }
    }
}
