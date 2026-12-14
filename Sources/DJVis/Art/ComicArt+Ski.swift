import AppKit
import SpriteKit

/// Art for the Axamer Lizum act: the jagged Kalkkögel, snowfields, the Hoadl-Haus at the summit (2340 m),
/// the Olympia-Express funicular, the Olympic downhill, the snowpark and the après-ski bar at the valley station.
extension ComicArt {
    enum Ski {
        static func rgb(_ hex: Int) -> NSColor {
            NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
        static let snow = rgb(0xF7FBFF), shade = rgb(0xCFE0F2), deep = rgb(0xA9C3DE)
        static let lime = rgb(0xE9E4DA), limeDark = rgb(0xB7AFA3), limeShadow = rgb(0x8E877D)
        static let wood = rgb(0x8A5A32), woodDark = rgb(0x5E3A1E), red = rgb(0xE2412F), blue = rgb(0x2F6FD0)
    }

    private typealias K = Ski

    private static func kpath(_ pts: [(CGFloat, CGFloat)]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts.map { CGPoint(x: $0.0, y: $0.1) })
        p.closeSubpath()
        return p
    }

    private static func kline(_ c: CGContext, _ a: CGPoint, _ b: CGPoint, control: CGPoint? = nil, _ color: NSColor, _ width: CGFloat) {
        c.move(to: a)
        if let control { c.addQuadCurve(to: b, control: control) } else { c.addLine(to: b) }
        c.setStrokeColor(color.cgColor); c.setLineWidth(width); c.setLineCap(.round); c.strokePath()
    }

    private static func label(_ c: CGContext, _ text: String, at p: CGPoint, size: CGFloat, color: NSColor = .white) {
        let font = NSFont(name: "Impact", size: size) ?? NSFont.boldSystemFont(ofSize: size)
        let s = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
        let w = s.size().width
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
        s.draw(at: CGPoint(x: p.x - w / 2, y: p.y))
        NSGraphicsContext.restoreGraphicsState()
    }

    // MARK: - Mountains and snow

    static let kalkSize = CGSize(width: 1920, height: 760)

    /// The Kalkkögel: a jagged wall of pale limestone towers with snow on every ledge (0 day, 1 alpenglow).
    static func kalkkoegel(_ kind: Int) -> SKTexture {
        texture("ski-kalk-\(kind)", kalkSize, scale: 1) { c in
            let glow = kind == 1
            let rock = glow ? K.rgb(0xF0B9A8) : K.lime, dark = glow ? K.rgb(0xC07E78) : K.limeDark
            let peaks: [(CGFloat, CGFloat)] = [(0, 300), (90, 420), (150, 380), (230, 600), (290, 520), (350, 700), (410, 560), (470, 640), (560, 470),
                                               (650, 560), (720, 690), (780, 600), (850, 740), (930, 610), (990, 660), (1080, 500), (1170, 580),
                                               (1240, 720), (1310, 640), (1380, 700), (1450, 540), (1540, 600), (1620, 480), (1700, 560),
                                               (1790, 430), (1860, 500), (1920, 380)]
            let wall = CGMutablePath()
            wall.move(to: CGPoint(x: 0, y: 0))
            for p in peaks { wall.addLine(to: CGPoint(x: p.0, y: p.1)) }
            wall.addLine(to: CGPoint(x: 1920, y: 0))
            wall.closeSubpath()
            inked(c, wall, rock)
            c.saveGState(); c.addPath(wall); c.clip()
            // Shadowed flanks and gullies
            c.setFillColor(dark.cgColor)
            for i in stride(from: 1, to: peaks.count - 1, by: 2) {
                let p = peaks[i]
                c.addPath(kpath([(p.0, p.1), (p.0 + 40, p.1 - 140), (p.0 + 10, 0), (p.0 - 30, 0)]))
                c.fillPath()
            }
            // Snow on the ledges and in the gullies
            c.setFillColor(K.snow.cgColor)
            for (i, p) in peaks.enumerated() where i % 2 == 0 && i > 0 {
                c.fillEllipse(in: CGRect(x: p.0 - 50, y: p.1 - 110, width: 80, height: 22))
                c.fillEllipse(in: CGRect(x: p.0 - 20, y: p.1 - 220, width: 60, height: 18))
            }
            c.fill(CGRect(x: 0, y: 0, width: 1920, height: 150))
            for x in stride(from: CGFloat(0), to: 1920, by: 120) { c.fillEllipse(in: CGRect(x: x, y: 110, width: 160, height: 90)) }
            c.restoreGState()
        }
    }

