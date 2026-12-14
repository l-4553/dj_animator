import AppKit
import DJAnimatorCore
import SpriteKit

/// Backdrops and set pieces for the Halloween act: the castle hall, the magic forest, the graveyard,
/// the dungeon and hell. Big backdrops are drawn at 1× (they fill the screen; the camera zooms at most ~2×).
extension ComicArt {
    private static func stoneBlocks(_ c: CGContext, _ rect: CGRect, block: CGSize, fill: NSColor, seed: UInt64) {
        var rng = SplitMix64(seed: seed)
        c.setFillColor(fill.cgColor)
        c.fill(rect)
        var row = 0
        var y = rect.minY
        while y < rect.maxY {
            var x = rect.minX - (row % 2 == 0 ? 0 : block.width / 2)
            while x < rect.maxX {
                let shade = CGFloat(rng.next() % 100) / 100
                c.setFillColor(fill.blended(withFraction: 0.08 + 0.18 * shade, of: shade > 0.5 ? .black : .white)!.cgColor)
                let r = CGRect(x: x + 3, y: y + 3, width: block.width - 6, height: block.height - 6).intersection(rect)
                if !r.isNull { c.addPath(rounded(r, 6)); c.fillPath() }
                x += block.width
            }
            c.setStrokeColor(NSColor(white: 0, alpha: 0.55).cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: rect.minX, y: y)); c.addLine(to: CGPoint(x: rect.maxX, y: y)); c.strokePath()
            y += block.height
            row += 1
        }
    }

    private static func gothicArch(_ r: CGRect) -> CGPath {
        let p = CGMutablePath()
        let spring = r.maxY - r.width * 0.8
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addLine(to: CGPoint(x: r.minX, y: spring))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.maxY), control: CGPoint(x: r.minX, y: r.maxY - r.width * 0.15))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: spring), control: CGPoint(x: r.maxX, y: r.maxY - r.width * 0.15))
        p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
        p.closeSubpath()
        return p
    }

    // MARK: - Castle hall

    static let hallWallSize = CGSize(width: 1920, height: 820)
    /// Arched windows in the hall wall (texture points): the sky shows through them.
    static let hallWindows: [CGRect] = [CGRect(x: 470, y: 300, width: 180, height: 420), CGRect(x: 870, y: 330, width: 180, height: 430),
                                       CGRect(x: 1270, y: 300, width: 180, height: 420)]

    static func hallWall() -> SKTexture {
        texture("hall-wall", hallWallSize, scale: 1) { c in
            let wall = NSColor(srgbRed: 0.33, green: 0.3, blue: 0.4, alpha: 1)
            stoneBlocks(c, CGRect(origin: .zero, size: hallWallSize), block: CGSize(width: 120, height: 60), fill: wall, seed: 7)
            // Pillars
            for x in [180.0, 760.0, 1160.0, 1740.0] {
                inked(c, rounded(CGRect(x: x - 50, y: 0, width: 100, height: 820), 6), wall.blended(withFraction: 0.25, of: .white)!)
                c.setStrokeColor(NSColor(white: 0, alpha: 0.35).cgColor); c.setLineWidth(4)
                for dx in [-25.0, 0, 25] { c.move(to: CGPoint(x: x + dx, y: 40)); c.addLine(to: CGPoint(x: x + dx, y: 780)); c.strokePath() }
                inked(c, rounded(CGRect(x: x - 64, y: 0, width: 128, height: 40), 6), wall.blended(withFraction: 0.35, of: .white)!)
                inked(c, rounded(CGRect(x: x - 64, y: 760, width: 128, height: 40), 6), wall.blended(withFraction: 0.35, of: .white)!)
            }
            // Windows: punched out, with a stone frame and lead bars
            for w in hallWindows {
                inked(c, gothicArch(w.insetBy(dx: -24, dy: -24)), wall.blended(withFraction: 0.3, of: .white)!)
                c.saveGState(); c.addPath(gothicArch(w)); c.setBlendMode(.clear); c.fillPath(); c.restoreGState()
                c.setStrokeColor(ink.cgColor); c.setLineWidth(8)
                c.addPath(gothicArch(w)); c.strokePath()
                c.setLineWidth(6)
                c.move(to: CGPoint(x: w.midX, y: w.minY)); c.addLine(to: CGPoint(x: w.midX, y: w.maxY - 10)); c.strokePath()
                for y in stride(from: w.minY + 100, to: w.maxY - 120, by: 100) { c.move(to: CGPoint(x: w.minX, y: y)); c.addLine(to: CGPoint(x: w.maxX, y: y)); c.strokePath() }
                inked(c, rounded(CGRect(x: w.minX - 34, y: w.minY - 30, width: w.width + 68, height: 30), 6), wall.blended(withFraction: 0.35, of: .white)!)
            }
            // Cracks and moss
            c.setStrokeColor(NSColor(white: 0, alpha: 0.6).cgColor); c.setLineWidth(3)
            for (x, y) in [(320.0, 620.0), (1580.0, 520.0), (980.0, 160.0)] {
                c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x + 20, y: y - 40)); c.addLine(to: CGPoint(x: x + 8, y: y - 70)); c.addLine(to: CGPoint(x: x + 30, y: y - 110)); c.strokePath()
            }
        }
    }

    static let hallFloorSize = CGSize(width: 1920, height: 330)

    /// Flagstones in perspective (they shrink toward the wall).
    static func hallFloor() -> SKTexture {
        texture("hall-floor", hallFloorSize, scale: 1) { c in
            let dark = NSColor(srgbRed: 0.22, green: 0.2, blue: 0.26, alpha: 1), light = NSColor(srgbRed: 0.36, green: 0.32, blue: 0.4, alpha: 1)
            let rows: [CGFloat] = [0, 110, 190, 250, 295, 330]
            for r in 0..<(rows.count - 1) {
                let y0 = rows[r], y1 = rows[r + 1]
                let n = 8 + r * 2
                for i in 0..<n {
                    func x(_ k: Int, _ y: CGFloat) -> CGFloat {
                        let u = CGFloat(k) / CGFloat(n)
                        let spread = 1 + 0.6 * (1 - y / 330)
                        return 960 + (u * 1920 - 960) * spread
                    }
                    let p = CGMutablePath()
                    p.move(to: CGPoint(x: x(i, y0), y: y0)); p.addLine(to: CGPoint(x: x(i + 1, y0), y: y0))
                    p.addLine(to: CGPoint(x: x(i + 1, y1), y: y1)); p.addLine(to: CGPoint(x: x(i, y1), y: y1)); p.closeSubpath()
                    c.addPath(p); c.setFillColor(((i + r) % 2 == 0 ? dark : light).cgColor); c.fillPath()
                    c.addPath(p); c.setStrokeColor(NSColor(white: 0, alpha: 0.6).cgColor); c.setLineWidth(3); c.strokePath()
                }
            }
            // A long red carpet up the middle
            let carpet = CGMutablePath()
            carpet.move(to: CGPoint(x: 760, y: 0)); carpet.addLine(to: CGPoint(x: 1160, y: 0)); carpet.addLine(to: CGPoint(x: 1060, y: 330)); carpet.addLine(to: CGPoint(x: 860, y: 330)); carpet.closeSubpath()
            inked(c, carpet, NSColor(srgbRed: 0.55, green: 0.08, blue: 0.12, alpha: 1), line: 5)
            c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(5)
            c.move(to: CGPoint(x: 790, y: 0)); c.addLine(to: CGPoint(x: 875, y: 330)); c.strokePath()
            c.move(to: CGPoint(x: 1130, y: 0)); c.addLine(to: CGPoint(x: 1045, y: 330)); c.strokePath()
        }
    }

    static let fireplaceSize = CGSize(width: 440, height: 420)

    static func fireplace() -> SKTexture {
        texture("fireplace", fireplaceSize) { c in
            let stone = NSColor(srgbRed: 0.5, green: 0.45, blue: 0.5, alpha: 1)
            inked(c, rounded(CGRect(x: 20, y: 0, width: 400, height: 330), 10), stone)
            inked(c, rounded(CGRect(x: 0, y: 320, width: 440, height: 50), 8), stone.blended(withFraction: 0.2, of: .white)!)
            inked(c, rounded(CGRect(x: 60, y: 370, width: 320, height: 46), 8), stone)
            // Skull on the mantel
            inked(c, ellipse(220, 394, 22, 20), Costumes.bone, line: 4)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 206, y: 390, width: 10, height: 11)); c.fillEllipse(in: CGRect(x: 224, y: 390, width: 10, height: 11))
            let mouth = gothicArch(CGRect(x: 90, y: 0, width: 260, height: 270))
            inked(c, mouth, NSColor(srgbRed: 0.08, green: 0.04, blue: 0.04, alpha: 1))
            c.setStrokeColor(NSColor(white: 0, alpha: 0.4).cgColor); c.setLineWidth(3)
            for y in stride(from: 60.0, through: 300, by: 60) {
                c.move(to: CGPoint(x: 24, y: y)); c.addLine(to: CGPoint(x: 88, y: y)); c.strokePath()
                c.move(to: CGPoint(x: 352, y: y)); c.addLine(to: CGPoint(x: 416, y: y)); c.strokePath()
            }
            // Logs
            for (x, a) in [(180.0, 0.15), (260.0, -0.15)] {
                c.saveGState(); c.translateBy(x: x, y: 24); c.rotate(by: a)
                inked(c, rounded(CGRect(x: -70, y: -12, width: 140, height: 24), 12), Palette.wood, line: 4)
                c.restoreGState()
            }
        }
    }

    static let chandelierSize = CGSize(width: 360, height: 300)

    /// Iron ring chandelier hanging from a chain (anchor at the top of the chain).
    static func chandelier() -> SKTexture {
        texture("chandelier", chandelierSize) { c in
            c.setStrokeColor(ink.cgColor); c.setLineWidth(5)
            for y in stride(from: 300.0, to: 140, by: -24) { c.strokeEllipse(in: CGRect(x: 172, y: y - 22, width: 16, height: 24)) }
            for x in [60.0, 300.0, 120.0, 240.0] { c.move(to: CGPoint(x: 180, y: 150)); c.addLine(to: CGPoint(x: x, y: 60)); c.strokePath() }
            inked(c, ellipse(180, 60, 150, 26), Spooky.iron)
            c.saveGState(); c.addPath(ellipse(180, 64, 120, 14)); c.setBlendMode(.clear); c.fillPath(); c.restoreGState()
            c.addPath(ellipse(180, 64, 120, 14)); c.setStrokeColor(ink.cgColor); c.setLineWidth(4); c.strokePath()
            for x in [45.0, 110.0, 180.0, 250.0, 315.0] {
                let y: CGFloat = x == 180 ? 72 : 66
                inked(c, rounded(CGRect(x: x - 9, y: y, width: 18, height: 46), 4), NSColor(srgbRed: 0.95, green: 0.92, blue: 0.8, alpha: 1), line: 3)
                c.setFillColor(NSColor(srgbRed: 0.95, green: 0.92, blue: 0.8, alpha: 1).cgColor)
                c.fillEllipse(in: CGRect(x: x - 4, y: y + 30, width: 8, height: 18)) // wax drip
            }
        }
    }
    /// Candle tips on the chandelier, relative to its anchor (top center), for flames and lights.
    static let chandelierCandles: [CGPoint] = [45, 110, 180, 250, 315].map { CGPoint(x: $0 - 180, y: ($0 == 180 ? 118 : 112) - 300) }

    static let bannerSize = CGSize(width: 130, height: 330)

    static func hallBanner(_ kind: Int) -> SKTexture {
        texture("hall-banner-\(kind)", bannerSize) { c in
            let cloth = [NSColor(srgbRed: 0.5, green: 0.05, blue: 0.1, alpha: 1), NSColor(srgbRed: 0.2, green: 0.05, blue: 0.35, alpha: 1)][kind % 2]
            inked(c, rounded(CGRect(x: 4, y: 310, width: 122, height: 14), 6), Palette.wood, line: 4)
            let b = CGMutablePath()
            b.move(to: CGPoint(x: 14, y: 312)); b.addLine(to: CGPoint(x: 116, y: 312)); b.addLine(to: CGPoint(x: 116, y: 30))
            b.addLine(to: CGPoint(x: 65, y: 60)); b.addLine(to: CGPoint(x: 14, y: 30)); b.closeSubpath()
            inked(c, b, cloth)
            c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(5)
            c.addPath(CGPath(rect: CGRect(x: 24, y: 80, width: 82, height: 220), transform: nil)); c.strokePath()
            if kind % 2 == 0 {
                inked(c, ellipse(65, 210, 28, 26), Costumes.bone, line: 4)
                c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 48, y: 206, width: 13, height: 14)); c.fillEllipse(in: CGRect(x: 69, y: 206, width: 13, height: 14))
                c.setStrokeColor(Costumes.bone.cgColor); c.setLineWidth(9)
                c.move(to: CGPoint(x: 34, y: 140)); c.addLine(to: CGPoint(x: 96, y: 180)); c.strokePath()
                c.move(to: CGPoint(x: 96, y: 140)); c.addLine(to: CGPoint(x: 34, y: 180)); c.strokePath()
            } else {
                inked(c, ellipse(65, 190, 30, 30), Spooky.pumpkin, line: 4)
                c.setFillColor(ink.cgColor)
                c.fill(CGRect(x: 50, y: 194, width: 10, height: 10)); c.fill(CGRect(x: 70, y: 194, width: 10, height: 10))
                c.fill(CGRect(x: 50, y: 172, width: 30, height: 8))
            }
        }
    }

    // MARK: - Magic forest

    static let spookyTreeSize = CGSize(width: 520, height: 760)

    /// A bare, twisted tree with a grumpy face in the trunk. `kind` varies the branches.
    static func spookyTree(_ kind: Int) -> SKTexture {
        texture("spooky-tree-\(kind)", spookyTreeSize, scale: 1.5) { c in
            let bark = [NSColor(srgbRed: 0.3, green: 0.22, blue: 0.25, alpha: 1), NSColor(srgbRed: 0.24, green: 0.2, blue: 0.3, alpha: 1)][kind % 2]
            var rng = SplitMix64(seed: UInt64(31 + kind))
            func branch(_ from: CGPoint, angle: CGFloat, length: CGFloat, width: CGFloat, depth: Int) {
                guard depth > 0, width > 3 else { return }
                let to = CGPoint(x: from.x + cos(angle) * length, y: from.y + sin(angle) * length)
                let bend = CGPoint(x: (from.x + to.x) / 2 + CGFloat(Int(rng.next() % 40) - 20), y: (from.y + to.y) / 2 + CGFloat(Int(rng.next() % 30) - 10))
                let p = CGMutablePath()
                let n = CGPoint(x: -sin(angle), y: cos(angle))
                p.move(to: from + n * (width / 2))
                p.addQuadCurve(to: to + n * (width * 0.15), control: bend + n * (width * 0.35))
                p.addLine(to: to - n * (width * 0.15))
                p.addQuadCurve(to: from - n * (width / 2), control: bend - n * (width * 0.35))
                p.closeSubpath()
                inked(c, p, bark, line: 5)
                let spread: CGFloat = 0.5 + CGFloat(rng.next() % 30) / 100
                branch(to, angle: angle + spread, length: length * 0.72, width: width * 0.55, depth: depth - 1)
                branch(to, angle: angle - spread * 0.9, length: length * 0.68, width: width * 0.5, depth: depth - 1)
            }
            // Roots
            for (dx, a) in [(-70.0, 3.6), (70.0, -0.45), (-30.0, 4.2), (40.0, -1.0)] {
                branch(CGPoint(x: 260 + dx * 0.3, y: 40), angle: a, length: 90, width: 34, depth: 2)
            }
            let trunk = CGMutablePath()
            trunk.move(to: CGPoint(x: 190, y: 10)); trunk.addQuadCurve(to: CGPoint(x: 230, y: 400), control: CGPoint(x: 240, y: 200))
            trunk.addLine(to: CGPoint(x: 290, y: 400)); trunk.addQuadCurve(to: CGPoint(x: 330, y: 10), control: CGPoint(x: 280, y: 200)); trunk.closeSubpath()
            inked(c, trunk, bark)
            branch(CGPoint(x: 250, y: 390), angle: 2.0, length: 170, width: 54, depth: 4)
            branch(CGPoint(x: 270, y: 390), angle: 1.0, length: 170, width: 54, depth: 4)
            branch(CGPoint(x: 260, y: 400), angle: 1.55, length: 150, width: 46, depth: 3)
            // Face: angry eyes and a howling mouth
            c.setFillColor(NSColor(srgbRed: 0.05, green: 0.02, blue: 0.05, alpha: 1).cgColor)
            for (x, tilt) in [(236.0, 1.0), (284.0, -1.0)] {
                let eye = CGMutablePath()
                eye.move(to: CGPoint(x: x - 16, y: 250 + tilt * 6)); eye.addLine(to: CGPoint(x: x + 16, y: 250 - tilt * 6))
                eye.addQuadCurve(to: CGPoint(x: x - 16, y: 250 + tilt * 6), control: CGPoint(x: x, y: 222)); eye.closeSubpath()
                c.addPath(eye); c.fillPath()
            }
            c.fillEllipse(in: CGRect(x: 244, y: 150, width: 34, height: 50))
            c.setFillColor(NSColor(srgbRed: 1, green: 0.85, blue: 0.3, alpha: 1).cgColor)
            c.fillEllipse(in: CGRect(x: 233, y: 236, width: 8, height: 8)); c.fillEllipse(in: CGRect(x: 280, y: 236, width: 8, height: 8))
        }
    }

    static let mushroomSize = CGSize(width: 120, height: 110)

    /// A glowing toadstool (spots light up; tint via `color`).
    static func mushroom(_ kind: Int) -> SKTexture {
        texture("mushroom-\(kind)", mushroomSize) { c in
            let cap = [NSColor(srgbRed: 0.75, green: 0.2, blue: 0.9, alpha: 1), NSColor(srgbRed: 0.2, green: 0.85, blue: 0.8, alpha: 1), Palette.red][kind % 3]
            inked(c, rounded(CGRect(x: 46, y: 4, width: 28, height: 60), 12), NSColor(srgbRed: 0.95, green: 0.92, blue: 0.85, alpha: 1), line: 4)
            let top = CGMutablePath()
            top.move(to: CGPoint(x: 6, y: 56)); top.addCurve(to: CGPoint(x: 114, y: 56), control1: CGPoint(x: 10, y: 120), control2: CGPoint(x: 110, y: 120))
            top.closeSubpath()
            inked(c, top, cap, line: 5)
            c.setFillColor(NSColor.white.cgColor)
            for (x, y, r) in [(34.0, 74.0, 8.0), (64.0, 90.0, 10.0), (90.0, 70.0, 7.0)] { c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)) }
        }
    }

    static let forestGroundSize = CGSize(width: 1920, height: 420)

    static func forestGround() -> SKTexture {
        texture("forest-ground", forestGroundSize, scale: 1) { c in
            let moss = NSColor(srgbRed: 0.12, green: 0.22, blue: 0.2, alpha: 1)
            let p = CGMutablePath()
            p.move(to: .zero); p.addLine(to: CGPoint(x: 0, y: 380))
            p.addCurve(to: CGPoint(x: 1920, y: 360), control1: CGPoint(x: 600, y: 420), control2: CGPoint(x: 1300, y: 330))
            p.addLine(to: CGPoint(x: 1920, y: 0)); p.closeSubpath()
            inked(c, p, moss)
            // A winding path
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 700, y: 0)); path.addCurve(to: CGPoint(x: 1000, y: 370), control1: CGPoint(x: 760, y: 200), control2: CGPoint(x: 1100, y: 250))
            path.addLine(to: CGPoint(x: 1040, y: 368)); path.addCurve(to: CGPoint(x: 1250, y: 0), control1: CGPoint(x: 1180, y: 250), control2: CGPoint(x: 1100, y: 160))
            path.closeSubpath()
            inked(c, path, NSColor(srgbRed: 0.28, green: 0.26, blue: 0.24, alpha: 1), line: 4)
            var rng = SplitMix64(seed: 5)
            c.setStrokeColor(NSColor(srgbRed: 0.2, green: 0.35, blue: 0.3, alpha: 1).cgColor); c.setLineWidth(3)
            for _ in 0..<160 {
                let x = CGFloat(rng.next() % 1920), y = CGFloat(rng.next() % 340)
                c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x - 4, y: y + 14)); c.strokePath()
                c.move(to: CGPoint(x: x + 6, y: y)); c.addLine(to: CGPoint(x: x + 10, y: y + 12)); c.strokePath()
            }
        }
    }

    // MARK: - Graveyard

    static let tombstoneSize = CGSize(width: 140, height: 190)

    static func tombstone(_ kind: Int) -> SKTexture {
        texture("tombstone-\(kind)", tombstoneSize) { c in
            let stone = [Palette.stone, Palette.stoneDark, NSColor(srgbRed: 0.55, green: 0.58, blue: 0.55, alpha: 1)][kind % 3]
            switch kind % 4 {
            case 0:
                inked(c, gothicArch(CGRect(x: 20, y: 10, width: 100, height: 170)), stone)
            case 1:
                blob(c, [rounded(CGRect(x: 56, y: 10, width: 28, height: 170), 6), rounded(CGRect(x: 22, y: 110, width: 96, height: 28), 6)], stone)
            case 2:
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 18, y: 10)); p.addLine(to: CGPoint(x: 26, y: 120)); p.addQuadCurve(to: CGPoint(x: 114, y: 128), control: CGPoint(x: 70, y: 180))
                p.addLine(to: CGPoint(x: 122, y: 10)); p.closeSubpath()
                inked(c, p, stone)
            default:
                inked(c, rounded(CGRect(x: 24, y: 10, width: 92, height: 140), 46), stone)
            }
            if kind % 4 != 1 {
                drawText(c, "RIP", in: CGRect(x: 20, y: 56, width: 100, height: 44), size: 34, color: NSColor(white: 0.15, alpha: 0.8), stroke: 0)
            }
            // Moss and a crack
            c.setFillColor(NSColor(srgbRed: 0.3, green: 0.5, blue: 0.25, alpha: 0.8).cgColor)
            c.fillEllipse(in: CGRect(x: 26, y: 8, width: 40, height: 18)); c.fillEllipse(in: CGRect(x: 80, y: 8, width: 30, height: 14))
            c.setStrokeColor(NSColor(white: 0, alpha: 0.6).cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 90, y: 130)); c.addLine(to: CGPoint(x: 80, y: 110)); c.addLine(to: CGPoint(x: 92, y: 96)); c.strokePath()
        }
    }

    static let cryptSize = CGSize(width: 460, height: 440)

    static func crypt() -> SKTexture {
        texture("crypt", cryptSize, scale: 1.5) { c in
            let stone = NSColor(srgbRed: 0.45, green: 0.44, blue: 0.52, alpha: 1)
            let roof = CGMutablePath()
            roof.move(to: CGPoint(x: 20, y: 300)); roof.addLine(to: CGPoint(x: 230, y: 420)); roof.addLine(to: CGPoint(x: 440, y: 300)); roof.closeSubpath()
            inked(c, roof, stone.blended(withFraction: 0.25, of: .black)!)
            inked(c, rounded(CGRect(x: 50, y: 0, width: 360, height: 310), 4), stone)
            for x in [80.0, 380.0] { inked(c, rounded(CGRect(x: x - 22, y: 0, width: 44, height: 300), 4), stone.blended(withFraction: 0.2, of: .white)!) }
            inked(c, gothicArch(CGRect(x: 160, y: 0, width: 140, height: 230)), NSColor(srgbRed: 0.06, green: 0.04, blue: 0.08, alpha: 1))
            inked(c, ellipse(230, 360, 26, 26), stone.blended(withFraction: 0.3, of: .white)!, line: 4)
            drawText(c, "R.I.P.", in: CGRect(x: 130, y: 250, width: 200, height: 44), size: 34, color: NSColor(white: 0.12, alpha: 0.9), stroke: 0)
        }
    }

    static let fenceSize = CGSize(width: 400, height: 150)

    static func fence() -> SKTexture {
        texture("fence", fenceSize) { c in
            c.setFillColor(NSColor(white: 0.08, alpha: 1).cgColor)
            c.fill(CGRect(x: 0, y: 30, width: 400, height: 10)); c.fill(CGRect(x: 0, y: 104, width: 400, height: 10))
            for x in stride(from: 12.0, to: 400, by: 32) {
                c.fill(CGRect(x: x - 4, y: 0, width: 8, height: 128))
                let tip = CGMutablePath(); tip.move(to: CGPoint(x: x - 9, y: 124)); tip.addLine(to: CGPoint(x: x, y: 148)); tip.addLine(to: CGPoint(x: x + 9, y: 124)); tip.closeSubpath()
                c.addPath(tip); c.fillPath()
            }
        }
    }

    static let graveGroundSize = CGSize(width: 1920, height: 440)

    static func graveGround() -> SKTexture {
        texture("grave-ground", graveGroundSize, scale: 1) { c in
            let hill = CGMutablePath()
            hill.move(to: .zero); hill.addLine(to: CGPoint(x: 0, y: 360))
            hill.addCurve(to: CGPoint(x: 1920, y: 400), control1: CGPoint(x: 500, y: 450), control2: CGPoint(x: 1200, y: 320))
            hill.addLine(to: CGPoint(x: 1920, y: 0)); hill.closeSubpath()
            inked(c, hill, NSColor(srgbRed: 0.18, green: 0.26, blue: 0.2, alpha: 1))
            var rng = SplitMix64(seed: 13)
            // Grave mounds
            for _ in 0..<9 {
                let x = CGFloat(rng.next() % 1800) + 60, y = CGFloat(rng.next() % 260) + 30
                inked(c, ellipse(x, y, 70, 16), NSColor(srgbRed: 0.3, green: 0.24, blue: 0.18, alpha: 1), line: 4)
            }
            c.setStrokeColor(NSColor(srgbRed: 0.28, green: 0.38, blue: 0.28, alpha: 1).cgColor); c.setLineWidth(3)
            for _ in 0..<140 {
                let x = CGFloat(rng.next() % 1920), y = CGFloat(rng.next() % 350)
                c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x - 3, y: y + 12)); c.strokePath()
            }
        }
    }

    // MARK: - Dungeon

    static let dungeonWallSize = CGSize(width: 1920, height: 840)

    static func dungeonWall() -> SKTexture {
        texture("dungeon-wall", dungeonWallSize, scale: 1) { c in
            let brick = NSColor(srgbRed: 0.36, green: 0.26, blue: 0.24, alpha: 1)
            stoneBlocks(c, CGRect(origin: .zero, size: dungeonWallSize), block: CGSize(width: 90, height: 46), fill: brick, seed: 19)
            // Arches (dark alcoves)
            for x in [330.0, 1590.0] {
                inked(c, gothicArch(CGRect(x: x - 150, y: 0, width: 300, height: 480)), NSColor(srgbRed: 0.1, green: 0.06, blue: 0.07, alpha: 1))
            }
            // A barred window high up, letting in the moon
            let w = CGRect(x: 880, y: 600, width: 160, height: 140)
            inked(c, rounded(w.insetBy(dx: -18, dy: -18), 10), brick.blended(withFraction: 0.3, of: .white)!)
            c.saveGState(); c.addPath(rounded(w, 8)); c.setBlendMode(.clear); c.fillPath(); c.restoreGState()
            c.setFillColor(NSColor(white: 0.1, alpha: 1).cgColor)
            for x in stride(from: w.minX + 26, to: w.maxX, by: 36) { c.fill(CGRect(x: x - 5, y: w.minY, width: 10, height: w.height)) }
            c.addPath(rounded(w, 8)); c.setStrokeColor(ink.cgColor); c.setLineWidth(6); c.strokePath()
            // Shackles on the wall
            c.setStrokeColor(NSColor(white: 0.15, alpha: 1).cgColor); c.setLineWidth(6)
            for x in [640.0, 760.0, 1160.0, 1280.0] {
                for y in stride(from: 560.0, to: 420, by: -22) { c.strokeEllipse(in: CGRect(x: x - 8, y: y - 12, width: 16, height: 22)) }
                c.setLineWidth(8); c.strokeEllipse(in: CGRect(x: x - 20, y: 380, width: 40, height: 40)); c.setLineWidth(6)
            }
            // Slime drips
            c.setFillColor(Spooky.slime.withAlphaComponent(0.55).cgColor)
            for x in [520.0, 1020.0, 1420.0, 1820.0] {
                c.fill(CGRect(x: x, y: 700, width: 10, height: 140))
                c.fillEllipse(in: CGRect(x: x - 4, y: 690, width: 18, height: 24))
            }
        }
    }

    static let dungeonFloorSize = CGSize(width: 1920, height: 330)

    static func dungeonFloor() -> SKTexture {
        texture("dungeon-floor", dungeonFloorSize, scale: 1) { c in
            stoneBlocks(c, CGRect(origin: .zero, size: dungeonFloorSize), block: CGSize(width: 160, height: 55), fill: NSColor(srgbRed: 0.24, green: 0.2, blue: 0.2, alpha: 1), seed: 23)
            // Straw scattered about and a drain grate
            var rng = SplitMix64(seed: 3)
            c.setStrokeColor(Costumes.straw.withAlphaComponent(0.8).cgColor); c.setLineWidth(3)
            for _ in 0..<120 {
                let x = CGFloat(rng.next() % 1920), y = CGFloat(rng.next() % 300)
                let a = CGFloat(rng.next() % 314) / 100
                c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x + cos(a) * 16, y: y + sin(a) * 6)); c.strokePath()
            }
            inked(c, ellipse(1500, 120, 70, 24), NSColor(white: 0.08, alpha: 1), line: 5)
            c.setStrokeColor(NSColor(white: 0.35, alpha: 1).cgColor); c.setLineWidth(5)
            for x in stride(from: 1450.0, through: 1550, by: 20) { c.move(to: CGPoint(x: x, y: 102)); c.addLine(to: CGPoint(x: x, y: 138)); c.strokePath() }
        }
    }

    static let cageSize = CGSize(width: 180, height: 300)

    /// A hanging cage (anchor at the top of its chain), empty: the skeleton inside is its own figure
    /// (`Critters.cagedSkeleton`) behind the bars.
    static func cage() -> SKTexture {
        texture("cage", cageSize) { c in
            c.setStrokeColor(ink.cgColor); c.setLineWidth(5)
            for y in stride(from: 300.0, to: 220, by: -22) { c.strokeEllipse(in: CGRect(x: 82, y: y - 22, width: 16, height: 24)) }
            // Back of the floor, so the skeleton has something to sit on
            c.addPath(ellipse(90, 18, 76, 14)); c.setFillColor(NSColor(white: 0.12, alpha: 1).cgColor); c.fillPath()
            // Bars
            let top = ellipse(90, 220, 76, 16), bottom = ellipse(90, 18, 76, 14)
            c.setStrokeColor(Spooky.iron.cgColor); c.setLineWidth(7)
            for x in stride(from: 20.0, through: 160, by: 23) { c.move(to: CGPoint(x: x, y: 18)); c.addLine(to: CGPoint(x: x, y: 220)); c.strokePath() }
            c.setStrokeColor(ink.cgColor); c.setLineWidth(3)
            for x in stride(from: 20.0, through: 160, by: 23) {
                c.move(to: CGPoint(x: x - 4, y: 18)); c.addLine(to: CGPoint(x: x - 4, y: 220)); c.strokePath()
                c.move(to: CGPoint(x: x + 4, y: 18)); c.addLine(to: CGPoint(x: x + 4, y: 220)); c.strokePath()
            }
            for p in [top, bottom] { c.addPath(p); c.setStrokeColor(ink.cgColor); c.setLineWidth(12); c.strokePath(); c.addPath(p); c.setStrokeColor(Spooky.iron.cgColor); c.setLineWidth(6); c.strokePath() }
            let dome = CGMutablePath(); dome.move(to: CGPoint(x: 14, y: 220)); dome.addQuadCurve(to: CGPoint(x: 166, y: 220), control: CGPoint(x: 90, y: 290)); dome.closeSubpath()
            inked(c, dome, Spooky.iron, line: 5)
        }
    }

    static let rackSize = CGSize(width: 420, height: 220)

    /// The (comic) stretching rack: a wooden table with a big wheel, ropes and nobody on it.
    static func rack() -> SKTexture {
        texture("rack", rackSize) { c in
            for x in [40.0, 360.0] { inked(c, rounded(CGRect(x: x, y: 0, width: 24, height: 110), 4), Palette.woodDark, line: 4) }
            inked(c, rounded(CGRect(x: 10, y: 100, width: 400, height: 34), 6), Palette.wood)
            c.setStrokeColor(NSColor(white: 0, alpha: 0.35).cgColor); c.setLineWidth(3)
            for x in stride(from: 70.0, to: 400, by: 70) { c.move(to: CGPoint(x: x, y: 104)); c.addLine(to: CGPoint(x: x, y: 130)); c.strokePath() }
            // Wheel at the right
            inked(c, ellipse(370, 150, 46, 46), .clear, line: 9)
            c.addPath(ellipse(370, 150, 46, 46)); c.setStrokeColor(Palette.wood.cgColor); c.setLineWidth(5); c.strokePath()
            c.setStrokeColor(ink.cgColor); c.setLineWidth(6)
            for a in stride(from: 0.0, to: .pi, by: .pi / 3) {
                c.move(to: CGPoint(x: 370 + cos(a) * 52, y: 150 + sin(a) * 52)); c.addLine(to: CGPoint(x: 370 - cos(a) * 52, y: 150 - sin(a) * 52)); c.strokePath()
            }
            inked(c, ellipse(370, 150, 12, 12), Spooky.iron, line: 4)
            // Ropes
            c.setStrokeColor(Costumes.straw.cgColor); c.setLineWidth(5)
            c.move(to: CGPoint(x: 30, y: 134)); c.addQuadCurve(to: CGPoint(x: 120, y: 140), control: CGPoint(x: 70, y: 160)); c.strokePath()
            c.move(to: CGPoint(x: 330, y: 150)); c.addQuadCurve(to: CGPoint(x: 260, y: 140), control: CGPoint(x: 300, y: 170)); c.strokePath()
        }
    }

    static let tableSize = CGSize(width: 480, height: 190)
    /// Where feet go on the table top (texture y), and how far left/right of the middle they may stand.
    static let tableTopY: CGFloat = 132
    static let tableTopHalfWidth: CGFloat = 190

    /// A long wooden banquet table seen slightly from above, with a purple runner, candles, goblets and a
    /// plate of bones along the back edge (the front half is free to dance on).
    static func banquetTable() -> SKTexture {
        texture("banquet-table", tableSize) { c in
            // Back legs (shorter, darker), then the front ones.
            for x in [44.0, 412.0] { inked(c, rounded(CGRect(x: x, y: 30, width: 22, height: 100), 4), Palette.woodDark.blended(withFraction: 0.3, of: .black)!, line: 4) }
            for x in [22.0, 434.0] { inked(c, rounded(CGRect(x: x, y: 0, width: 26, height: 112), 4), Palette.woodDark, line: 4) }
            // Top: a slanted board, and its front edge.
            let top = CGMutablePath()
            top.move(to: CGPoint(x: 8, y: 116)); top.addLine(to: CGPoint(x: 472, y: 116))
            top.addLine(to: CGPoint(x: 452, y: 152)); top.addLine(to: CGPoint(x: 28, y: 152)); top.closeSubpath()
            inked(c, top, Palette.wood)
            c.setStrokeColor(NSColor(white: 0, alpha: 0.3).cgColor); c.setLineWidth(3)
            for y in [128.0, 140.0] { c.move(to: CGPoint(x: 30, y: y)); c.addLine(to: CGPoint(x: 450, y: y)); c.strokePath() }
            inked(c, rounded(CGRect(x: 6, y: 92, width: 468, height: 26), 5), Palette.woodDark)
            // Runner down the middle, hanging over the front.
            let runner = CGMutablePath()
            runner.move(to: CGPoint(x: 206, y: 152)); runner.addLine(to: CGPoint(x: 274, y: 152))
            runner.addLine(to: CGPoint(x: 280, y: 116)); runner.addLine(to: CGPoint(x: 280, y: 70))
            runner.addLine(to: CGPoint(x: 240, y: 84)); runner.addLine(to: CGPoint(x: 200, y: 70))
            runner.addLine(to: CGPoint(x: 200, y: 116)); runner.closeSubpath()
            inked(c, runner, NSColor(srgbRed: 0.42, green: 0.12, blue: 0.5, alpha: 1), line: 4)
            c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 204, y: 78)); c.addLine(to: CGPoint(x: 240, y: 90)); c.addLine(to: CGPoint(x: 276, y: 78)); c.strokePath()
            // Along the back edge: candles, goblets, a plate of bones.
            for x in [70.0, 410.0] {
                inked(c, rounded(CGRect(x: x - 8, y: 144, width: 16, height: 30), 3), NSColor(srgbRed: 0.95, green: 0.92, blue: 0.8, alpha: 1), line: 3)
                let f = CGMutablePath()
                f.move(to: CGPoint(x: x, y: 174)); f.addQuadCurve(to: CGPoint(x: x, y: 188), control: CGPoint(x: x + 9, y: 178))
                f.addQuadCurve(to: CGPoint(x: x, y: 174), control: CGPoint(x: x - 9, y: 178))
                inked(c, f, .systemOrange, line: 2)
            }
            for x in [150.0, 330.0] {
                let g = CGMutablePath()
                g.move(to: CGPoint(x: x - 10, y: 166)); g.addLine(to: CGPoint(x: x + 10, y: 166))
                g.addQuadCurve(to: CGPoint(x: x + 2, y: 152), control: CGPoint(x: x + 9, y: 154))
                g.addLine(to: CGPoint(x: x + 7, y: 144)); g.addLine(to: CGPoint(x: x - 7, y: 144)); g.addLine(to: CGPoint(x: x - 2, y: 152))
                g.addQuadCurve(to: CGPoint(x: x - 10, y: 166), control: CGPoint(x: x - 9, y: 154)); g.closeSubpath()
                inked(c, g, Palette.gold, line: 3)
            }
            inked(c, ellipse(240, 152, 30, 8), NSColor(white: 0.85, alpha: 1), line: 3)
            c.setStrokeColor(NSColor(white: 0.97, alpha: 1).cgColor); c.setLineWidth(6); c.setLineCap(.round)
            c.move(to: CGPoint(x: 222, y: 158)); c.addLine(to: CGPoint(x: 256, y: 162)); c.strokePath()
        }
    }

    static let ironMaidenSize = CGSize(width: 170, height: 330)

    static func ironMaiden() -> SKTexture {
        texture("iron-maiden", ironMaidenSize) { c in
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 30, y: 0)); body.addLine(to: CGPoint(x: 140, y: 0))
            body.addQuadCurve(to: CGPoint(x: 150, y: 230), control: CGPoint(x: 160, y: 120))
            body.addQuadCurve(to: CGPoint(x: 85, y: 326), control: CGPoint(x: 150, y: 320))
            body.addQuadCurve(to: CGPoint(x: 20, y: 230), control: CGPoint(x: 20, y: 320))
            body.addQuadCurve(to: CGPoint(x: 30, y: 0), control: CGPoint(x: 10, y: 120)); body.closeSubpath()
            inked(c, body, Spooky.iron)
            inked(c, ellipse(85, 250, 42, 50), NSColor(srgbRed: 0.5, green: 0.48, blue: 0.55, alpha: 1))
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 62, y: 256, width: 16, height: 10)); c.fillEllipse(in: CGRect(x: 92, y: 256, width: 16, height: 10))
            c.fill(CGRect(x: 72, y: 222, width: 26, height: 6))
            c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(5)
            c.move(to: CGPoint(x: 85, y: 10)); c.addLine(to: CGPoint(x: 85, y: 196)); c.strokePath()
            for y in [60.0, 130.0] { inked(c, ellipse(85, y, 10, 10), Palette.gold, line: 3) }
        }
    }

    // MARK: - Hell

    static let hellRocksSize = CGSize(width: 1920, height: 760)

    /// Jagged black rock spires in front of a red sky, with glowing lava cracks.
    static func hellRocks() -> SKTexture {
        texture("hell-rocks", hellRocksSize, scale: 1) { c in
            let basalt = NSColor(srgbRed: 0.16, green: 0.08, blue: 0.1, alpha: 1)
            let peaks: [(CGFloat, CGFloat, CGFloat)] = [(80, 640, 220), (330, 520, 200), (560, 700, 180), (1400, 680, 210), (1650, 560, 190), (1860, 720, 200)]
            for (x, h, w) in peaks {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: x - w, y: 0)); p.addLine(to: CGPoint(x: x - w * 0.4, y: h * 0.6)); p.addLine(to: CGPoint(x: x - w * 0.15, y: h * 0.55))
                p.addLine(to: CGPoint(x: x, y: h)); p.addLine(to: CGPoint(x: x + w * 0.2, y: h * 0.7)); p.addLine(to: CGPoint(x: x + w * 0.35, y: h * 0.75))
                p.addLine(to: CGPoint(x: x + w, y: 0)); p.closeSubpath()
                inked(c, p, basalt)
                c.setStrokeColor(NSColor.orange.cgColor); c.setLineWidth(4)
                c.move(to: CGPoint(x: x - w * 0.1, y: h * 0.5)); c.addLine(to: CGPoint(x: x + 10, y: h * 0.35)); c.addLine(to: CGPoint(x: x - 12, y: h * 0.2)); c.addLine(to: CGPoint(x: x + 14, y: 20)); c.strokePath()
            }
            // The devil's gate in the middle: horns on an arch
            let arch = gothicArch(CGRect(x: 800, y: 0, width: 320, height: 470))
            inked(c, arch.copy(strokingWithWidth: 60, lineCap: .butt, lineJoin: .miter, miterLimit: 10), basalt.blended(withFraction: 0.2, of: .red)!)
            for dir in [-1.0, 1.0] {
                let horn = CGMutablePath()
                horn.move(to: CGPoint(x: 960 + dir * 120, y: 420))
                horn.addQuadCurve(to: CGPoint(x: 960 + dir * 260, y: 620), control: CGPoint(x: 960 + dir * 250, y: 470))
                horn.addQuadCurve(to: CGPoint(x: 960 + dir * 60, y: 450), control: CGPoint(x: 960 + dir * 170, y: 470))
                horn.closeSubpath()
                inked(c, horn, NSColor(srgbRed: 0.85, green: 0.8, blue: 0.7, alpha: 1))
            }
            inked(c, ellipse(960, 520, 50, 44), Costumes.bone)
            c.setFillColor(NSColor.orange.cgColor)
            c.fillEllipse(in: CGRect(x: 926, y: 516, width: 24, height: 26)); c.fillEllipse(in: CGRect(x: 970, y: 516, width: 24, height: 26))
        }
    }

    static let hellGroundSize = CGSize(width: 1920, height: 340)

    /// The rock shelf the crew stands on, with lava glowing in its cracks.
    static func hellGround() -> SKTexture {
        texture("hell-ground", hellGroundSize, scale: 1) { c in
            let p = CGMutablePath()
            p.move(to: .zero); p.addLine(to: CGPoint(x: 0, y: 300))
            var rng = SplitMix64(seed: 66)
            for x in stride(from: 80.0, through: 1920, by: 80) { p.addLine(to: CGPoint(x: x, y: 290 + CGFloat(rng.next() % 40))) }
            p.addLine(to: CGPoint(x: 1920, y: 0)); p.closeSubpath()
            inked(c, p, NSColor(srgbRed: 0.2, green: 0.1, blue: 0.1, alpha: 1))
            c.saveGState(); c.addPath(p); c.clip()
            for _ in 0..<14 {
                var pt = CGPoint(x: CGFloat(rng.next() % 1920), y: CGFloat(rng.next() % 280))
                let crack = CGMutablePath(); crack.move(to: pt)
                for _ in 0..<4 { pt = pt + CGPoint(x: CGFloat(Int(rng.next() % 120) - 60), y: CGFloat(Int(rng.next() % 50) - 25)); crack.addLine(to: pt) }
                c.addPath(crack); c.setStrokeColor(NSColor.black.cgColor); c.setLineWidth(10); c.strokePath()
                c.addPath(crack); c.setStrokeColor(NSColor.orange.cgColor); c.setLineWidth(5); c.strokePath()
                c.addPath(crack); c.setStrokeColor(NSColor.yellow.cgColor); c.setLineWidth(1.5); c.strokePath()
            }
            c.restoreGState()
        }
    }

    static let bonePileSize = CGSize(width: 200, height: 90)

    static func bonePile() -> SKTexture {
        texture("bone-pile", bonePileSize) { c in
            c.setLineCap(.round)
            for (x0, y0, x1, y1) in [(20.0, 20.0, 150.0, 40.0), (40.0, 50.0, 170.0, 14.0), (70.0, 10.0, 120.0, 60.0)] {
                c.setStrokeColor(ink.cgColor); c.setLineWidth(16)
                c.move(to: CGPoint(x: x0, y: y0)); c.addLine(to: CGPoint(x: x1, y: y1)); c.strokePath()
                c.setStrokeColor(Costumes.bone.cgColor); c.setLineWidth(9)
                c.move(to: CGPoint(x: x0, y: y0)); c.addLine(to: CGPoint(x: x1, y: y1)); c.strokePath()
            }
            inked(c, ellipse(100, 46, 30, 28), Costumes.bone, line: 4)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 82, y: 44, width: 14, height: 14)); c.fillEllipse(in: CGRect(x: 104, y: 44, width: 14, height: 14))
        }
    }
}

