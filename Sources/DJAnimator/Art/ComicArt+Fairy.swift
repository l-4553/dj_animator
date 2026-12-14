import AppKit
import DJAnimatorCore
import SpriteKit

/// Props and characters for the fairy-tale act ("Märchen"): Hänsel und Gretel, Rotkäppchen, Schneewittchen,
/// Rapunzel and the Bremer Stadtmusikanten, plus cameos (Froschkönig, Rumpelstilzchen, Frau Holle).
extension ComicArt {
    enum Fairy {
        static let ginger = NSColor(srgbRed: 0.76, green: 0.47, blue: 0.22, alpha: 1)
        static let gingerDark = NSColor(srgbRed: 0.52, green: 0.29, blue: 0.12, alpha: 1)
        static let choco = NSColor(srgbRed: 0.36, green: 0.2, blue: 0.11, alpha: 1)
        static let icing = NSColor(srgbRed: 1, green: 0.98, blue: 0.95, alpha: 1)
        static let candies: [NSColor] = [
            NSColor(srgbRed: 1, green: 0.4, blue: 0.65, alpha: 1), NSColor(srgbRed: 0.4, green: 0.85, blue: 0.75, alpha: 1),
            NSColor(srgbRed: 1, green: 0.85, blue: 0.2, alpha: 1), NSColor(srgbRed: 0.55, green: 0.45, blue: 1, alpha: 1),
            NSColor(srgbRed: 1, green: 0.3, blue: 0.25, alpha: 1), NSColor(srgbRed: 0.45, green: 0.85, blue: 0.3, alpha: 1),
        ]
        static let hoodRed = NSColor(srgbRed: 0.88, green: 0.1, blue: 0.12, alpha: 1)
        static let wolfFur = NSColor(srgbRed: 0.5, green: 0.52, blue: 0.58, alpha: 1)
        static let wolfLight = NSColor(srgbRed: 0.78, green: 0.79, blue: 0.82, alpha: 1)
        static let blonde = NSColor(srgbRed: 1, green: 0.82, blue: 0.3, alpha: 1)
        static let blondeDark = NSColor(srgbRed: 0.85, green: 0.6, blue: 0.15, alpha: 1)
        static let ebony = NSColor(srgbRed: 0.08, green: 0.06, blue: 0.08, alpha: 1)
        static let brownHair = NSColor(srgbRed: 0.45, green: 0.27, blue: 0.12, alpha: 1)
        static let tunics: [NSColor] = [
            NSColor(srgbRed: 0.85, green: 0.2, blue: 0.2, alpha: 1), NSColor(srgbRed: 0.2, green: 0.45, blue: 0.85, alpha: 1),
            NSColor(srgbRed: 0.2, green: 0.6, blue: 0.3, alpha: 1), NSColor(srgbRed: 0.95, green: 0.65, blue: 0.1, alpha: 1),
            NSColor(srgbRed: 0.55, green: 0.25, blue: 0.7, alpha: 1), NSColor(srgbRed: 0.5, green: 0.32, blue: 0.18, alpha: 1),
            NSColor(srgbRed: 0.1, green: 0.6, blue: 0.65, alpha: 1),
        ]
    }

    private static func line(_ c: CGContext, _ a: CGPoint, _ b: CGPoint, _ width: CGFloat, _ color: NSColor = ink) {
        c.setStrokeColor(color.cgColor); c.setLineWidth(width); c.setLineCap(.round)
        c.move(to: a); c.addLine(to: b); c.strokePath()
    }