    static let snowFloorSize = CGSize(width: 1920, height: 420)

    /// Packed snow with ski tracks and blue shadows; anchored bottom-centre.
    static func snowFloor(_ kind: Int) -> SKTexture {
        texture("ski-floor-\(kind)", snowFloorSize, scale: 1) { c in
            let top = CGMutablePath()
            top.move(to: CGPoint(x: -10, y: 0))
            top.addLine(to: CGPoint(x: -10, y: 330))
            for i in 0...10 { top.addQuadCurve(to: CGPoint(x: CGFloat(i) * 200, y: 330), control: CGPoint(x: CGFloat(i) * 200 - 100, y: 360)) }
            top.addLine(to: CGPoint(x: 1930, y: 0))
            top.closeSubpath()
            inked(c, top, kind == 1 ? K.rgb(0xE8EEF8) : K.snow)
            c.saveGState(); c.addPath(top); c.clip()
            c.setFillColor(K.shade.cgColor)
            for (x, y, w) in [(200.0, 260.0, 360.0), (900.0, 220.0, 420.0), (1500.0, 280.0, 380.0), (500.0, 80.0, 300.0), (1300.0, 60.0, 340.0)] {
                c.fillEllipse(in: CGRect(x: x, y: y, width: w, height: 40))
            }
            for i in 0..<6 {
                let x = CGFloat(i) * 330 + 60
                kline(c, CGPoint(x: x, y: 330), CGPoint(x: x + 260, y: 0), control: CGPoint(x: x + 200, y: 200), K.deep, 4)
                kline(c, CGPoint(x: x + 16, y: 330), CGPoint(x: x + 276, y: 0), control: CGPoint(x: x + 216, y: 200), K.deep, 4)
            }
            c.restoreGState()
        }
    }

    static let slopeSize = CGSize(width: 2000, height: 900)

    /// The downhill run: a wide snow band falling from the upper left to the lower right, with safety netting.
    static func slope() -> SKTexture {
        texture("ski-slope", slopeSize, scale: 1) { c in
            let band = kpath([(0, 900), (0, 600), (2000, 0), (2000, 260)])
            c.addPath(band); c.setFillColor(K.snow.cgColor); c.fillPath()
            c.saveGState(); c.addPath(band); c.clip()
            for i in 0..<8 {
                let x = CGFloat(i) * 260
                kline(c, CGPoint(x: x, y: 780 - x * 0.39), CGPoint(x: x + 220, y: 700 - (x + 220) * 0.39), control: CGPoint(x: x + 110, y: 720 - (x + 110) * 0.39), K.deep, 4)
            }
            c.restoreGState()
            c.addPath(band); c.setStrokeColor(ink.cgColor); c.setLineWidth(6); c.strokePath()
            // Red safety net along the lower edge
            for i in 0..<21 {
                let x = CGFloat(i) * 100, y = 600 - x * 0.3
                kline(c, CGPoint(x: x, y: y), CGPoint(x: x, y: y + 60), ink, 5)
            }
            kline(c, CGPoint(x: 0, y: 650), CGPoint(x: 2000, y: 50), K.red, 8)
            kline(c, CGPoint(x: 0, y: 620), CGPoint(x: 2000, y: 20), K.red, 5)
        }
    }

    // MARK: - Buildings

    static let skiHutSize = CGSize(width: 600, height: 420)
    /// Height of the hut's terrace (people dance there).
    static let hutTerrace: CGFloat = 96