// MARK: - The devil

extension ComicArt {
    static let devilRed = NSColor(srgbRed: 0.85, green: 0.12, blue: 0.1, alpha: 1)
    static let devilSize = CGSize(width: 300, height: 400)

    /// The devil's body and head (facing right): pot belly, horns, pointy ears, yellow eyes, a wicked grin and a goatee.
    static func devil() -> SKTexture {
        texture("devil", devilSize) { c in
            let belly = NSColor(srgbRed: 0.95, green: 0.4, blue: 0.3, alpha: 1)
            // Body
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 90, y: 10)); body.addLine(to: CGPoint(x: 210, y: 10))
            body.addCurve(to: CGPoint(x: 190, y: 230), control1: CGPoint(x: 270, y: 80), control2: CGPoint(x: 240, y: 200))
            body.addLine(to: CGPoint(x: 110, y: 230))
            body.addCurve(to: CGPoint(x: 90, y: 10), control1: CGPoint(x: 60, y: 200), control2: CGPoint(x: 40, y: 80))
            body.closeSubpath()
            inked(c, body, devilRed)
            inked(c, ellipse(165, 90, 62, 62), belly, line: 4)
            inked(c, rounded(CGRect(x: 80, y: 0, width: 140, height: 30), 10), NSColor(white: 0.12, alpha: 1)) // loincloth belt
            // Horns
            for (x, dir) in [(105.0, -1.0), (205.0, 1.0)] {
                let horn = CGMutablePath()
                horn.move(to: CGPoint(x: x - 18, y: 330))
                horn.addQuadCurve(to: CGPoint(x: x + dir * 40, y: 398), control: CGPoint(x: x + dir * 2, y: 380))
                horn.addQuadCurve(to: CGPoint(x: x + 18, y: 332), control: CGPoint(x: x + dir * 24, y: 350))
                horn.closeSubpath()
                inked(c, horn, NSColor(srgbRed: 0.95, green: 0.9, blue: 0.75, alpha: 1), line: 5)
            }
            // Ears
            for (x, dir) in [(80.0, -1.0), (232.0, 1.0)] {
                let ear = CGMutablePath()
                ear.move(to: CGPoint(x: x, y: 300)); ear.addLine(to: CGPoint(x: x + dir * 40, y: 318)); ear.addLine(to: CGPoint(x: x, y: 268)); ear.closeSubpath()
                inked(c, ear, devilRed, line: 5)
            }
            // Head
            inked(c, ellipse(158, 285, 82, 72), devilRed)
            // Goatee
            let beard = CGMutablePath()
            beard.move(to: CGPoint(x: 140, y: 232)); beard.addLine(to: CGPoint(x: 190, y: 232)); beard.addLine(to: CGPoint(x: 170, y: 180)); beard.closeSubpath()
            inked(c, beard, NSColor(white: 0.1, alpha: 1), line: 4)
            // Angry brows and yellow eyes
            for x in [130.0, 192.0] {
                inked(c, ellipse(x, 300, 18, 15), Palette.gold, line: 4)
                c.setFillColor(ink.cgColor); c.fill(CGRect(x: x - 2 + 4, y: 288, width: 6, height: 24))
                let brow = CGMutablePath()
                let inner: CGFloat = x < 160 ? 1 : -1
                brow.move(to: CGPoint(x: x - 24 * inner, y: 330)); brow.addLine(to: CGPoint(x: x + 22 * inner, y: 316))
                c.addPath(brow); c.setStrokeColor(ink.cgColor); c.setLineWidth(9); c.strokePath()
            }
            // Grin with fangs
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: 112, y: 262)); mouth.addQuadCurve(to: CGPoint(x: 220, y: 268), control: CGPoint(x: 170, y: 214)); mouth.closeSubpath()
            inked(c, mouth, NSColor(srgbRed: 0.3, green: 0.02, blue: 0.05, alpha: 1), line: 4)
            c.setFillColor(NSColor.white.cgColor)
            for x in [136.0, 196.0] {
                let fang = CGMutablePath(); fang.move(to: CGPoint(x: x - 7, y: 262)); fang.addLine(to: CGPoint(x: x, y: 244)); fang.addLine(to: CGPoint(x: x + 7, y: 264)); fang.closeSubpath()
                c.addPath(fang); c.fillPath()
            }
        }
    }

    static let devilLegSize = CGSize(width: 70, height: 120)

    /// A goat leg ending in a black hoof (hip at the top).
    static func devilLeg() -> SKTexture {
        texture("devil-leg", devilLegSize) { c in
            let leg = CGMutablePath()
            leg.move(to: CGPoint(x: 14, y: 116)); leg.addLine(to: CGPoint(x: 56, y: 116))
            leg.addQuadCurve(to: CGPoint(x: 44, y: 40), control: CGPoint(x: 64, y: 70))
            leg.addLine(to: CGPoint(x: 46, y: 20)); leg.addLine(to: CGPoint(x: 24, y: 20))
            leg.addQuadCurve(to: CGPoint(x: 14, y: 116), control: CGPoint(x: 2, y: 70)); leg.closeSubpath()
            inked(c, leg, devilRed)
            let hoof = CGMutablePath()
            hoof.move(to: CGPoint(x: 18, y: 24)); hoof.addLine(to: CGPoint(x: 56, y: 24)); hoof.addLine(to: CGPoint(x: 62, y: 3)); hoof.addLine(to: CGPoint(x: 38, y: 3))
            hoof.addLine(to: CGPoint(x: 36, y: 12)); hoof.addLine(to: CGPoint(x: 32, y: 3)); hoof.addLine(to: CGPoint(x: 12, y: 3)); hoof.closeSubpath()
            inked(c, hoof, NSColor(white: 0.1, alpha: 1), line: 4)
        }
    }

    static let devilArmSize = CGSize(width: 60, height: 170)

    /// An arm hanging from the shoulder (top) with a clawed hand at the bottom.
    static func devilArm() -> SKTexture {
        texture("devil-arm", devilArmSize) { c in
            inked(c, rounded(CGRect(x: 16, y: 26, width: 28, height: 140), 14), devilRed)
            inked(c, ellipse(30, 24, 20, 20), devilRed, line: 5)
            c.setFillColor(NSColor.white.cgColor); c.setStrokeColor(ink.cgColor); c.setLineWidth(2)
            for x in [18.0, 30.0, 42.0] {
                let claw = CGMutablePath(); claw.move(to: CGPoint(x: x - 4, y: 8)); claw.addLine(to: CGPoint(x: x, y: -2 + 2)); claw.addLine(to: CGPoint(x: x + 4, y: 8)); claw.closeSubpath()
                c.addPath(claw); c.drawPath(using: .fillStroke)
            }
        }
    }

    static let tridentSize = CGSize(width: 110, height: 340)

    static func trident() -> SKTexture {
        texture("trident", tridentSize) { c in
            inked(c, rounded(CGRect(x: 48, y: 0, width: 14, height: 270), 6), Palette.woodDark, line: 4)
            let fork = CGMutablePath()
            fork.move(to: CGPoint(x: 14, y: 336)); fork.addLine(to: CGPoint(x: 24, y: 270)); fork.addLine(to: CGPoint(x: 86, y: 270)); fork.addLine(to: CGPoint(x: 96, y: 336))
            fork.addLine(to: CGPoint(x: 80, y: 300)); fork.addLine(to: CGPoint(x: 66, y: 290)); fork.addLine(to: CGPoint(x: 55, y: 340)); fork.addLine(to: CGPoint(x: 44, y: 290))
            fork.addLine(to: CGPoint(x: 30, y: 300)); fork.closeSubpath()
            inked(c, fork, Spooky.iron.blended(withFraction: 0.4, of: .white)!, line: 4)
            inked(c, rounded(CGRect(x: 26, y: 256, width: 58, height: 16), 6), Palette.gold, line: 4)
        }
    }

    static let devilTailSize = CGSize(width: 220, height: 120)

    /// A whippy tail with a spade tip (root at the right middle, curling out to the left).
    static func devilTail() -> SKTexture {
        texture("devil-tail", devilTailSize) { c in
            let t = CGMutablePath()
            t.move(to: CGPoint(x: 214, y: 50)); t.addCurve(to: CGPoint(x: 40, y: 70), control1: CGPoint(x: 150, y: -10), control2: CGPoint(x: 100, y: 120))
            c.addPath(t); c.setStrokeColor(ink.cgColor); c.setLineWidth(20); c.setLineCap(.round); c.strokePath()
            c.addPath(t); c.setStrokeColor(devilRed.cgColor); c.setLineWidth(10); c.strokePath()
            let spade = CGMutablePath()
            spade.move(to: CGPoint(x: 46, y: 70)); spade.addLine(to: CGPoint(x: 10, y: 104)); spade.addLine(to: CGPoint(x: 4, y: 62)); spade.addLine(to: CGPoint(x: 26, y: 46)); spade.closeSubpath()
            inked(c, spade, devilRed, line: 4)
        }
    }
}