    private static func poly(_ pts: [CGPoint]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts)
        p.closeSubpath()
        return p
    }

    // MARK: - Faces

    /// A drawn child's face (Gretel, Rotkäppchen, Rapunzel, Schneewittchen, Hänsel), the size of a crew face.
    static func kidFace(hair: NSColor, long: Bool, lips: Bool = false) -> SKTexture {
        texture("kid-face-\(hair.hashValue)-\(long)-\(lips)", faceSize) { c in
            let skin = Palette.skins[0]
            if long { blob(c, [ellipse(64, 50, 54, 52)], hair) }
            inked(c, ellipse(64, 60, 44, 48), skin)
            // Bangs
            let bangs = CGMutablePath()
            bangs.move(to: CGPoint(x: 18, y: 70))
            bangs.addCurve(to: CGPoint(x: 110, y: 70), control1: CGPoint(x: 20, y: 130), control2: CGPoint(x: 108, y: 130))
            bangs.addQuadCurve(to: CGPoint(x: 64, y: 84), control: CGPoint(x: 90, y: 76))
            bangs.addQuadCurve(to: CGPoint(x: 18, y: 70), control: CGPoint(x: 38, y: 76))
            inked(c, bangs, hair, line: 4)
            for x in [CGFloat(46), 82] {
                inked(c, ellipse(x, 60, 9, 11), .white, line: 3)
                c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: x - 4, y: 54, width: 8, height: 9))
            }
            c.setFillColor(NSColor(srgbRed: 1, green: 0.5, blue: 0.5, alpha: 0.6).cgColor)
            c.fillEllipse(in: CGRect(x: 26, y: 34, width: 16, height: 10)); c.fillEllipse(in: CGRect(x: 86, y: 34, width: 16, height: 10))
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: 50, y: 34)); mouth.addQuadCurve(to: CGPoint(x: 78, y: 34), control: CGPoint(x: 64, y: 18))
            mouth.closeSubpath()
            inked(c, mouth, lips ? NSColor(srgbRed: 0.85, green: 0.05, blue: 0.1, alpha: 1) : NSColor(srgbRed: 0.6, green: 0.1, blue: 0.12, alpha: 1), line: 3)
        }
    }

    // MARK: - Hänsel und Gretel

    static let gingerHouseSize = CGSize(width: 640, height: 620)

    /// The witch's house of bread and cake with sugar windows: gingerbread walls, chocolate roof full of
    /// sweets, icing on every edge, a candy-cane door.
    static func gingerbreadHouse() -> SKTexture {
        texture("gingerbread-house", gingerHouseSize) { c in
            let F = Fairy.self
            inked(c, CGRect(x: 440, y: 400, width: 62, height: 170).path, F.ginger)
            inked(c, rounded(CGRect(x: 432, y: 560, width: 78, height: 22), 10), F.icing, line: 4)
            // Walls
            let walls = CGRect(x: 96, y: 10, width: 448, height: 320)
            inked(c, walls.path, F.ginger)
            c.saveGState(); c.addPath(walls.path); c.clip()
            c.setStrokeColor(F.icing.cgColor); c.setLineWidth(6); c.setLineCap(.round)
            for y in stride(from: CGFloat(60), through: 300, by: 80) {
                let w = CGMutablePath()
                w.move(to: CGPoint(x: 96, y: y))
                var x: CGFloat = 96
                while x < 544 { w.addQuadCurve(to: CGPoint(x: x + 30, y: y), control: CGPoint(x: x + 15, y: y + 14)); x += 30 }
                c.addPath(w); c.strokePath()
            }
            c.restoreGState()
            outline(c, walls.path)
            // Gumdrops along the base
            for (i, x) in stride(from: CGFloat(118), to: 540, by: 44).enumerated() {
                inked(c, ellipse(x, 22, 15, 13), F.candies[i % F.candies.count], line: 3)
            }
            // Roof
            let roof = poly([CGPoint(x: 40, y: 300), CGPoint(x: 320, y: 606), CGPoint(x: 600, y: 300)])
            inked(c, roof, F.choco)
            c.saveGState(); c.addPath(roof); c.clip()
            var rng = SplitMix64(seed: 11)
            for row in 0..<7 {
                let y = 330 + CGFloat(row) * 40
                for col in 0..<14 {
                    let x = 60 + CGFloat(col) * 40 + (row % 2 == 0 ? 0 : 20)
                    let k = Int(rng.next() % UInt64(F.candies.count))
                    inked(c, ellipse(x, y, 13, 13), F.candies[k], line: 3)
                    c.setFillColor(NSColor(white: 1, alpha: 0.7).cgColor)
                    c.fillEllipse(in: CGRect(x: x - 7, y: y + 2, width: 6, height: 6))
                }
            }
            c.restoreGState()
            outline(c, roof)
            // Icing along the roof edges, dripping
            for (a, b) in [(CGPoint(x: 40, y: 300), CGPoint(x: 320, y: 606)), (CGPoint(x: 320, y: 606), CGPoint(x: 600, y: 300))] {
                for i in 0...14 {
                    let u = CGFloat(i) / 14
                    let p = CGPoint(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u)
                    inked(c, ellipse(p.x, p.y, 15, 13), F.icing, line: 3)
                    if i % 3 == 1 { inked(c, rounded(CGRect(x: p.x - 5, y: p.y - 34, width: 11, height: 30), 5), F.icing, line: 3) }
                }
            }
            for i in 0..<15 {
                let x = 46 + CGFloat(i) * 39
                inked(c, ellipse(x, 302, 16, 11), F.icing, line: 3)
            }
            // Sugar-glass windows
            for x in [CGFloat(150), 420] {
                let w = CGRect(x: x, y: 150, width: 80, height: 90)
                inked(c, rounded(w.insetBy(dx: -10, dy: -10), 14), F.icing, line: 4)
                inked(c, w.path, NSColor(srgbRed: 0.65, green: 0.9, blue: 1, alpha: 1), line: 4)
                line(c, CGPoint(x: w.midX, y: w.minY), CGPoint(x: w.midX, y: w.maxY), 7, F.icing)
                line(c, CGPoint(x: w.minX, y: w.midY), CGPoint(x: w.maxX, y: w.midY), 7, F.icing)
                outline(c, w.path, 3)
            }
            // Door with candy canes on both sides
            let door = CGMutablePath()
            door.move(to: CGPoint(x: 272, y: 10)); door.addLine(to: CGPoint(x: 272, y: 140))
            door.addArc(center: CGPoint(x: 320, y: 140), radius: 48, startAngle: .pi, endAngle: 0, clockwise: true)
            door.addLine(to: CGPoint(x: 368, y: 10)); door.closeSubpath()
            inked(c, door, NSColor(srgbRed: 1, green: 0.55, blue: 0.75, alpha: 1))
            inked(c, ellipse(352, 90, 8, 8), F.candies[2], line: 3)
            for x in [CGFloat(250), 390] {
                let cane = rounded(CGRect(x: x - 9, y: 10, width: 18, height: 190), 9)
                inked(c, cane, .white, line: 4)
                c.saveGState(); c.addPath(cane); c.clip()
                c.setStrokeColor(Palette.red.cgColor); c.setLineWidth(7)
                for y in stride(from: CGFloat(0), to: 220, by: 22) { c.move(to: CGPoint(x: x - 12, y: y)); c.addLine(to: CGPoint(x: x + 12, y: y + 14)); c.strokePath() }
                c.restoreGState()
                outline(c, cane, 4)
            }
            // Gingerbread heart above the door
            let heart = CGMutablePath()
            heart.move(to: CGPoint(x: 320, y: 214))
            heart.addCurve(to: CGPoint(x: 320, y: 282), control1: CGPoint(x: 260, y: 250), control2: CGPoint(x: 290, y: 310))
            heart.addCurve(to: CGPoint(x: 320, y: 214), control1: CGPoint(x: 350, y: 310), control2: CGPoint(x: 380, y: 250))
            inked(c, heart, Palette.red, line: 4)
        }
    }

    static let lollipopSize = CGSize(width: 90, height: 230)

    static func lollipop(_ kind: Int) -> SKTexture {
        texture("lollipop-\(kind)", lollipopSize) { c in
            inked(c, rounded(CGRect(x: 40, y: 2, width: 10, height: 150), 4), .white, line: 4)
            let col = Fairy.candies[kind % Fairy.candies.count]
            inked(c, ellipse(45, 180, 40, 40), col)
            c.setStrokeColor(NSColor.white.cgColor); c.setLineWidth(6)
            let s = CGMutablePath()
            for i in 0..<60 {
                let a = CGFloat(i) * 0.32, r = CGFloat(i) * 0.6
                let p = CGPoint(x: 45 + cos(a) * r, y: 180 + sin(a) * r)
                if i == 0 { s.move(to: p) } else { s.addLine(to: p) }
            }
            c.addPath(s); c.strokePath()
            outline(c, ellipse(45, 180, 40, 40), 5)
        }
    }

    static let candySize = CGSize(width: 96, height: 46)

    /// A wrapped bonbon.
    static func candy(_ kind: Int) -> SKTexture {
        texture("candy-\(kind)", candySize) { c in
            let col = Fairy.candies[kind % Fairy.candies.count]
            inked(c, poly([CGPoint(x: 30, y: 23), CGPoint(x: 4, y: 40), CGPoint(x: 4, y: 6)]), col, line: 4)
            inked(c, poly([CGPoint(x: 66, y: 23), CGPoint(x: 92, y: 40), CGPoint(x: 92, y: 6)]), col, line: 4)
            inked(c, ellipse(48, 23, 24, 18), col, line: 4)
            c.setFillColor(NSColor(white: 1, alpha: 0.75).cgColor)
            c.fillEllipse(in: CGRect(x: 36, y: 28, width: 12, height: 6))
        }
    }

    static let gingerManSize = CGSize(width: 100, height: 120)

    static func gingerbreadMan() -> SKTexture {
        texture("ginger-man", gingerManSize) { c in
            let F = Fairy.self
            blob(c, [ellipse(50, 92, 24, 24), rounded(CGRect(x: 28, y: 30, width: 44, height: 56), 18),
                     rounded(CGRect(x: 6, y: 58, width: 88, height: 20), 10),
                     rounded(CGRect(x: 26, y: 4, width: 18, height: 44), 9), rounded(CGRect(x: 56, y: 4, width: 18, height: 44), 9)], F.ginger, line: 5)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 40, y: 94, width: 7, height: 8)); c.fillEllipse(in: CGRect(x: 54, y: 94, width: 7, height: 8))
            c.setStrokeColor(F.icing.cgColor); c.setLineWidth(4); c.setLineCap(.round)
            let smile = CGMutablePath(); smile.move(to: CGPoint(x: 40, y: 84)); smile.addQuadCurve(to: CGPoint(x: 60, y: 84), control: CGPoint(x: 50, y: 74))
            c.addPath(smile); c.strokePath()
            for (x, y) in [(CGFloat(10), CGFloat(68)), (90, 68), (35, 12), (65, 12)] {
                c.move(to: CGPoint(x: x - 3, y: y - 6)); c.addQuadCurve(to: CGPoint(x: x - 3, y: y + 6), control: CGPoint(x: x + 4, y: y)); c.strokePath()
            }
            for (i, y) in [CGFloat(62), 46].enumerated() { inked(c, ellipse(50, y, 6, 6), F.candies[i], line: 2) }
        }
    }

    static let ovenSize = CGSize(width: 380, height: 360)

    /// The witch's clay baking oven: a brick dome with a dark mouth (the fire is a separate critter).
    static func bakeOven() -> SKTexture {
        texture("bake-oven", ovenSize) { c in
            let clay = NSColor(srgbRed: 0.75, green: 0.4, blue: 0.28, alpha: 1)
            inked(c, CGRect(x: 14, y: 4, width: 352, height: 70).path, Palette.stoneDark)
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: 34, y: 74))
            dome.addCurve(to: CGPoint(x: 346, y: 74), control1: CGPoint(x: 34, y: 390), control2: CGPoint(x: 346, y: 390))
            dome.closeSubpath()
            inked(c, dome, clay)
            c.saveGState(); c.addPath(dome); c.clip()
            c.setStrokeColor(NSColor(srgbRed: 0.5, green: 0.22, blue: 0.14, alpha: 1).cgColor); c.setLineWidth(3)
            for (i, y) in stride(from: CGFloat(104), to: 330, by: 34).enumerated() {
                c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: 380, y: y)); c.strokePath()
                for x in stride(from: CGFloat(i % 2 == 0 ? 50 : 80), to: 360, by: 60) {
                    c.move(to: CGPoint(x: x, y: y - 34)); c.addLine(to: CGPoint(x: x, y: y)); c.strokePath()
                }
            }
            c.restoreGState()
            outline(c, dome)
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: 112, y: 74)); mouth.addLine(to: CGPoint(x: 112, y: 160))
            mouth.addArc(center: CGPoint(x: 190, y: 160), radius: 78, startAngle: .pi, endAngle: 0, clockwise: true)
            mouth.addLine(to: CGPoint(x: 268, y: 74)); mouth.closeSubpath()
            inked(c, mouth, NSColor(srgbRed: 0.14, green: 0.05, blue: 0.03, alpha: 1))
            inked(c, rounded(CGRect(x: 160, y: 300, width: 60, height: 40), 6), Palette.stoneDark, line: 4)
        }
    }

    static let doveSize = CGSize(width: 90, height: 70)

    /// A little white bird pecking at the breadcrumbs (frame 1: head down).
    static func dove(frame: Int) -> SKTexture {
        texture("dove-\(frame)", doveSize) { c in
            let white = NSColor(white: 0.97, alpha: 1)
            line(c, CGPoint(x: 40, y: 18), CGPoint(x: 36, y: 2), 4, NSColor.systemOrange)
            line(c, CGPoint(x: 52, y: 18), CGPoint(x: 54, y: 2), 4, NSColor.systemOrange)
            inked(c, poly([CGPoint(x: 20, y: 34), CGPoint(x: 2, y: 52), CGPoint(x: 6, y: 26)]), white, line: 4)
            inked(c, ellipse(44, 32, 28, 18), white, line: 5)
            let head = frame == 0 ? CGPoint(x: 72, y: 50) : CGPoint(x: 76, y: 22)
            inked(c, ellipse(head.x, head.y, 13, 12), white, line: 4)
            inked(c, poly([CGPoint(x: head.x + 10, y: head.y + 4), CGPoint(x: head.x + 22, y: head.y - 2), CGPoint(x: head.x + 10, y: head.y - 6)]),
                  NSColor.systemOrange, line: 3)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: head.x, y: head.y + 1, width: 5, height: 5))
            let wing = CGMutablePath()
            wing.move(to: CGPoint(x: 26, y: 36)); wing.addQuadCurve(to: CGPoint(x: 58, y: 36), control: CGPoint(x: 44, y: 18))
            c.addPath(wing); c.setStrokeColor(ink.cgColor); c.setLineWidth(3); c.strokePath()
        }
    }

    static let crumbSize = CGSize(width: 22, height: 16)

    static func crumb() -> SKTexture {
        texture("crumb", crumbSize) { c in inked(c, ellipse(11, 8, 8, 5), NSColor(srgbRed: 0.85, green: 0.65, blue: 0.35, alpha: 1), line: 3) }
    }

    // MARK: - Cottages

    static let cottageSize = CGSize(width: 560, height: 500)
    /// Window rects in cottage-texture points (left, right) and the door.
    static let cottageWindows = [CGRect(x: 100, y: 140, width: 90, height: 90), CGRect(x: 370, y: 140, width: 90, height: 90)]
    static let cottageDoor = CGRect(x: 236, y: 0, width: 88, height: 170)

    /// A half-timbered house: 0 = Grandmother's (red roof, flower boxes), 1 = the seven dwarfs' (mossy roof,
    /// seven little window panes), 2 = the robbers' den (dark, lit windows).
    static func cottage(_ kind: Int) -> SKTexture {
        texture("cottage-\(kind)", cottageSize) { c in
            let wall = kind == 2 ? NSColor(srgbRed: 0.55, green: 0.5, blue: 0.45, alpha: 1) : NSColor(srgbRed: 0.98, green: 0.94, blue: 0.84, alpha: 1)
            let beam = kind == 2 ? NSColor(srgbRed: 0.25, green: 0.15, blue: 0.08, alpha: 1) : Palette.woodDark
            let roofCol: NSColor = [NSColor(srgbRed: 0.8, green: 0.25, blue: 0.15, alpha: 1), NSColor(srgbRed: 0.35, green: 0.55, blue: 0.25, alpha: 1),
                                    NSColor(srgbRed: 0.4, green: 0.32, blue: 0.2, alpha: 1)][kind % 3]
            inked(c, CGRect(x: 380, y: 330, width: 50, height: 140).path, Palette.stoneDark)
            let walls = CGRect(x: 60, y: 0, width: 440, height: 300)
            inked(c, walls.path, wall)
            // Timber frame
            c.saveGState(); c.addPath(walls.path); c.clip()
            c.setStrokeColor(beam.cgColor); c.setLineWidth(14)
            for x in [CGFloat(66), 210, 350, 494] { c.move(to: CGPoint(x: x, y: 0)); c.addLine(to: CGPoint(x: x, y: 300)); c.strokePath() }
            c.move(to: CGPoint(x: 60, y: 120)); c.addLine(to: CGPoint(x: 500, y: 120)); c.strokePath()
            c.move(to: CGPoint(x: 60, y: 252)); c.addLine(to: CGPoint(x: 500, y: 252)); c.strokePath()
            for (x0, x1) in [(CGFloat(66), CGFloat(210)), (350, 494)] {
                c.move(to: CGPoint(x: x0, y: 252)); c.addLine(to: CGPoint(x: (x0 + x1) / 2, y: 296)); c.addLine(to: CGPoint(x: x1, y: 252)); c.strokePath()
            }
            c.restoreGState()
            outline(c, walls.path)
            // Roof
            let roof = poly([CGPoint(x: 14, y: 280), CGPoint(x: 140, y: 480), CGPoint(x: 420, y: 480), CGPoint(x: 546, y: 280)])
            inked(c, roof, roofCol)
            c.saveGState(); c.addPath(roof); c.clip()
            c.setStrokeColor(roofCol.blended(withFraction: 0.35, of: .black)!.cgColor); c.setLineWidth(4)
            for y in stride(from: CGFloat(306), to: 480, by: 30) { c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: 560, y: y)); c.strokePath() }
            if kind == 1 {
                var rng = SplitMix64(seed: 3)
                for _ in 0..<30 {
                    let x = 60 + CGFloat(rng.next() % 440), y = 290 + CGFloat(rng.next() % 180)
                    c.setFillColor(NSColor(srgbRed: 0.2, green: 0.45, blue: 0.15, alpha: 1).cgColor)
                    c.fillEllipse(in: CGRect(x: x, y: y, width: 26, height: 14))
                }
            }
            c.restoreGState()
            outline(c, roof)
            // Windows
            for w in cottageWindows {
                let glass = kind == 2 ? NSColor(srgbRed: 1, green: 0.8, blue: 0.3, alpha: 1) : NSColor(srgbRed: 0.6, green: 0.82, blue: 0.95, alpha: 1)
                inked(c, w.path, glass)
                line(c, CGPoint(x: w.midX, y: w.minY), CGPoint(x: w.midX, y: w.maxY), 6, beam)
                line(c, CGPoint(x: w.minX, y: w.midY), CGPoint(x: w.maxX, y: w.midY), 6, beam)
                outline(c, w.path)
                if kind == 0 {
                    inked(c, CGRect(x: w.minX - 8, y: w.minY - 22, width: w.width + 16, height: 22).path, Palette.wood, line: 4)
                    for i in 0..<5 {
                        let x = w.minX + CGFloat(i) * w.width / 4
                        inked(c, ellipse(x, w.minY - 2, 9, 9), [Palette.red, NSColor.systemPink, Palette.gold][i % 3], line: 3)
                    }
                }
                // Shutters
                for sx in [w.minX - 26, w.maxX + 4] {
                    inked(c, CGRect(x: sx, y: w.minY, width: 22, height: w.height).path, kind == 1 ? NSColor(srgbRed: 0.2, green: 0.5, blue: 0.3, alpha: 1) : roofCol, line: 4)
                }
            }
            // Door
            let d = cottageDoor
            let door = CGMutablePath()
            door.move(to: CGPoint(x: d.minX, y: 0)); door.addLine(to: CGPoint(x: d.minX, y: d.maxY - d.width / 2))
            door.addArc(center: CGPoint(x: d.midX, y: d.maxY - d.width / 2), radius: d.width / 2, startAngle: .pi, endAngle: 0, clockwise: true)
            door.addLine(to: CGPoint(x: d.maxX, y: 0)); door.closeSubpath()
            inked(c, door, Palette.wood)
            for x in stride(from: d.minX + 22, to: d.maxX, by: 22) { line(c, CGPoint(x: x, y: 4), CGPoint(x: x, y: d.maxY - 20), 3) }
            inked(c, ellipse(d.maxX - 18, 80, 7, 7), Palette.gold, line: 3)
            if kind == 2 {
                // A crooked sign: the robbers' den
                inked(c, rounded(CGRect(x: 196, y: 196, width: 168, height: 46), 6), Palette.wood, line: 4)
                drawText(c, "RÄUBER", in: CGRect(x: 196, y: 196, width: 168, height: 46), size: 36, color: .white, stroke: 2)
            }
        }
    }

    static let flowerSize = CGSize(width: 70, height: 100)

    static func flower(_ kind: Int) -> SKTexture {
        texture("flower-\(kind)", flowerSize) { c in
            line(c, CGPoint(x: 35, y: 0), CGPoint(x: 35, y: 64), 5, Palette.leafDark)
            inked(c, ellipse(22, 26, 12, 6), Palette.leaf, line: 3)
            let col = [Palette.red, NSColor.systemYellow, NSColor(srgbRed: 0.6, green: 0.4, blue: 1, alpha: 1), NSColor.white, NSColor.systemPink][kind % 5]
            for i in 0..<6 {
                let a = CGFloat(i) / 6 * 2 * .pi
                inked(c, ellipse(35 + cos(a) * 16, 72 + sin(a) * 16, 12, 12), col, line: 3)
            }
            inked(c, ellipse(35, 72, 10, 10), Palette.gold, line: 3)
        }
    }

    static let meadowSize = CGSize(width: 1920, height: 420)

    /// A sunny meadow with a forest path.
    static func meadowGround(_ kind: Int) -> SKTexture {
        texture("meadow-\(kind)", meadowSize, scale: 1) { c in
            let grass = kind == 1 ? NSColor(srgbRed: 0.5, green: 0.72, blue: 0.4, alpha: 1) : NSColor(srgbRed: 0.4, green: 0.75, blue: 0.3, alpha: 1)
            let p = CGMutablePath()
            p.move(to: .zero); p.addLine(to: CGPoint(x: 0, y: 370))
            p.addCurve(to: CGPoint(x: 1920, y: 380), control1: CGPoint(x: 600, y: 410), control2: CGPoint(x: 1300, y: 340))
            p.addLine(to: CGPoint(x: 1920, y: 0)); p.closeSubpath()
            inked(c, p, grass)
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 820, y: 0)); path.addCurve(to: CGPoint(x: 1020, y: 372), control1: CGPoint(x: 880, y: 200), control2: CGPoint(x: 1120, y: 250))
            path.addLine(to: CGPoint(x: 1060, y: 370)); path.addCurve(to: CGPoint(x: 1180, y: 0), control1: CGPoint(x: 1200, y: 250), control2: CGPoint(x: 1080, y: 160))
            path.closeSubpath()
            inked(c, path, NSColor(srgbRed: 0.8, green: 0.66, blue: 0.45, alpha: 1), line: 4)
            var rng = SplitMix64(seed: 9)
            c.setStrokeColor(grass.blended(withFraction: 0.3, of: .black)!.cgColor); c.setLineWidth(3)
            for _ in 0..<200 {
                let x = CGFloat(rng.next() % 1920), y = CGFloat(rng.next() % 350)
                c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x - 4, y: y + 14)); c.strokePath()
                c.move(to: CGPoint(x: x + 6, y: y)); c.addLine(to: CGPoint(x: x + 10, y: y + 12)); c.strokePath()
            }
            for _ in 0..<70 {
                let x = CGFloat(rng.next() % 1920), y = CGFloat(rng.next() % 340)
                let col = [NSColor.white, NSColor.systemYellow, NSColor.systemPink, Palette.red][Int(rng.next() % 4)]
                c.setFillColor(col.cgColor); c.fillEllipse(in: CGRect(x: x, y: y, width: 9, height: 9))
            }
        }
    }

    // MARK: - Rotkäppchen

    static let wolfSize = CGSize(width: 420, height: 280)

    /// The big bad wolf, side view facing right. `granny` = in Grandmother's nightcap and glasses;
    /// `fat` = belly full (he swallowed someone).
    static func wolf(frame: Int, granny: Bool, fat: Bool) -> SKTexture {
        texture("wolf-\(frame)-\(granny)-\(fat)", wolfSize) { c in
            let F = Fairy.self
            let fur = F.wolfFur
            // Legs (far pair behind, near pair in front of the body)
            func leg(_ x: CGFloat, _ a: CGFloat, _ col: NSColor) {
                c.saveGState(); c.translateBy(x: x, y: 120); c.rotate(by: a)
                inked(c, rounded(CGRect(x: -13, y: -112, width: 26, height: 118), 12), col, line: 5)
                inked(c, ellipse(6, -110, 20, 10), col, line: 4)
                c.restoreGState()
            }
            let s: CGFloat = frame == 0 ? 0.35 : -0.35
            let far = fur.blended(withFraction: 0.3, of: .black)!
            leg(130, -s, far); leg(270, s, far)
            // Bushy tail
            let tail = CGMutablePath()
            tail.move(to: CGPoint(x: 90, y: 150))
            tail.addCurve(to: CGPoint(x: 10, y: 210), control1: CGPoint(x: 50, y: 140), control2: CGPoint(x: 6, y: 170))
            tail.addCurve(to: CGPoint(x: 96, y: 180), control1: CGPoint(x: 40, y: 220), control2: CGPoint(x: 70, y: 190))
            tail.closeSubpath()
            inked(c, tail, fur)
            // Body
            let ry: CGFloat = fat ? 82 : 56
            inked(c, ellipse(200, 140 + (fat ? 6 : 0), fat ? 132 : 120, ry), fur)
            inked(c, ellipse(210, 120 + (fat ? 0 : 6), fat ? 100 : 80, fat ? 52 : 26), F.wolfLight, line: 4)
            if granny {
                // Grandmother's nightgown over the back
                let gown = CGMutablePath()
                gown.move(to: CGPoint(x: 110, y: 120)); gown.addQuadCurve(to: CGPoint(x: 300, y: 130), control: CGPoint(x: 200, y: 240 + (fat ? 30 : 0)))
                gown.addLine(to: CGPoint(x: 290, y: 90)); gown.addQuadCurve(to: CGPoint(x: 116, y: 86), control: CGPoint(x: 200, y: 70))
                gown.closeSubpath()
                inked(c, gown, NSColor(srgbRed: 1, green: 0.88, blue: 0.92, alpha: 1), line: 4)
                c.saveGState(); c.addPath(gown); c.clip()
                c.setFillColor(NSColor.systemPink.cgColor)
                for x in stride(from: CGFloat(120), to: 300, by: 26) { for y in stride(from: CGFloat(90), to: 260, by: 26) {
                    c.fillEllipse(in: CGRect(x: x + (Int(y) % 52 == 0 ? 0 : 13), y: y, width: 8, height: 8)) } }
                c.restoreGState()
            }
            leg(160, s, fur); leg(290, -s, fur)
            // Head: ears, skull, long snout with a toothy grin
            inked(c, poly([CGPoint(x: 296, y: 200), CGPoint(x: 300, y: 270), CGPoint(x: 330, y: 214)]), fur)
            inked(c, poly([CGPoint(x: 322, y: 210), CGPoint(x: 344, y: 274), CGPoint(x: 356, y: 210)]), fur)
            inked(c, ellipse(326, 186, 50, 44), fur)
            let snout = CGMutablePath()
            snout.move(to: CGPoint(x: 340, y: 210)); snout.addLine(to: CGPoint(x: 410, y: 186))
            snout.addQuadCurve(to: CGPoint(x: 400, y: 156), control: CGPoint(x: 418, y: 166))
            snout.addLine(to: CGPoint(x: 330, y: 150)); snout.closeSubpath()
            inked(c, snout, F.wolfLight)
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: 336, y: 158)); mouth.addLine(to: CGPoint(x: 402, y: 160))
            mouth.addQuadCurve(to: CGPoint(x: 340, y: 128), control: CGPoint(x: 380, y: 124)); mouth.closeSubpath()
            inked(c, mouth, NSColor(srgbRed: 0.55, green: 0.05, blue: 0.1, alpha: 1), line: 4)
            for x in stride(from: CGFloat(346), to: 398, by: 12) {
                inked(c, poly([CGPoint(x: x, y: 160), CGPoint(x: x + 5, y: 146), CGPoint(x: x + 10, y: 160)]), .white, line: 2)
            }
            inked(c, ellipse(408, 182, 9, 8), ink, line: 2)
            inked(c, ellipse(336, 204, 12, 13), .systemYellow, line: 3)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 337, y: 198, width: 7, height: 10))
            line(c, CGPoint(x: 318, y: 222), CGPoint(x: 350, y: 214), 5)
            if granny {
                // Nightcap with frills and a bow, round glasses
                let cap = CGMutablePath()
                cap.move(to: CGPoint(x: 272, y: 196))
                cap.addCurve(to: CGPoint(x: 368, y: 214), control1: CGPoint(x: 270, y: 290), control2: CGPoint(x: 370, y: 290))
                cap.closeSubpath()
                inked(c, cap, .white, line: 4)
                for i in 0..<9 {
                    let u = CGFloat(i) / 8
                    inked(c, ellipse(272 + 96 * u, 196 + 18 * u, 9, 9), .white, line: 3)
                }
                inked(c, ellipse(296, 190, 14, 9), NSColor.systemPink, line: 3)
                c.setStrokeColor(ink.cgColor); c.setLineWidth(4)
                c.strokeEllipse(in: CGRect(x: 322, y: 190, width: 28, height: 28))
                line(c, CGPoint(x: 350, y: 204), CGPoint(x: 366, y: 198), 3)
            }
        }
    }

    static let redHoodSize = CGSize(width: 150, height: 240)
    /// Where the face sits in `redHoodBody` (center) and how tall it is.
    static let redHoodFace = CGPoint(x: 75, y: 178)

    /// Little Red Riding Hood, facing front: red cape with the hood up (behind the face), white apron,
    /// dark dress, white stockings.
    static func redHoodBody() -> SKTexture {
        texture("redhood-body", redHoodSize) { c in
            let F = Fairy.self
            for x in [CGFloat(56), 86] {
                inked(c, rounded(CGRect(x: x, y: 14, width: 16, height: 50), 7), .white, line: 4)
                inked(c, ellipse(x + 8, 12, 14, 9), ink, line: 2)
            }
            // Cape and hood
            inked(c, ellipse(75, 178, 50, 54), F.hoodRed)
            let cape = poly([CGPoint(x: 46, y: 150), CGPoint(x: 104, y: 150), CGPoint(x: 134, y: 56), CGPoint(x: 16, y: 56)])
            inked(c, cape, F.hoodRed)
            let dress = rounded(CGRect(x: 48, y: 56, width: 54, height: 90), 14)
            inked(c, dress, NSColor(srgbRed: 0.15, green: 0.2, blue: 0.4, alpha: 1))
            inked(c, rounded(CGRect(x: 56, y: 60, width: 38, height: 54), 10), .white, line: 4)
            inked(c, ellipse(75, 136, 8, 6), F.hoodRed, line: 3)
        }
    }

    /// The front rim of the hood, drawn over the face (crew or drawn), with the bow under the chin.
    static func redHoodRim() -> SKTexture {
        texture("redhood-rim", redHoodSize) { c in
            let F = Fairy.self
            let rim = CGMutablePath()
            rim.addArc(center: redHoodFace, radius: 46, startAngle: -0.35, endAngle: .pi + 0.35, clockwise: false)
            c.addPath(rim); c.setStrokeColor(ink.cgColor); c.setLineWidth(20); c.strokePath()
            c.addPath(rim); c.setStrokeColor(F.hoodRed.cgColor); c.setLineWidth(12); c.strokePath()
            inked(c, poly([CGPoint(x: 75, y: 134), CGPoint(x: 52, y: 146), CGPoint(x: 54, y: 122)]), F.hoodRed, line: 3)
            inked(c, poly([CGPoint(x: 75, y: 134), CGPoint(x: 98, y: 146), CGPoint(x: 96, y: 122)]), F.hoodRed, line: 3)
        }
    }

    static let basketSize = CGSize(width: 100, height: 90)

    /// Cake and wine for Grandmother, under a checkered cloth.
    static func basket() -> SKTexture {
        texture("basket", basketSize) { c in
            let handle = CGMutablePath()
            handle.addArc(center: CGPoint(x: 50, y: 40), radius: 36, startAngle: 0, endAngle: .pi, clockwise: false)
            c.addPath(handle); c.setStrokeColor(ink.cgColor); c.setLineWidth(10); c.strokePath()
            c.addPath(handle); c.setStrokeColor(Palette.wood.cgColor); c.setLineWidth(5); c.strokePath()
            inked(c, rounded(CGRect(x: 60, y: 30, width: 14, height: 44), 5), NSColor(srgbRed: 0.2, green: 0.45, blue: 0.2, alpha: 1), line: 3)
            let cloth = poly([CGPoint(x: 8, y: 44), CGPoint(x: 92, y: 44), CGPoint(x: 70, y: 58), CGPoint(x: 26, y: 60)])
            inked(c, cloth, .white, line: 3)
            c.saveGState(); c.addPath(cloth); c.clip(); c.setFillColor(Palette.red.cgColor)
            for x in stride(from: CGFloat(8), to: 92, by: 16) { c.fill(CGRect(x: x, y: 44, width: 8, height: 20)) }
            c.restoreGState()
            let b = CGMutablePath()
            b.move(to: CGPoint(x: 6, y: 46)); b.addLine(to: CGPoint(x: 94, y: 46)); b.addLine(to: CGPoint(x: 82, y: 4)); b.addLine(to: CGPoint(x: 18, y: 4)); b.closeSubpath()
            inked(c, b, NSColor(srgbRed: 0.8, green: 0.6, blue: 0.3, alpha: 1))
            c.saveGState(); c.addPath(b); c.clip()
            c.setStrokeColor(Palette.wood.cgColor); c.setLineWidth(3)
            for y in stride(from: CGFloat(12), to: 46, by: 10) { c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: 100, y: y)); c.strokePath() }
            c.restoreGState()
        }
    }

    static let stoneSize = CGSize(width: 60, height: 44)

    static func fieldStone() -> SKTexture {
        texture("field-stone", stoneSize) { c in inked(c, ellipse(30, 22, 26, 18), Palette.stone, line: 4) }
    }

    // MARK: - Schneewittchen

    static let dwarfBodySize = CGSize(width: 130, height: 140)
    /// Where the dwarf's face sits (center) in body-texture points.
    static let dwarfFace = CGPoint(x: 65, y: 128)

    /// A dwarf's short body: tunic, belt with a gold buckle, boots.
    static func dwarfBody(_ color: Int) -> SKTexture {
        texture("dwarf-body-\(color)", dwarfBodySize) { c in
            let tunic = Fairy.tunics[color % Fairy.tunics.count]
            for x in [CGFloat(40), 72] {
                inked(c, rounded(CGRect(x: x, y: 16, width: 18, height: 30), 6), NSColor(srgbRed: 0.3, green: 0.3, blue: 0.45, alpha: 1), line: 4)
                inked(c, ellipse(x + 12, 14, 18, 11), Palette.woodDark, line: 4)
            }
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 30, y: 40)); body.addLine(to: CGPoint(x: 100, y: 40))
            body.addQuadCurve(to: CGPoint(x: 92, y: 110), control: CGPoint(x: 112, y: 90))
            body.addLine(to: CGPoint(x: 38, y: 110)); body.addQuadCurve(to: CGPoint(x: 30, y: 40), control: CGPoint(x: 18, y: 90))
            body.closeSubpath()
            inked(c, body, tunic)
            inked(c, CGRect(x: 26, y: 56, width: 78, height: 13).path, Palette.woodDark, line: 4)
            inked(c, rounded(CGRect(x: 56, y: 53, width: 18, height: 19), 3), Palette.gold, line: 3)
            for x in [CGFloat(16), 114] { inked(c, ellipse(x, 66, 12, 12), Palette.skins[0], line: 4) }
        }
    }

    static let dwarfHeadSize = CGSize(width: 128, height: 128)

    /// A drawn dwarf face: big red nose, rosy cheeks, bushy brows and a long white beard.
    static func dwarfHead() -> SKTexture {
        texture("dwarf-head", dwarfHeadSize) { c in
            let skin = Palette.skins[0]
            inked(c, ellipse(64, 70, 42, 42), skin)
            for x in [CGFloat(46), 82] {
                c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: x - 5, y: 74, width: 10, height: 12))
                line(c, CGPoint(x: x - 12, y: 92), CGPoint(x: x + 12, y: 94), 7, NSColor(white: 0.9, alpha: 1))
            }
            c.setFillColor(NSColor(srgbRed: 1, green: 0.45, blue: 0.45, alpha: 0.7).cgColor)
            c.fillEllipse(in: CGRect(x: 24, y: 52, width: 18, height: 12)); c.fillEllipse(in: CGRect(x: 86, y: 52, width: 18, height: 12))
            inked(c, ellipse(64, 62, 15, 13), NSColor(srgbRed: 0.95, green: 0.55, blue: 0.5, alpha: 1), line: 4)
            drawBeard(c, CGRect(x: 14, y: 0, width: 100, height: 60))
        }
    }

    private static func drawBeard(_ c: CGContext, _ r: CGRect) {
        let beard = CGMutablePath()
        beard.move(to: CGPoint(x: r.minX, y: r.maxY))
        beard.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY), control: CGPoint(x: r.minX, y: r.minY + r.height * 0.2))
        beard.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY), control: CGPoint(x: r.maxX, y: r.minY + r.height * 0.2))
        beard.addQuadCurve(to: CGPoint(x: r.minX, y: r.maxY), control: CGPoint(x: r.midX, y: r.maxY - r.height * 0.45))
        beard.closeSubpath()
        inked(c, beard, NSColor(white: 0.95, alpha: 1), line: 5)
        c.setStrokeColor(NSColor(white: 0.7, alpha: 1).cgColor); c.setLineWidth(3)
        for i in 1..<5 {
            let x = r.minX + r.width * CGFloat(i) / 5
            c.move(to: CGPoint(x: x, y: r.maxY - r.height * 0.35)); c.addQuadCurve(to: CGPoint(x: r.midX + (x - r.midX) * 0.4, y: r.minY + 10), control: CGPoint(x: x, y: r.midY - 6)); c.strokePath()
        }
    }

    static let dwarfBeardSize = CGSize(width: 120, height: 90)

    /// The beard alone, worn under a crew face's mouth.
    static func dwarfBeard() -> SKTexture {
        texture("dwarf-beard", dwarfBeardSize) { c in drawBeard(c, CGRect(x: 8, y: 4, width: 104, height: 80)) }
    }

    static let dwarfCapSize = CGSize(width: 130, height: 130)

    /// A floppy pointed cap, its tip hanging to the side.
    static func dwarfCap(_ color: Int) -> SKTexture {
        texture("dwarf-cap-\(color)", dwarfCapSize) { c in
            let col = Fairy.tunics[(color + 3) % Fairy.tunics.count]
            let cap = CGMutablePath()
            cap.move(to: CGPoint(x: 16, y: 20))
            cap.addCurve(to: CGPoint(x: 96, y: 124), control1: CGPoint(x: 20, y: 100), control2: CGPoint(x: 60, y: 130))
            cap.addQuadCurve(to: CGPoint(x: 112, y: 62), control: CGPoint(x: 126, y: 100))
            cap.addQuadCurve(to: CGPoint(x: 114, y: 20), control: CGPoint(x: 100, y: 40))
            cap.closeSubpath()
            inked(c, cap, col)
            inked(c, ellipse(112, 58, 10, 10), .white, line: 3)
            inked(c, rounded(CGRect(x: 8, y: 6, width: 114, height: 26), 12), col.blended(withFraction: 0.25, of: .black)!)
        }
    }

    static let pickaxeSize = CGSize(width: 120, height: 130)

    /// Pickaxe, handle bottom center.
    static func pickaxe() -> SKTexture {
        texture("pickaxe", pickaxeSize) { c in
            inked(c, rounded(CGRect(x: 54, y: 0, width: 12, height: 116), 5), Palette.wood, line: 4)
            let head = CGMutablePath()
            head.move(to: CGPoint(x: 6, y: 94)); head.addQuadCurve(to: CGPoint(x: 114, y: 94), control: CGPoint(x: 60, y: 140))
            head.addQuadCurve(to: CGPoint(x: 6, y: 94), control: CGPoint(x: 60, y: 118))
            inked(c, head, ComicArt.Costumes.steel, line: 4)
        }
    }

    static let mountainsSize = CGSize(width: 1920, height: 640)
    /// The mine entrance's center x and base y in the mountains texture.
    static let mineMouth = CGPoint(x: 1600, y: 40)

    /// Behind the seven mountains: seven snow-capped peaks, and a mine entrance at the foot of one.
    static func sevenMountains() -> SKTexture {
        texture("seven-mountains", mountainsSize, scale: 1) { c in
            let peaks: [(CGFloat, CGFloat, CGFloat)] = [(150, 470, 260), (430, 600, 280), (700, 520, 250), (960, 630, 290),
                                                       (1230, 540, 260), (1500, 610, 280), (1790, 490, 260)]
            let back = NSColor(srgbRed: 0.45, green: 0.48, blue: 0.68, alpha: 1)
            for (i, (x, h, w)) in peaks.enumerated() {
                let col = i % 2 == 0 ? back : back.blended(withFraction: 0.15, of: .white)!
                let m = poly([CGPoint(x: x - w, y: 0), CGPoint(x: x, y: h), CGPoint(x: x + w, y: 0)])
                inked(c, m, col)
                // Shaded side
                c.saveGState(); c.addPath(m); c.clip()
                c.setFillColor(NSColor(white: 0, alpha: 0.12).cgColor)
                c.fill(poly([CGPoint(x: x, y: h), CGPoint(x: x + w, y: 0), CGPoint(x: x + 40, y: 0)]).boundingBox.intersection(CGRect(x: x, y: 0, width: w, height: h)))
                c.restoreGState()
                let cap = CGMutablePath()
                let k: CGFloat = 0.28
                cap.move(to: CGPoint(x: x - w * k, y: h * (1 - k)))
                cap.addLine(to: CGPoint(x: x, y: h)); cap.addLine(to: CGPoint(x: x + w * k, y: h * (1 - k)))
                for j in 0..<4 {
                    let u = CGFloat(j) / 3
                    cap.addLine(to: CGPoint(x: x + w * k - u * 2 * w * k, y: h * (1 - k) - (j % 2 == 0 ? 22 : 0)))
                }
                cap.closeSubpath()
                inked(c, cap, .white, line: 4)
                outline(c, m, 5)
            }
            // Mine entrance with timber frame
            let m = mineMouth
            let arch = CGMutablePath()
            arch.move(to: CGPoint(x: m.x - 90, y: m.y)); arch.addLine(to: CGPoint(x: m.x - 90, y: m.y + 110))
            arch.addArc(center: CGPoint(x: m.x, y: m.y + 110), radius: 90, startAngle: .pi, endAngle: 0, clockwise: true)
            arch.addLine(to: CGPoint(x: m.x + 90, y: m.y)); arch.closeSubpath()
            inked(c, arch, NSColor(srgbRed: 0.06, green: 0.05, blue: 0.08, alpha: 1))
            for x in [m.x - 96, m.x + 80] { inked(c, CGRect(x: x, y: 0, width: 18, height: m.y + 170).path, Palette.wood, line: 5) }
            inked(c, CGRect(x: m.x - 112, y: m.y + 160, width: 224, height: 22).path, Palette.wood, line: 5)
            line(c, CGPoint(x: m.x - 40, y: 0), CGPoint(x: m.x - 30, y: m.y + 40), 5, Palette.stoneDark)
            line(c, CGPoint(x: m.x + 40, y: 0), CGPoint(x: m.x + 30, y: m.y + 40), 5, Palette.stoneDark)
        }
    }

    static let appleSize = CGSize(width: 90, height: 96)

    /// A shiny apple; `poison` = the queen's apple, one half poison green.
    static func apple(poison: Bool) -> SKTexture {
        texture("apple-\(poison)", appleSize) { c in
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 45, y: 70))
            body.addCurve(to: CGPoint(x: 45, y: 6), control1: CGPoint(x: -10, y: 100), control2: CGPoint(x: 0, y: 6))
            body.addCurve(to: CGPoint(x: 45, y: 70), control1: CGPoint(x: 90, y: 6), control2: CGPoint(x: 100, y: 100))
            inked(c, body, Palette.red)
            if poison {
                c.saveGState(); c.addPath(body); c.clip()
                c.setFillColor(NSColor(srgbRed: 0.55, green: 0.9, blue: 0.2, alpha: 1).cgColor)
                c.fill(CGRect(x: 0, y: 0, width: 45, height: 96))
                c.restoreGState()
                outline(c, body, 5)
            }
            c.setFillColor(NSColor(white: 1, alpha: 0.7).cgColor)
            c.fillEllipse(in: CGRect(x: 58, y: 44, width: 12, height: 18))
            line(c, CGPoint(x: 45, y: 66), CGPoint(x: 50, y: 90), 6, Palette.woodDark)
            inked(c, ellipse(64, 84, 14, 7), Palette.leaf, line: 3)
        }
    }

    static let mirrorSize = CGSize(width: 320, height: 440)
    /// Size of the glass inside the frame.
    static let mirrorGlass = CGSize(width: 220, height: 320)

    /// The queen's magic mirror: an ornate golden oval frame (hollow), with a crown on top.
    static func magicMirror() -> SKTexture {
        texture("magic-mirror", mirrorSize) { c in
            let gold = Palette.gold, dark = NSColor(srgbRed: 0.75, green: 0.5, blue: 0.05, alpha: 1)
            let ring = CGMutablePath()
            ring.addEllipse(in: CGRect(x: 20, y: 20, width: 280, height: 380))
            ring.addEllipse(in: CGRect(x: 160 - mirrorGlass.width / 2, y: 210 - mirrorGlass.height / 2, width: mirrorGlass.width, height: mirrorGlass.height))
            c.addPath(ring); c.setFillColor(gold.cgColor); c.fillPath(using: .evenOdd)
            c.addPath(ring); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            for i in 0..<22 {
                let a = CGFloat(i) / 22 * 2 * .pi
                inked(c, ellipse(160 + cos(a) * 125, 210 + sin(a) * 175, 7, 7), dark, line: 2)
            }
            let crown = poly([CGPoint(x: 110, y: 380), CGPoint(x: 104, y: 432), CGPoint(x: 132, y: 408), CGPoint(x: 160, y: 438),
                              CGPoint(x: 188, y: 408), CGPoint(x: 216, y: 432), CGPoint(x: 210, y: 380)])
            inked(c, crown, gold)
            inked(c, ellipse(160, 398, 9, 9), Palette.red, line: 3)
            inked(c, ellipse(160, 26, 30, 16), gold)
        }
    }

    static func mirrorGlassTexture() -> SKTexture {
        texture("mirror-glass", mirrorGlass) { c in
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                               colors: [NSColor(srgbRed: 0.75, green: 0.9, blue: 1, alpha: 1).cgColor,
                                        NSColor(srgbRed: 0.25, green: 0.35, blue: 0.6, alpha: 1).cgColor] as CFArray, locations: [0, 1])!
            c.addEllipse(in: CGRect(origin: .zero, size: mirrorGlass)); c.clip()
            c.drawLinearGradient(g, start: CGPoint(x: 40, y: 320), end: CGPoint(x: 180, y: 0), options: [])
            c.setFillColor(NSColor(white: 1, alpha: 0.35).cgColor)
            c.fill(poly([CGPoint(x: 30, y: 200), CGPoint(x: 90, y: 300), CGPoint(x: 120, y: 300), CGPoint(x: 50, y: 170)]).boundingBox.insetBy(dx: 30, dy: 40))
        }
    }

    /// The spirit in the mirror (when no crew face is free): a pale, calm mask.
    static func mirrorSpirit() -> SKTexture {
        texture("mirror-spirit", faceSize) { c in
            inked(c, ellipse(64, 64, 42, 54), NSColor(srgbRed: 0.75, green: 0.95, blue: 0.85, alpha: 0.9), line: 4)
            for x in [CGFloat(46), 82] {
                let lid = CGMutablePath(); lid.move(to: CGPoint(x: x - 12, y: 76)); lid.addQuadCurve(to: CGPoint(x: x + 12, y: 76), control: CGPoint(x: x, y: 64))
                c.addPath(lid); c.setStrokeColor(ink.cgColor); c.setLineWidth(4); c.strokePath()
            }
            inked(c, ellipse(64, 36, 12, 7), NSColor(srgbRed: 0.3, green: 0.5, blue: 0.45, alpha: 1), line: 3)
        }
    }

    static let coffinSize = CGSize(width: 560, height: 260)

    /// The stand of Snow White's glass coffin, with a red velvet bed.
    static func coffinBase() -> SKTexture {
        texture("coffin-base", coffinSize) { c in
            for x in [CGFloat(70), 470] { inked(c, CGRect(x: x, y: 0, width: 24, height: 80).path, Palette.stoneDark) }
            inked(c, rounded(CGRect(x: 30, y: 70, width: 500, height: 34), 10), Palette.stone)
            inked(c, rounded(CGRect(x: 50, y: 100, width: 460, height: 22), 10), NSColor(srgbRed: 0.7, green: 0.08, blue: 0.15, alpha: 1), line: 4)
        }
    }

    /// The glass lid and walls, gold-edged, see-through.
    static func coffinGlass() -> SKTexture {
        texture("coffin-glass", coffinSize) { c in
            let box = rounded(CGRect(x: 40, y: 100, width: 480, height: 140), 30)
            c.addPath(box); c.setFillColor(NSColor(srgbRed: 0.7, green: 0.9, blue: 1, alpha: 0.28).cgColor); c.fillPath()
            c.addPath(box); c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(8); c.strokePath()
            c.addPath(box); c.setStrokeColor(ink.cgColor); c.setLineWidth(3); c.strokePath()
            line(c, CGPoint(x: 120, y: 210), CGPoint(x: 170, y: 230), 6, NSColor(white: 1, alpha: 0.8))
            line(c, CGPoint(x: 400, y: 130), CGPoint(x: 460, y: 160), 6, NSColor(white: 1, alpha: 0.7))
        }
    }

    static let princessSize = CGSize(width: 140, height: 220)
    static let princessFace = CGPoint(x: 70, y: 168)

    /// Snow White: hair black as ebony behind the head, a red-and-white dress with puffed sleeves.
    static func snowWhiteBody() -> SKTexture {
        texture("snowwhite-body", princessSize) { c in
            inked(c, ellipse(70, 160, 52, 56), Fairy.ebony)
            let skirt = poly([CGPoint(x: 44, y: 110), CGPoint(x: 96, y: 110), CGPoint(x: 130, y: 4), CGPoint(x: 10, y: 4)])
            inked(c, skirt, NSColor(srgbRed: 1, green: 0.9, blue: 0.5, alpha: 1))
            inked(c, rounded(CGRect(x: 44, y: 96, width: 52, height: 30), 8), NSColor(srgbRed: 0.15, green: 0.25, blue: 0.7, alpha: 1))
            for x in [CGFloat(36), 104] { inked(c, ellipse(x, 118, 15, 13), Palette.red, line: 4) }
        }
    }

    static let hairBowSize = CGSize(width: 90, height: 50)

    static func hairBow() -> SKTexture {
        texture("hair-bow", hairBowSize) { c in
            inked(c, poly([CGPoint(x: 45, y: 25), CGPoint(x: 6, y: 46), CGPoint(x: 6, y: 4)]), Palette.red, line: 4)
            inked(c, poly([CGPoint(x: 45, y: 25), CGPoint(x: 84, y: 46), CGPoint(x: 84, y: 4)]), Palette.red, line: 4)
            inked(c, ellipse(45, 25, 10, 10), Palette.red, line: 4)
        }
    }

    // MARK: - Rapunzel

    static let towerSize = CGSize(width: 460, height: 1080)
    /// The one window at the top (no door, no stairs), in tower-texture points.
    static let towerWindow = CGRect(x: 190, y: 720, width: 80, height: 104)

    static func tower() -> SKTexture {
        texture("rapunzel-tower", towerSize) { c in
            let stone = NSColor(srgbRed: 0.7, green: 0.66, blue: 0.62, alpha: 1)
            let shaft = CGRect(x: 120, y: 0, width: 220, height: 880)
            inked(c, shaft.path, stone)
            c.saveGState(); c.addPath(shaft.path); c.clip()
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                               colors: [NSColor(white: 0, alpha: 0).cgColor, NSColor(white: 0, alpha: 0.3).cgColor] as CFArray, locations: [0, 1])!
            c.drawLinearGradient(g, start: CGPoint(x: 220, y: 0), end: CGPoint(x: 340, y: 0), options: [])
            c.setStrokeColor(NSColor(srgbRed: 0.45, green: 0.42, blue: 0.4, alpha: 1).cgColor); c.setLineWidth(3)
            for (i, y) in stride(from: CGFloat(36), to: 880, by: 36).enumerated() {
                c.move(to: CGPoint(x: 120, y: y)); c.addLine(to: CGPoint(x: 340, y: y)); c.strokePath()
                for x in stride(from: CGFloat(i % 2 == 0 ? 150 : 175), to: 340, by: 52) {
                    c.move(to: CGPoint(x: x, y: y - 36)); c.addLine(to: CGPoint(x: x, y: y)); c.strokePath()
                }
            }
            c.restoreGState()
            outline(c, shaft.path)
            // Ivy climbing up
            var rng = SplitMix64(seed: 21)
            for _ in 0..<70 {
                let y = CGFloat(rng.next() % 420), x = 120 + CGFloat(rng.next() % 80) + y * 0.05
                inked(c, ellipse(x, y, 11, 8), Palette.leaf, line: 2.5)
            }
            for _ in 0..<40 {
                let y = CGFloat(rng.next() % 300), x = 300 + CGFloat(rng.next() % 44)
                inked(c, ellipse(x, y, 11, 8), Palette.leafDark, line: 2.5)
            }
            // Battlement ring and pointed roof
            inked(c, CGRect(x: 100, y: 860, width: 260, height: 40).path, stone)
            let roof = poly([CGPoint(x: 86, y: 896), CGPoint(x: 230, y: 1074), CGPoint(x: 374, y: 896)])
            inked(c, roof, NSColor(srgbRed: 0.55, green: 0.2, blue: 0.5, alpha: 1))
            c.saveGState(); c.addPath(roof); c.clip()
            c.setStrokeColor(NSColor(srgbRed: 0.35, green: 0.1, blue: 0.3, alpha: 1).cgColor); c.setLineWidth(4)
            for y in stride(from: CGFloat(920), to: 1080, by: 26) { c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: 460, y: y)); c.strokePath() }
            c.restoreGState()
            outline(c, roof)
            // The window
            let w = towerWindow
            let win = CGMutablePath()
            win.move(to: CGPoint(x: w.minX, y: w.minY)); win.addLine(to: CGPoint(x: w.minX, y: w.maxY - w.width / 2))
            win.addArc(center: CGPoint(x: w.midX, y: w.maxY - w.width / 2), radius: w.width / 2, startAngle: .pi, endAngle: 0, clockwise: true)
            win.addLine(to: CGPoint(x: w.maxX, y: w.minY)); win.closeSubpath()
            inked(c, win, NSColor(srgbRed: 0.2, green: 0.12, blue: 0.2, alpha: 1))
            inked(c, CGRect(x: w.minX - 14, y: w.minY - 16, width: w.width + 28, height: 18).path, stone, line: 4)
        }
    }

    static let braidSize = CGSize(width: 70, height: 760)

    /// Rapunzel's long golden braid (top = the window sill), with a bow at the end.
    static func braid() -> SKTexture {
        texture("braid", braidSize) { c in
            let F = Fairy.self
            for y in stride(from: CGFloat(760), to: 70, by: -32) {
                let l = ellipse(27, y - 16, 20, 22), r = ellipse(43, y - 32, 20, 22)
                inked(c, l, F.blonde, line: 4)
                inked(c, r, F.blondeDark.blended(withFraction: 0.5, of: F.blonde)!, line: 4)
            }
            let tuft = poly([CGPoint(x: 26, y: 70), CGPoint(x: 44, y: 70), CGPoint(x: 62, y: 4), CGPoint(x: 35, y: 18), CGPoint(x: 8, y: 4)])
            inked(c, tuft, F.blonde, line: 4)
            inked(c, rounded(CGRect(x: 18, y: 62, width: 34, height: 16), 6), NSColor.systemPink, line: 4)
        }
    }

    static let rapunzelSize = CGSize(width: 150, height: 170)

    /// Rapunzel at the window: shoulders with long golden hair around them.
    static func rapunzelBody() -> SKTexture {
        texture("rapunzel-body", rapunzelSize) { c in
            let F = Fairy.self
            inked(c, ellipse(75, 110, 64, 62), F.blonde)
            inked(c, rounded(CGRect(x: 25, y: 0, width: 100, height: 70), 30), NSColor(srgbRed: 0.65, green: 0.35, blue: 0.8, alpha: 1))
            inked(c, rounded(CGRect(x: 60, y: 40, width: 30, height: 34), 10), Palette.skins[0], line: 4)
        }
    }

    static let scissorsSize = CGSize(width: 150, height: 90)

    static func scissors(open: Bool) -> SKTexture {
        texture("scissors-\(open)", scissorsSize) { c in
            let a: CGFloat = open ? 0.3 : 0.04
            for s in [CGFloat(1), -1] {
                c.saveGState(); c.translateBy(x: 70, y: 45); c.rotate(by: s * a)
                inked(c, poly([CGPoint(x: 0, y: -6), CGPoint(x: 78, y: 0), CGPoint(x: 0, y: 6)]), ComicArt.Costumes.steel, line: 4)
                inked(c, ellipse(-38, s * 14, 22, 14), NSColor.clear, line: 6)
                c.addPath(ellipse(-38, s * 14, 22, 14)); c.setStrokeColor(Palette.red.cgColor); c.setLineWidth(5); c.strokePath()
                c.restoreGState()
            }
            inked(c, ellipse(70, 45, 6, 6), Palette.gold, line: 2)
        }
    }

    static let hedgeSize = CGSize(width: 640, height: 220)

    /// A thorn hedge full of roses.
    static func thornHedge() -> SKTexture {
        texture("thorn-hedge", hedgeSize) { c in
            blob(c, [ellipse(110, 90, 110, 90), ellipse(300, 110, 140, 105), ellipse(500, 90, 130, 88), rounded(CGRect(x: 10, y: 0, width: 620, height: 90), 20)],
                 NSColor(srgbRed: 0.12, green: 0.38, blue: 0.18, alpha: 1))
            var rng = SplitMix64(seed: 31)
            c.setStrokeColor(NSColor(srgbRed: 0.25, green: 0.15, blue: 0.08, alpha: 1).cgColor); c.setLineWidth(4)
            for _ in 0..<24 {
                let x = 40 + CGFloat(rng.next() % 560), y = 20 + CGFloat(rng.next() % 150)
                let p = CGMutablePath()
                p.move(to: CGPoint(x: x, y: y))
                p.addQuadCurve(to: CGPoint(x: x + 70, y: y + 10), control: CGPoint(x: x + 30, y: y + 40))
                c.addPath(p); c.strokePath()
                for k in 0..<3 {
                    let tx = x + 18 + CGFloat(k) * 18
                    c.move(to: CGPoint(x: tx, y: y + 18)); c.addLine(to: CGPoint(x: tx + 6, y: y + 30)); c.strokePath()
                }
            }
            for _ in 0..<16 {
                let x = 40 + CGFloat(rng.next() % 560), y = 30 + CGFloat(rng.next() % 160)
                inked(c, ellipse(x, y, 15, 14), Palette.red, line: 3)
                c.setStrokeColor(NSColor(srgbRed: 0.6, green: 0.05, blue: 0.1, alpha: 1).cgColor); c.setLineWidth(2.5)
                c.strokeEllipse(in: CGRect(x: x - 7, y: y - 6, width: 14, height: 12))
            }
        }
    }

    // MARK: - Bremer Stadtmusikanten (all facing right)

    static let donkeySize = CGSize(width: 330, height: 300)
    /// Height of the donkey's back (where the dog stands), at x ≈ 150.
    static let donkeyBack: CGFloat = 196

    static func donkey(_ mouth: Bool) -> SKTexture {
        texture("donkey-\(mouth)", donkeySize) { c in
            let fur = NSColor(srgbRed: 0.58, green: 0.55, blue: 0.55, alpha: 1)
            for x in [CGFloat(80), 210] {
                inked(c, rounded(CGRect(x: x, y: 8, width: 26, height: 120), 10), fur.blended(withFraction: 0.2, of: .black)!, line: 5)
            }
            let tail = CGMutablePath(); tail.move(to: CGPoint(x: 50, y: 170)); tail.addQuadCurve(to: CGPoint(x: 20, y: 80), control: CGPoint(x: 20, y: 150))
            c.addPath(tail); c.setStrokeColor(ink.cgColor); c.setLineWidth(6); c.strokePath()
            inked(c, ellipse(150, 150, 110, 52), fur)
            for x in [CGFloat(100), 230] {
                inked(c, rounded(CGRect(x: x, y: 8, width: 26, height: 120), 10), fur, line: 5)
                inked(c, rounded(CGRect(x: x - 2, y: 2, width: 30, height: 18), 5), NSColor(white: 0.2, alpha: 1), line: 4)
            }
            // Neck, head, long ears
            inked(c, poly([CGPoint(x: 220, y: 170), CGPoint(x: 260, y: 250), CGPoint(x: 290, y: 236), CGPoint(x: 258, y: 150)]), fur)
            inked(c, rounded(CGRect(x: 246, y: 206, width: 26, height: 88), 12), fur, line: 5)
            inked(c, rounded(CGRect(x: 272, y: 200, width: 24, height: 84), 12), fur, line: 5)
            let head = rounded(CGRect(x: 240, y: 170, width: 84, height: 64), 26)
            inked(c, head, fur)
            inked(c, rounded(CGRect(x: 290, y: 170, width: 38, height: 44), 16), NSColor(white: 0.85, alpha: 1), line: 4)
            if mouth { inked(c, rounded(CGRect(x: 296, y: 162, width: 30, height: 18), 8), NSColor(srgbRed: 0.55, green: 0.05, blue: 0.1, alpha: 1), line: 3) }
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 276, y: 208, width: 10, height: 12))
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 316, y: 194, width: 6, height: 6))
        }
    }

    static let dogSize = CGSize(width: 220, height: 170)
    static let dogBack: CGFloat = 110

    static func dog(_ mouth: Bool) -> SKTexture {
        texture("dog-\(mouth)", dogSize) { c in
            let fur = NSColor(srgbRed: 0.75, green: 0.5, blue: 0.25, alpha: 1)
            for x in [CGFloat(40), 130] { inked(c, rounded(CGRect(x: x, y: 4, width: 20, height: 70), 8), fur.blended(withFraction: 0.2, of: .black)!, line: 4) }
            let tail = CGMutablePath(); tail.move(to: CGPoint(x: 26, y: 100)); tail.addQuadCurve(to: CGPoint(x: 8, y: 150), control: CGPoint(x: 0, y: 110))
            c.addPath(tail); c.setStrokeColor(ink.cgColor); c.setLineWidth(10); c.strokePath()
            c.addPath(tail); c.setStrokeColor(fur.cgColor); c.setLineWidth(5); c.strokePath()
            inked(c, ellipse(96, 84, 76, 34), fur)
            for x in [CGFloat(56), 146] { inked(c, rounded(CGRect(x: x, y: 4, width: 20, height: 70), 8), fur, line: 4) }
            inked(c, ellipse(170, 120, 34, 30), fur)
            inked(c, rounded(CGRect(x: 182, y: 96, width: 36, height: 28), 12), fur.blended(withFraction: 0.3, of: .white)!, line: 4)
            inked(c, ellipse(214, 118, 7, 6), ink, line: 2)
            if mouth { inked(c, ellipse(200, 94, 12, 8), NSColor(srgbRed: 0.85, green: 0.3, blue: 0.4, alpha: 1), line: 3) }
            inked(c, ellipse(150, 124, 14, 26), fur.blended(withFraction: 0.4, of: .black)!, line: 4)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 174, y: 124, width: 9, height: 11))
        }
    }

    static let catSize = CGSize(width: 160, height: 150)
    static let catBack: CGFloat = 76

    static func cat(_ mouth: Bool) -> SKTexture {
        texture("cat-\(mouth)", catSize) { c in
            let fur = NSColor(srgbRed: 0.25, green: 0.25, blue: 0.3, alpha: 1)
            let tail = CGMutablePath(); tail.move(to: CGPoint(x: 26, y: 60)); tail.addCurve(to: CGPoint(x: 20, y: 140), control1: CGPoint(x: -10, y: 80), control2: CGPoint(x: 40, y: 110))
            c.addPath(tail); c.setStrokeColor(ink.cgColor); c.setLineWidth(12); c.strokePath()
            c.addPath(tail); c.setStrokeColor(fur.cgColor); c.setLineWidth(6); c.strokePath()
            for x in [CGFloat(36), 96] { inked(c, rounded(CGRect(x: x, y: 2, width: 16, height: 50), 7), fur, line: 4) }
            inked(c, ellipse(70, 52, 52, 26), fur)
            inked(c, poly([CGPoint(x: 100, y: 112), CGPoint(x: 104, y: 146), CGPoint(x: 124, y: 120)]), fur, line: 4)
            inked(c, poly([CGPoint(x: 126, y: 120), CGPoint(x: 146, y: 146), CGPoint(x: 148, y: 108)]), fur, line: 4)
            inked(c, ellipse(124, 94, 32, 28), fur)
            for x in [CGFloat(112), 138] {
                inked(c, ellipse(x, 100, 8, 9), NSColor(srgbRed: 0.6, green: 1, blue: 0.3, alpha: 1), line: 2)
                c.setFillColor(ink.cgColor); c.fill(CGRect(x: x - 1.5, y: 93, width: 3, height: 14))
            }
            inked(c, poly([CGPoint(x: 120, y: 86), CGPoint(x: 130, y: 86), CGPoint(x: 125, y: 80)]), NSColor.systemPink, line: 2)
            if mouth { inked(c, ellipse(125, 74, 8, 7), NSColor(srgbRed: 0.85, green: 0.3, blue: 0.4, alpha: 1), line: 2) }
            line(c, CGPoint(x: 140, y: 82), CGPoint(x: 160, y: 88), 2, .white); line(c, CGPoint(x: 140, y: 78), CGPoint(x: 160, y: 76), 2, .white)
        }
    }

    static let roosterSize = CGSize(width: 140, height: 170)

    static func rooster(_ mouth: Bool) -> SKTexture {
        texture("rooster-\(mouth)", roosterSize) { c in
            for (i, col) in [NSColor(srgbRed: 0.1, green: 0.5, blue: 0.4, alpha: 1), NSColor(srgbRed: 0.1, green: 0.2, blue: 0.5, alpha: 1),
                             NSColor(srgbRed: 0.6, green: 0.2, blue: 0.1, alpha: 1)].enumerated() {
                let f = CGMutablePath()
                f.move(to: CGPoint(x: 44, y: 70))
                f.addQuadCurve(to: CGPoint(x: 4 + CGFloat(i) * 6, y: 150 - CGFloat(i) * 26), control: CGPoint(x: 0, y: 90 + CGFloat(i) * 10))
                f.addQuadCurve(to: CGPoint(x: 52, y: 84), control: CGPoint(x: 30, y: 100))
                inked(c, f, col, line: 4)
            }
            line(c, CGPoint(x: 64, y: 30), CGPoint(x: 60, y: 2), 5, NSColor.systemOrange)
            line(c, CGPoint(x: 80, y: 30), CGPoint(x: 84, y: 2), 5, NSColor.systemOrange)
            inked(c, ellipse(72, 60, 36, 32), NSColor(srgbRed: 0.85, green: 0.45, blue: 0.15, alpha: 1))
            inked(c, rounded(CGRect(x: 80, y: 64, width: 30, height: 60), 14), NSColor(srgbRed: 0.95, green: 0.7, blue: 0.2, alpha: 1))
            inked(c, ellipse(100, 128, 22, 20), NSColor(srgbRed: 0.95, green: 0.7, blue: 0.2, alpha: 1))
            inked(c, poly([CGPoint(x: 86, y: 144), CGPoint(x: 90, y: 166), CGPoint(x: 100, y: 150), CGPoint(x: 108, y: 168), CGPoint(x: 114, y: 146)]), Palette.red, line: 3)
            inked(c, ellipse(110, 104, 7, 11), Palette.red, line: 3)
            let beak = mouth ? poly([CGPoint(x: 118, y: 136), CGPoint(x: 140, y: 142), CGPoint(x: 120, y: 128), CGPoint(x: 140, y: 116), CGPoint(x: 118, y: 122)])
                             : poly([CGPoint(x: 118, y: 136), CGPoint(x: 138, y: 128), CGPoint(x: 118, y: 120)])
            inked(c, beak, Palette.gold, line: 3)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 102, y: 128, width: 8, height: 9))
        }
    }

    static let robberSize = CGSize(width: 150, height: 220)

    /// A robber running away (frames = legs), black eye mask, striped shirt, loot sack over the shoulder.
    static func robber(frame: Int) -> SKTexture {
        texture("robber-\(frame)", robberSize) { c in
            let s: CGFloat = frame == 0 ? 1 : -1
            for (x, a) in [(CGFloat(62), 0.5 * s), (88, -0.5 * s)] {
                c.saveGState(); c.translateBy(x: x, y: 70); c.rotate(by: a)
                inked(c, rounded(CGRect(x: -10, y: -66, width: 20, height: 70), 8), NSColor(srgbRed: 0.2, green: 0.2, blue: 0.25, alpha: 1), line: 4)
                inked(c, ellipse(8, -64, 16, 9), ink, line: 2)
                c.restoreGState()
            }
            let shirt = rounded(CGRect(x: 44, y: 66, width: 64, height: 76), 18)
            inked(c, shirt, .white)
            c.saveGState(); c.addPath(shirt); c.clip()
            c.setFillColor(ink.cgColor)
            for y in stride(from: CGFloat(70), to: 142, by: 16) { c.fill(CGRect(x: 40, y: y, width: 70, height: 8)) }
            c.restoreGState()
            outline(c, shirt, 5)
            // Sack
            inked(c, ellipse(40, 150, 38, 34), NSColor(srgbRed: 0.75, green: 0.6, blue: 0.4, alpha: 1))
            drawText(c, "$", in: CGRect(x: 20, y: 130, width: 40, height: 40), size: 34, color: Palette.gold, stroke: 2)
            inked(c, ellipse(84, 166, 30, 30), Palette.skins[1])
            inked(c, rounded(CGRect(x: 56, y: 166, width: 58, height: 16), 7), ink, line: 2)
            for x in [CGFloat(72), 98] { c.setFillColor(NSColor.white.cgColor); c.fillEllipse(in: CGRect(x: x - 5, y: 169, width: 10, height: 10)) }
            inked(c, ellipse(84, 146, 9, 5), NSColor(srgbRed: 0.5, green: 0.05, blue: 0.1, alpha: 1), line: 2) // screaming
            inked(c, poly([CGPoint(x: 50, y: 188), CGPoint(x: 118, y: 188), CGPoint(x: 108, y: 210), CGPoint(x: 62, y: 210)]), ink, line: 2)
        }
    }

    static let signpostSize = CGSize(width: 300, height: 320)

    static func signpost() -> SKTexture {
        texture("signpost", signpostSize) { c in
            inked(c, CGRect(x: 138, y: 0, width: 24, height: 290).path, Palette.wood)
            let a = poly([CGPoint(x: 30, y: 210), CGPoint(x: 250, y: 210), CGPoint(x: 290, y: 245), CGPoint(x: 250, y: 280), CGPoint(x: 30, y: 280)])
            inked(c, a, Palette.sail)
            drawText(c, "BREMEN", in: CGRect(x: 30, y: 214, width: 230, height: 62), size: 46, color: Palette.red, stroke: 2)
            let b = poly([CGPoint(x: 270, y: 120), CGPoint(x: 50, y: 120), CGPoint(x: 10, y: 150), CGPoint(x: 50, y: 180), CGPoint(x: 270, y: 180)])
            inked(c, b, Palette.sail)
            drawText(c, "3 KM", in: CGRect(x: 50, y: 122, width: 220, height: 56), size: 40, color: ink, stroke: 0)
        }
    }

    static let skylineSize = CGSize(width: 900, height: 340)

    /// Bremen far away: roofs, the cathedral's two spires and the town hall.
    static func bremenSkyline() -> SKTexture {
        texture("bremen-skyline", skylineSize) { c in
            let col = NSColor(srgbRed: 0.12, green: 0.12, blue: 0.25, alpha: 1)
            c.setFillColor(col.cgColor)
            var x: CGFloat = 0
            var rng = SplitMix64(seed: 41)
            while x < 900 {
                let w = 50 + CGFloat(rng.next() % 50), h = 70 + CGFloat(rng.next() % 70)
                c.fill(CGRect(x: x, y: 0, width: w, height: h))
                c.fill(poly([CGPoint(x: x, y: h), CGPoint(x: x + w / 2, y: h + 46), CGPoint(x: x + w, y: h)]).boundingBox.insetBy(dx: w * 0.2, dy: 0).offsetBy(dx: 0, dy: 0))
                x += w
            }
            for tx in [CGFloat(380), 470] {
                c.fill(CGRect(x: tx, y: 0, width: 56, height: 250))
                c.addPath(poly([CGPoint(x: tx - 4, y: 250), CGPoint(x: tx + 28, y: 336), CGPoint(x: tx + 60, y: 250)])); c.fillPath()
            }
            c.setFillColor(NSColor(srgbRed: 1, green: 0.85, blue: 0.4, alpha: 0.85).cgColor)
            for _ in 0..<30 { c.fill(CGRect(x: CGFloat(rng.next() % 880), y: 10 + CGFloat(rng.next() % 90), width: 8, height: 10)) }
        }
    }

    // MARK: - Cameos

    static let frogSize = CGSize(width: 140, height: 120)

    /// The frog king with his golden crown (frame 1: leaping). `faceless` = without the head (crew face).
    static func frogKing(frame: Int, faceless: Bool = false) -> SKTexture {
        texture("frog-\(frame)-\(faceless)", frogSize) { c in
            let g = NSColor(srgbRed: 0.3, green: 0.7, blue: 0.25, alpha: 1), light = NSColor(srgbRed: 0.75, green: 0.9, blue: 0.45, alpha: 1)
            if frame == 0 {
                inked(c, ellipse(30, 20, 26, 14), g, line: 4); inked(c, ellipse(110, 20, 26, 14), g, line: 4)
            } else {
                inked(c, rounded(CGRect(x: 0, y: 4, width: 50, height: 16), 8), g, line: 4)
                inked(c, rounded(CGRect(x: 90, y: 4, width: 50, height: 16), 8), g, line: 4)
            }
            inked(c, ellipse(70, 40, 46, 32), g)
            inked(c, ellipse(70, 34, 30, 18), light, line: 3)
            guard !faceless else { return }
            inked(c, ellipse(70, 72, 40, 28), g)
            for x in [CGFloat(50), 90] {
                inked(c, ellipse(x, 94, 14, 14), .white, line: 4)
                c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: x - 4, y: 90, width: 8, height: 9))
            }
            let m = CGMutablePath(); m.move(to: CGPoint(x: 44, y: 66)); m.addQuadCurve(to: CGPoint(x: 96, y: 66), control: CGPoint(x: 70, y: 50))
            c.addPath(m); c.setStrokeColor(ink.cgColor); c.setLineWidth(4); c.strokePath()
            let crown = poly([CGPoint(x: 52, y: 104), CGPoint(x: 50, y: 120), CGPoint(x: 60, y: 110), CGPoint(x: 70, y: 120),
                              CGPoint(x: 80, y: 110), CGPoint(x: 90, y: 120), CGPoint(x: 88, y: 104)])
            inked(c, crown, Palette.gold, line: 3)
        }
    }

    static let crownSize = CGSize(width: 100, height: 64)

    static func crown() -> SKTexture {
        texture("crown", crownSize) { c in
            let crown = poly([CGPoint(x: 10, y: 6), CGPoint(x: 6, y: 56), CGPoint(x: 30, y: 30), CGPoint(x: 50, y: 60),
                              CGPoint(x: 70, y: 30), CGPoint(x: 94, y: 56), CGPoint(x: 90, y: 6)])
            inked(c, crown, Palette.gold, line: 4)
            for (i, x) in [CGFloat(30), 50, 70].enumerated() { inked(c, ellipse(x, 16, 6, 6), [Palette.red, NSColor.systemBlue, NSColor.systemGreen][i], line: 2) }
        }
    }

    static let goldenBallSize = CGSize(width: 56, height: 56)

    static func goldenBall() -> SKTexture {
        texture("golden-ball", goldenBallSize) { c in
            inked(c, ellipse(28, 28, 24, 24), Palette.gold, line: 4)
            c.setFillColor(NSColor(white: 1, alpha: 0.75).cgColor); c.fillEllipse(in: CGRect(x: 14, y: 30, width: 12, height: 10))
        }
    }

    static let pillowSize = CGSize(width: 220, height: 130)

    /// Frau Holle's featherbed (shaken out of the clouds, it snows on earth).
    static func featherBed() -> SKTexture {
        texture("featherbed", pillowSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 14, y: 20)); p.addQuadCurve(to: CGPoint(x: 206, y: 20), control: CGPoint(x: 110, y: 0))
            p.addQuadCurve(to: CGPoint(x: 206, y: 110), control: CGPoint(x: 226, y: 65))
            p.addQuadCurve(to: CGPoint(x: 14, y: 110), control: CGPoint(x: 110, y: 130))
            p.addQuadCurve(to: CGPoint(x: 14, y: 20), control: CGPoint(x: -6, y: 65))
            inked(c, p, .white)
            c.saveGState(); c.addPath(p); c.clip()
            c.setStrokeColor(NSColor(srgbRed: 0.4, green: 0.6, blue: 0.95, alpha: 1).cgColor); c.setLineWidth(5)
            for x in stride(from: CGFloat(20), to: 220, by: 30) { c.move(to: CGPoint(x: x, y: 0)); c.addLine(to: CGPoint(x: x, y: 130)); c.strokePath() }
            for y in stride(from: CGFloat(20), to: 130, by: 30) { c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: 220, y: y)); c.strokePath() }
            c.restoreGState()
            outline(c, p)
        }
    }

    static let snowflakeSize = CGSize(width: 40, height: 40)

    static func snowflake() -> SKTexture {
        texture("snowflake", snowflakeSize) { c in
            c.setStrokeColor(NSColor.white.cgColor); c.setLineWidth(4); c.setLineCap(.round)
            for i in 0..<3 {
                let a = CGFloat(i) * .pi / 3
                c.move(to: CGPoint(x: 20 - cos(a) * 16, y: 20 - sin(a) * 16)); c.addLine(to: CGPoint(x: 20 + cos(a) * 16, y: 20 + sin(a) * 16)); c.strokePath()
            }
        }
    }
}

private extension CGRect {
    var path: CGPath { CGPath(rect: self, transform: nil) }
}