    /// The summit hut: stone base, wooden upper floor, a sun terrace with umbrellas and its sign.
    static func hoadlHaus() -> SKTexture {
        texture("ski-hoadlhaus", skiHutSize) { c in
            inked(c, CGPath(rect: CGRect(x: 120, y: 90, width: 400, height: 120), transform: nil), K.rgb(0x9A9488))
            c.setFillColor(K.rgb(0x7A746A).cgColor)
            for (x, y) in [(150.0, 120.0), (260.0, 150.0), (380.0, 110.0), (460.0, 170.0), (200.0, 180.0)] { c.fillEllipse(in: CGRect(x: x, y: y, width: 46, height: 22)) }
            inked(c, CGPath(rect: CGRect(x: 130, y: 210, width: 380, height: 110), transform: nil), K.wood)
            for y in stride(from: CGFloat(230), to: 320, by: 22) { kline(c, CGPoint(x: 134, y: y), CGPoint(x: 506, y: y), K.woodDark, 3) }
            inked(c, kpath([(100, 316), (320, 400), (540, 316)]), K.rgb(0x5A5F6B))
            c.setFillColor(K.snow.cgColor)
            c.addPath(kpath([(120, 322), (320, 396), (520, 322), (500, 336), (320, 384), (140, 336)])); c.fillPath()
            for x in [CGFloat(190), 300, 410] {
                inked(c, CGPath(rect: CGRect(x: x, y: 236, width: 60, height: 54), transform: nil), K.rgb(0xFFE08A), line: 5)
                kline(c, CGPoint(x: x + 30, y: 236), CGPoint(x: x + 30, y: 290), ink, 4)
            }
            inked(c, CGPath(roundedRect: CGRect(x: 200, y: 330, width: 240, height: 44), cornerWidth: 8, cornerHeight: 8, transform: nil), K.woodDark, line: 4)
            label(c, "HOADL-HAUS 2340 m", at: CGPoint(x: 320, y: 336), size: 28)
            // Terrace with railing and two umbrellas
            inked(c, CGPath(rect: CGRect(x: 0, y: 60, width: 600, height: 36), transform: nil), K.wood)
            for x in stride(from: CGFloat(20), to: 600, by: 48) { kline(c, CGPoint(x: x, y: 96), CGPoint(x: x, y: 132), K.woodDark, 5) }
            kline(c, CGPoint(x: 4, y: 132), CGPoint(x: 596, y: 132), K.woodDark, 8)
            for (x, col) in [(CGFloat(60), K.red), (550, K.rgb(0xF2B630))] {
                kline(c, CGPoint(x: x, y: 96), CGPoint(x: x, y: 250), ink, 6)
                inked(c, kpath([(x - 70, 236), (x, 280), (x + 70, 236)]), col)
            }
        }
    }

    static let crossSize = CGSize(width: 140, height: 280)

    /// The summit cross with prayer flags and a little snow cap.
    static func summitCross() -> SKTexture {
        texture("ski-cross", crossSize) { c in
            inked(c, CGPath(rect: CGRect(x: 60, y: 0, width: 20, height: 270), transform: nil), K.rgb(0xC9A04A))
            inked(c, CGPath(rect: CGRect(x: 14, y: 180, width: 112, height: 20), transform: nil), K.rgb(0xC9A04A))
            c.setFillColor(K.snow.cgColor)
            c.fillEllipse(in: CGRect(x: 54, y: 262, width: 32, height: 14))
            for (i, col) in [K.red, K.rgb(0xF2B630), K.blue, K.rgb(0x2FA36B)].enumerated() {
                c.setFillColor(col.cgColor)
                c.fill(CGRect(x: 18 + CGFloat(i) * 26, y: 150 - CGFloat(i % 2) * 4, width: 20, height: 24))
            }
        }
    }

    static let funicularSize = CGSize(width: 380, height: 220)

    /// The Olympia-Express car, stepped to sit on its steep track (track rises to the right).
    static func funicular() -> SKTexture {
        texture("ski-funicular", funicularSize) { c in
            let body = kpath([(20, 40), (20, 120), (120, 120), (120, 150), (240, 150), (240, 180), (360, 180), (360, 100), (240, 40)])
            inked(c, body, K.red)
            c.setFillColor(K.snow.cgColor)
            c.fill(CGRect(x: 20, y: 64, width: 340, height: 10))
            for (x, y) in [(40.0, 80.0), (140.0, 110.0), (260.0, 140.0)] {
                inked(c, CGPath(roundedRect: CGRect(x: x, y: y, width: 80, height: 30), cornerWidth: 8, cornerHeight: 8, transform: nil), K.rgb(0x9FD8F5), line: 4)
            }
            label(c, "OLYMPIA-EXPRESS", at: CGPoint(x: 190, y: 44), size: 22)
            for x in [CGFloat(70), 300] { inked(c, ellipse(x, 30, 18, 18), K.rgb(0x31405C), line: 4) }
        }
    }

    static let skiStationSize = CGSize(width: 520, height: 380)

    /// The valley station of the Olympia-Express.
    static func valleyStation() -> SKTexture {
        texture("ski-station", skiStationSize) { c in
            inked(c, kpath([(20, 0), (20, 260), (500, 340), (500, 0)]), K.rgb(0xD9D2C6))
            inked(c, CGPath(rect: CGRect(x: 60, y: 0, width: 160, height: 180), transform: nil), K.rgb(0x31405C))
            for x in stride(from: CGFloat(260), to: 480, by: 70) {
                inked(c, CGPath(rect: CGRect(x: x, y: 120, width: 50, height: 90), transform: nil), K.rgb(0x9FD8F5), line: 4)
            }
            inked(c, CGPath(roundedRect: CGRect(x: 100, y: 280, width: 330, height: 50), cornerWidth: 8, cornerHeight: 8, transform: nil), K.red, line: 5)
            label(c, "OLYMPIA-EXPRESS", at: CGPoint(x: 265, y: 288), size: 32)
            c.setFillColor(K.snow.cgColor)
            c.addPath(kpath([(14, 256), (500, 336), (506, 350), (14, 270)])); c.fillPath()
        }
    }

    static let umbrellaBarSize = CGSize(width: 700, height: 520)
    /// Height of the bar counter top (folk dance on it).
    static let barTop: CGFloat = 150

    /// The après-ski umbrella bar: one giant red umbrella, a round wooden counter, string lights.
    static func umbrellaBar() -> SKTexture {
        texture("ski-bar", umbrellaBarSize) { c in
            inked(c, CGPath(rect: CGRect(x: 330, y: 150, width: 40, height: 300), transform: nil), K.woodDark)
            let roof = CGMutablePath()
            roof.move(to: CGPoint(x: 20, y: 400))
            roof.addQuadCurve(to: CGPoint(x: 680, y: 400), control: CGPoint(x: 350, y: 600))
            roof.closeSubpath()
            inked(c, roof, K.red)
            for i in 0..<6 {
                let x = 20 + CGFloat(i) * 132
                if i % 2 == 0 {
                    c.setFillColor(K.snow.cgColor)
                    c.addPath(kpath([(x, 400), (350, 500), (x + 66, 400)])); c.fillPath()
                }
            }
            c.addPath(roof); c.setStrokeColor(ink.cgColor); c.setLineWidth(6); c.strokePath()
            for i in 0..<12 {
                let x = 30 + CGFloat(i) * 56
                inked(c, ellipse(x, 388, 10, 12), [K.rgb(0xFFD53D), K.rgb(0xFF8FB8), K.rgb(0x7FD1AE)][i % 3], line: 3)
            }
            inked(c, CGPath(rect: CGRect(x: 60, y: 0, width: 580, height: 150), transform: nil), K.wood)
            for x in stride(from: CGFloat(90), to: 640, by: 60) { kline(c, CGPoint(x: x, y: 6), CGPoint(x: x, y: 144), K.woodDark, 4) }
            inked(c, CGPath(rect: CGRect(x: 40, y: 140, width: 620, height: 22), transform: nil), K.woodDark)
            inked(c, CGPath(roundedRect: CGRect(x: 230, y: 40, width: 240, height: 60), cornerWidth: 10, cornerHeight: 10, transform: nil), K.rgb(0xF2B630), line: 5)
            label(c, "SCHIRMBAR", at: CGPoint(x: 350, y: 50), size: 40, color: K.woodDark)
        }
    }

    // MARK: - Snowpark and run furniture

    static let skiKickerSize = CGSize(width: 520, height: 210)

    /// A big snow kicker (take-off on the right).
    static func kicker() -> SKTexture {
        texture("ski-kicker", skiKickerSize) { c in
            // The ramp curving up to the lip, a flat table and the shaded back side.
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 4, y: 4))
            p.addQuadCurve(to: CGPoint(x: 410, y: 178), control: CGPoint(x: 330, y: 8))
            p.addLine(to: CGPoint(x: 455, y: 180))
            p.addQuadCurve(to: CGPoint(x: 516, y: 4), control: CGPoint(x: 505, y: 120))
            p.closeSubpath()
            inked(c, p, K.shade)
            let face = CGMutablePath()
            face.move(to: CGPoint(x: 4, y: 4))
            face.addQuadCurve(to: CGPoint(x: 410, y: 178), control: CGPoint(x: 330, y: 8))
            face.addLine(to: CGPoint(x: 420, y: 4))
            face.closeSubpath()
            inked(c, face, K.snow, line: 5)
            // Ski tracks up the ramp, a red lip and blue marker dots along it
            for k in [CGFloat(40), 75] {
                let t = CGMutablePath()
                t.move(to: CGPoint(x: 160, y: 18 + k * 0.1)); t.addQuadCurve(to: CGPoint(x: 400, y: 172 - k * 0.6), control: CGPoint(x: 330, y: 30 + k * 0.3))
                c.addPath(t); c.setStrokeColor(K.deep.cgColor); c.setLineWidth(3); c.strokePath()
            }
            kline(c, CGPoint(x: 406, y: 180), CGPoint(x: 458, y: 182), K.red, 10)
            for x in [CGFloat(150), 250, 340] {
                c.setFillColor(K.rgb(0x2F6FE0).cgColor)
                c.fillEllipse(in: CGRect(x: x - 7, y: 6, width: 14, height: 14))
            }
        }
    }

    static let skiRailSize = CGSize(width: 560, height: 120)

    static func rail() -> SKTexture {
        texture("ski-rail", skiRailSize) { c in
            for x in [CGFloat(60), 280, 500] { inked(c, CGPath(rect: CGRect(x: x - 8, y: 0, width: 16, height: 90), transform: nil), K.rgb(0x55555F), line: 4) }
            inked(c, CGPath(roundedRect: CGRect(x: 10, y: 84, width: 540, height: 20), cornerWidth: 10, cornerHeight: 10, transform: nil), K.rgb(0xF2B630))
        }
    }

    static let skiBannerSize = CGSize(width: 820, height: 150)

    /// A start / finish banner between two poles.
    static func skiBanner(_ text: String, color: Int) -> SKTexture {
        texture("ski-banner-\(text)", skiBannerSize) { c in
            for x in [CGFloat(20), 800] { inked(c, CGPath(rect: CGRect(x: x - 8, y: 0, width: 16, height: 150), transform: nil), K.rgb(0x55555F), line: 4) }
            inked(c, CGPath(rect: CGRect(x: 30, y: 70, width: 760, height: 70), transform: nil), K.rgb(color))
            label(c, text, at: CGPoint(x: 410, y: 80), size: 44)
        }
    }

    static let skiGateSize = CGSize(width: 80, height: 170)

    /// A slalom gate: two poles with a flag panel (red or blue).
    static func gate(red: Bool) -> SKTexture {
        texture("ski-gate-\(red)", skiGateSize) { c in
            let col = red ? K.red : K.blue
            for x in [CGFloat(12), 68] { inked(c, CGPath(rect: CGRect(x: x - 5, y: 0, width: 10, height: 166), transform: nil), col, line: 3) }
            inked(c, CGPath(rect: CGRect(x: 12, y: 96, width: 56, height: 56), transform: nil), col, line: 4)
            c.setFillColor(NSColor.white.cgColor)
            c.fill(CGRect(x: 22, y: 118, width: 36, height: 10))
        }
    }

    static let scoreSize = CGSize(width: 90, height: 70)

    /// A judge's score card.
    static func scoreCard(_ score: String) -> SKTexture {
        texture("ski-score-\(score)", scoreSize) { c in
            inked(c, CGPath(rect: CGRect(x: 6, y: 6, width: 78, height: 58), transform: nil), NSColor.white, line: 4)
            label(c, score, at: CGPoint(x: 45, y: 12), size: 38, color: ink)
        }
    }

    static let skiSnowmanSize = CGSize(width: 150, height: 230)

    static func snowman() -> SKTexture {
        texture("ski-snowman", skiSnowmanSize) { c in
            inked(c, ellipse(75, 55, 60, 52), K.snow)
            inked(c, ellipse(75, 140, 44, 40), K.snow)
            inked(c, ellipse(75, 196, 30, 28), K.snow)
            inked(c, kpath([(75, 196), (115, 190), (75, 186)]), K.rgb(0xFF9A3C), line: 3)
            c.setFillColor(ink.cgColor)
            for (x, y) in [(66.0, 204.0), (84.0, 204.0), (75.0, 150.0), (75.0, 130.0)] { c.fillEllipse(in: CGRect(x: x - 5, y: y - 5, width: 10, height: 10)) }
            kline(c, CGPoint(x: 40, y: 222), CGPoint(x: 110, y: 222), K.red, 14)
        }
    }

    static let skiRackSize = CGSize(width: 260, height: 200)

    static func skiRack() -> SKTexture {
        texture("ski-rack", skiRackSize) { c in
            inked(c, CGPath(rect: CGRect(x: 10, y: 90, width: 240, height: 18), transform: nil), K.wood)
            for x in [CGFloat(20), 230] { inked(c, CGPath(rect: CGRect(x: x - 6, y: 0, width: 12, height: 100), transform: nil), K.woodDark, line: 3) }
            for i in 0..<6 {
                let x = 36 + CGFloat(i) * 36
                inked(c, CGPath(roundedRect: CGRect(x: x, y: 10, width: 14, height: 180), cornerWidth: 7, cornerHeight: 7, transform: nil),
                      [K.red, K.blue, K.rgb(0xF2B630), K.rgb(0x2FA36B)][i % 4], line: 3)
            }
        }
    }

    // MARK: - Gear

    static let skisSize = CGSize(width: 190, height: 34)

    /// Skis seen from the side (tips curl up at the front = right), or a snowboard.
    static func skis(board: Bool, _ kind: Int) -> SKTexture {
        texture("ski-gear-\(board)-\(kind % 4)", skisSize) { c in
            let col = [K.red, K.blue, K.rgb(0xF2B630), K.rgb(0x8A5BD1)][kind % 4]
            if board {
                inked(c, CGPath(roundedRect: CGRect(x: 6, y: 6, width: 178, height: 18), cornerWidth: 9, cornerHeight: 9, transform: nil), col, line: 4)
                c.setFillColor(NSColor.white.cgColor)
                c.fill(CGRect(x: 60, y: 12, width: 70, height: 6))
            } else {
                for dy in [CGFloat(4), 14] {
                    let p = CGMutablePath()
                    p.move(to: CGPoint(x: 4, y: dy))
                    p.addLine(to: CGPoint(x: 160, y: dy))
                    p.addQuadCurve(to: CGPoint(x: 186, y: dy + 16), control: CGPoint(x: 182, y: dy))
                    c.addPath(p); c.setStrokeColor(ink.cgColor); c.setLineWidth(12); c.setLineCap(.round); c.strokePath()
                    c.addPath(p); c.setStrokeColor(col.cgColor); c.setLineWidth(6); c.strokePath()
                }
            }
        }
    }
}
