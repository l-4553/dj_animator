import AppKit
import DJAnimatorCore
import SpriteKit

/// Art for the Tiefsee act: an original underwater town (a teapot house, a sunken grand piano, a stranded
/// submarine turned burger bar, a shell theatre) and its people. Wobbly rounded shapes, bold outlines,
/// bright printed patterns.
extension ComicArt {
    enum Sea {
        static func rgb(_ hex: Int) -> NSColor {
            NSColor(srgbRed: CGFloat(hex >> 16 & 255) / 255, green: CGFloat(hex >> 8 & 255) / 255, blue: CGFloat(hex & 255) / 255, alpha: 1)
        }
        static let sand = rgb(0xF4DFA0), sandDark = rgb(0xD9B86F)
        static let teal = rgb(0x1FA7A0), navy = rgb(0x1B3A6B), coral = rgb(0xFF6F61), pink = rgb(0xFF9EC7)
        static let purple = rgb(0x8A5BD1), lime = rgb(0xB5DB4B), orange = rgb(0xFF9A3C), yellow = rgb(0xFFD53D)
        static let cream = rgb(0xFFF6DC), porcelain = rgb(0xF2F7FF), brass = rgb(0xD9A441), red = rgb(0xE2412F)
        static let mahogany = rgb(0x7A2F22), spruce = rgb(0xE8B96A), hull = rgb(0xF2B632), tin = rgb(0xB9C6CF)
        static let skins: [NSColor] = [rgb(0x7FD1AE), rgb(0xFFB26B), rgb(0x9DB7F5), rgb(0xF58FA8), rgb(0xC9A7EB), rgb(0xF2DC6D), rgb(0x8FD3E8), rgb(0xE88D67)]
        static let cloth: [NSColor] = [rgb(0xE2412F), rgb(0x2F6FD0), rgb(0xFFD53D), rgb(0x8A5BD1), rgb(0x2FA36B), rgb(0xFF8FB8), rgb(0x31405C)]
        static let jelly: [NSColor] = [rgb(0xFF8AD1), rgb(0x8FE3FF), rgb(0xC6A1FF), rgb(0xFFD27A), rgb(0x9BFFC4)]
    }

    static func dark(_ c: NSColor, _ f: CGFloat = 0.25) -> NSColor { c.blended(withFraction: f, of: NSColor(srgbRed: 0.05, green: 0, blue: 0.15, alpha: 1)) ?? c }
    static func lite(_ c: NSColor, _ f: CGFloat = 0.35) -> NSColor { c.blended(withFraction: f, of: NSColor(srgbRed: 1, green: 1, blue: 1, alpha: 1)) ?? c }

    // MARK: - Drawing helpers

    private typealias P = (CGFloat, CGFloat)

    private static func pt(_ p: P) -> CGPoint { CGPoint(x: p.0, y: p.1) }

    /// A closed wobbly shape: the points pull the curve toward them.
    private static func soft(_ pts: [P]) -> CGPath {
        let p = CGMutablePath(), n = pts.count
        func mid(_ i: Int) -> CGPoint { CGPoint(x: (pts[i % n].0 + pts[(i + 1) % n].0) / 2, y: (pts[i % n].1 + pts[(i + 1) % n].1) / 2) }
        p.move(to: mid(n - 1))
        for i in 0..<n { p.addQuadCurve(to: mid(i), control: pt(pts[i])) }
        p.closeSubpath()
        return p
    }

    private static func poly(_ pts: [P]) -> CGPath {
        let p = CGMutablePath()
        p.addLines(between: pts.map(pt))
        p.closeSubpath()
        return p
    }

    private static func line(_ pts: [P]) -> CGPath {
        let p = CGMutablePath()
        p.move(to: pt(pts[0]))
        guard pts.count > 2 else { p.addLine(to: pt(pts[1])); return p }
        for i in 1..<(pts.count - 1) {
            let end = i == pts.count - 2 ? pt(pts[i + 1]) : CGPoint(x: (pts[i].0 + pts[i + 1].0) / 2, y: (pts[i].1 + pts[i + 1].1) / 2)
            p.addQuadCurve(to: end, control: pt(pts[i]))
        }
        return p
    }

    private static func stroke(_ c: CGContext, _ pts: [P], _ color: NSColor = ink, _ width: CGFloat = 4) {
        c.addPath(line(pts)); c.setStrokeColor(color.cgColor); c.setLineWidth(width); c.strokePath()
    }

    /// A tube: a thick colored line with an ink outline.
    private static func tube(_ c: CGContext, _ pts: [P], _ color: NSColor, _ width: CGFloat, line l: CGFloat = 5) {
        stroke(c, pts, ink, width + l * 2)
        stroke(c, pts, color, width)
    }

    private static func dot(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat? = nil, _ color: NSColor) {
        c.setFillColor(color.cgColor)
        c.fillEllipse(in: CGRect(x: x - rx, y: y - (ry ?? rx), width: rx * 2, height: (ry ?? rx) * 2))
    }

    /// Fills `path`, lets `inside` paint clipped to it, then draws the outline on top.
    private static func filled(_ c: CGContext, _ path: CGPath, _ color: NSColor, line l: CGFloat = inkWidth, _ inside: () -> Void) {
        c.addPath(path); c.setFillColor(color.cgColor); c.fillPath()
        c.saveGState(); c.addPath(path); c.clip()
        inside()
        c.restoreGState()
        outline(c, path, l)
    }

    private static func bar(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ color: NSColor) {
        c.setFillColor(color.cgColor); c.fill(CGRect(x: x, y: y, width: w, height: h))
    }

    /// A bulgy cartoon eye, looking toward (dx, dy), with an optional heavy lid.
    private static func eye(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, look: P = (0, 0), lid: NSColor? = nil, droop: CGFloat = 0.45) {
        let ball = ellipse(x, y, r, r * 1.08)
        filled(c, ball, .white, line: max(2.5, r * 0.18)) {
            dot(c, x + look.0 * r * 0.4, y + look.1 * r * 0.4, r * 0.42, nil, ink)
            dot(c, x + look.0 * r * 0.4 + r * 0.14, y + look.1 * r * 0.4 + r * 0.16, r * 0.13, nil, .white)
            if let lid {
                bar(c, x - r * 1.2, y + r * 1.1 - r * 2.2 * droop, r * 2.4, r * 2.4 * droop, lid)
                stroke(c, [(x - r * 1.2, y + r * 1.1 - r * 2.2 * droop), (x + r * 1.2, y + r * 1.1 - r * 2.2 * droop)], ink, max(2.5, r * 0.16))
            }
        }
    }

    private static func blossom(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: NSColor, petals: Int = 5) {
        for i in 0..<petals {
            let a = CGFloat(i) / CGFloat(petals) * 2 * .pi + x
            dot(c, x + cos(a) * r * 0.55, y + sin(a) * r * 0.55, r * 0.42, nil, color)
        }
        dot(c, x, y, r * 0.26, nil, Sea.yellow)
    }

    /// Random but repeatable numbers for specks and pebbles.
    private static func specks(_ seed: UInt64, _ n: Int, _ draw: (CGFloat, CGFloat, CGFloat) -> Void) {
        var rng = SplitMix64(seed: seed)
        for _ in 0..<n { draw(CGFloat(rng.nextDouble()), CGFloat(rng.nextDouble()), CGFloat(rng.nextDouble())) }
    }

    // MARK: - Crew costumes

    static func seaLook(_ costume: PirateNode.Costume, shirt: Int, skin: Int) -> Look {
        let s = Palette.skins[skin % Palette.skins.count]
        switch costume {
        case .diver:
            return Look(torso: diverTorso(), torsoSize: torsoSize, arm: diverArm(), leg: diverLeg(), hat: diverHelmet(), hatSize: diverHelmetSize, hatBrim: 0.12)
        case .merfolk:
            return Look(torso: merTorso(shirt, s, skin), torsoSize: dressSize, arm: merArm(s, skin), leg: merLeg(shirt), hat: coralCrown(shirt),
                        hatSize: coralCrownSize, hatBrim: 0.12)
        case .lobster:
            return Look(torso: lobsterTorso(), torsoSize: torsoSize, arm: lobsterArm(), leg: lobsterLeg(), hat: lobsterHood(), hatSize: lobsterHoodSize, hatBrim: 0.14)
        case .snorkel:
            return Look(torso: touristTorso(shirt, s, skin), torsoSize: torsoSize, arm: touristArm(shirt, s, skin), leg: flipperLeg(s, skin),
                        hat: snorkelMask(), hatSize: snorkelMaskSize, hatBrim: 0.06)
        default:
            return Look(torso: sailorTorso(), torsoSize: torsoSize, arm: sailorArm(s, skin), leg: sailorLeg(), hat: sailorCapTexture(), hatSize: sailorCapSize, hatBrim: 0.17)
        }
    }

    private static func diverTorso() -> SKTexture {
        texture("sea-diver-torso", torsoSize) { c in
            let canvas = Sea.rgb(0xC9A66B)
            filled(c, shirtPath(), canvas) {
                bar(c, 0, 8, 84, 14, dark(canvas, 0.5))
                stroke(c, [(42, 22), (42, 62)], dark(canvas, 0.35), 3)
            }
            for x: CGFloat in [20, 42, 64] { inked(c, rounded(CGRect(x: x - 8, y: 7, width: 16, height: 17), 3), Sea.tin, line: 3) }
            filled(c, soft([(2, 66), (82, 66), (74, 94), (10, 94)]), Sea.brass, line: 5) { bar(c, 0, 84, 84, 5, lite(Sea.brass)) }
            for x: CGFloat in [18, 34, 50, 66] { dot(c, x, 75, 3.2, nil, ink) }
        }
    }

    private static func diverArm() -> SKTexture {
        texture("sea-diver-arm", armSize) { c in
            inked(c, ellipse(15, 14, 12, 11), Sea.rgb(0x7A5230))
            inked(c, rounded(CGRect(x: 4, y: 20, width: 22, height: 46), 10), Sea.rgb(0xC9A66B))
            inked(c, rounded(CGRect(x: 3, y: 20, width: 24, height: 9), 3), Sea.brass, line: 3)
        }
    }

    private static func diverLeg() -> SKTexture {
        texture("sea-diver-leg", legSize) { c in
            inked(c, rounded(CGRect(x: 6, y: 16, width: 20, height: 38), 7), Sea.rgb(0xC9A66B))
            inked(c, rounded(CGRect(x: 2, y: 3, width: 29, height: 20), 5), Sea.rgb(0x5E6672))
            bar(c, 5, 10, 23, 4, Sea.brass)
        }
    }

    static let diverHelmetSize = CGSize(width: 150, height: 106)
    /// The top half of a brass diving helmet, its window flipped open over the forehead.
    private static func diverHelmet() -> SKTexture {
        texture("sea-diver-helmet", diverHelmetSize) { c in
            inked(c, rounded(CGRect(x: 62, y: 84, width: 26, height: 18), 5), dark(Sea.brass), line: 4)
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: 12, y: 12))
            dome.addCurve(to: CGPoint(x: 138, y: 12), control1: CGPoint(x: 8, y: 122), control2: CGPoint(x: 142, y: 122))
            dome.closeSubpath()
            filled(c, dome, Sea.brass) {
                dot(c, 42, 66, 10, 18, lite(Sea.brass, 0.6))
                bar(c, 0, 8, 150, 14, dark(Sea.brass, 0.3))
            }
            inked(c, ellipse(75, 52, 27, 22), dark(Sea.brass, 0.3), line: 5)
            filled(c, ellipse(75, 52, 18, 14), Sea.rgb(0x9FE3F2), line: 4) { stroke(c, [(62, 46), (76, 62)], .white, 5) }
            for x: CGFloat in [24, 46, 75, 104, 126] { dot(c, x, 15, 3, nil, ink) }
        }
    }

    private static func sailorTorso() -> SKTexture {
        texture("sea-sailor-torso", torsoSize) { c in
            filled(c, shirtPath(), .white) {
                for y: CGFloat in [30, 44, 58] { bar(c, 0, y, 84, 5, Sea.rgb(0x2F6FD0)) }
                bar(c, 0, 6, 84, 14, Sea.navy)
            }
            inked(c, poly([(4, 84), (80, 84), (62, 54), (42, 72), (22, 54)]), Sea.navy, line: 4)
            inked(c, poly([(42, 68), (30, 44), (42, 52), (54, 44)]), Sea.red, line: 3.5)
            dot(c, 42, 66, 5, nil, Sea.red)
        }
    }

    private static func sailorArm(_ skin: NSColor, _ key: Int) -> SKTexture {
        texture("sea-sailor-arm-\(key)", armSize) { c in
            inked(c, ellipse(15, 14, 11, 11), skin)
            inked(c, rounded(CGRect(x: 5, y: 20, width: 20, height: 46), 10), .white)
            inked(c, rounded(CGRect(x: 4, y: 20, width: 22, height: 11), 3), Sea.navy, line: 3)
        }
    }

    private static func sailorLeg() -> SKTexture {
        texture("sea-sailor-leg", legSize) { c in
            inked(c, poly([(9, 52), (23, 52), (29, 14), (3, 14)]), Sea.navy)
            inked(c, rounded(CGRect(x: 4, y: 3, width: 27, height: 14), 7), NSColor(white: 0.1, alpha: 1), line: 4)
        }
    }

    static let sailorCapSize = CGSize(width: 136, height: 88)
    static func sailorCapTexture() -> SKTexture {
        texture("sea-sailor-cap", sailorCapSize) { c in
            inked(c, soft([(14, 20), (118, 20), (126, 58), (66, 88), (6, 58)]), .white)
            filled(c, soft([(6, 8), (126, 8), (130, 36), (66, 44), (2, 36)]), .white) { bar(c, 0, 8, 132, 6, Sea.rgb(0x2F6FD0)) }
            dot(c, 66, 72, 6, 4, Sea.red)
        }
    }

    private static func merTorso(_ k: Int, _ skin: NSColor, _ key: Int) -> SKTexture {
        texture("sea-mer-torso-\(k)-\(key)", dressSize) { c in
            let scale = [Sea.teal, Sea.purple, Sea.rgb(0x2F86C9), Sea.rgb(0x2FA36B)][k % 4]
            filled(c, shirtPath(dx: 10, dy: 18), skin) { bar(c, 0, 18, 104, 34, scale) }
            // The tail skirt: scales and a big wavy fin at the hem.
            filled(c, soft([(22, 54), (82, 54), (78, 30), (104, 2), (66, 14), (52, 0), (38, 14), (0, 2), (26, 30)]), scale) {
                for row in 0..<4 { for i in 0..<7 {
                    let x = 18 + CGFloat(i) * 12 + (row % 2 == 0 ? 0 : 6), y = 18 + CGFloat(row) * 9
                    c.setStrokeColor(dark(scale, 0.35).cgColor); c.setLineWidth(2)
                    c.addArc(center: CGPoint(x: x, y: y), radius: 6, startAngle: .pi, endAngle: 0, clockwise: false); c.strokePath()
                } }
            }
            // A sash of pearls
            for i in 0..<8 {
                let u = CGFloat(i) / 7
                inked(c, ellipse(24 + 56 * u, 94 - 38 * u, 4.5, 4.5), Sea.cream, line: 2)
            }
            inked(c, soft([(40, 66), (64, 66), (68, 84), (52, 92), (36, 84)]), Sea.coral, line: 4)
        }
    }

    private static func merArm(_ skin: NSColor, _ key: Int) -> SKTexture {
        texture("sea-mer-arm-\(key)", armSize) { c in
            inked(c, ellipse(15, 14, 10, 10), skin)
            inked(c, rounded(CGRect(x: 7, y: 20, width: 16, height: 46), 8), skin)
            inked(c, rounded(CGRect(x: 5, y: 24, width: 20, height: 8), 4), Sea.yellow, line: 3)
        }
    }

    private static func merLeg(_ k: Int) -> SKTexture {
        texture("sea-mer-leg-\(k % 4)", legSize) { c in
            let scale = [Sea.teal, Sea.purple, Sea.rgb(0x2F86C9), Sea.rgb(0x2FA36B)][k % 4]
            inked(c, rounded(CGRect(x: 8, y: 14, width: 16, height: 40), 7), scale)
            inked(c, soft([(16, 26), (32, 4), (16, 8), (0, 4)]), lite(scale), line: 4)
        }
    }

    static let coralCrownSize = CGSize(width: 130, height: 96)
    private static func coralCrown(_ k: Int) -> SKTexture {
        texture("sea-crown-\(k % 3)", coralCrownSize) { c in
            let col = [Sea.coral, Sea.orange, Sea.pink][k % 3]
            for pts: [P] in [[(30, 16), (24, 46), (14, 70)], [(48, 16), (48, 56), (42, 84)], [(66, 16), (66, 60), (68, 90)],
                             [(84, 16), (86, 54), (92, 82)], [(100, 16), (106, 44), (118, 66)]] { tube(c, pts, col, 10, line: 4) }
            inked(c, rounded(CGRect(x: 14, y: 6, width: 102, height: 18), 9), Sea.yellow)
            for x: CGFloat in [32, 65, 98] { inked(c, ellipse(x, 15, 7, 7), Sea.cream, line: 3) }
        }
    }

    private static func lobsterTorso() -> SKTexture {
        texture("sea-lobster-torso", torsoSize) { c in
            filled(c, shirtPath(), Sea.red) {
                let belly = soft([(22, 4), (62, 4), (64, 86), (20, 86)])
                c.addPath(belly); c.setFillColor(Sea.orange.cgColor); c.fillPath()
                for y: CGFloat in [22, 38, 54, 70] { stroke(c, [(18, y + 4), (42, y - 4), (66, y + 4)], dark(Sea.red, 0.4), 3.5) }
            }
        }
    }

    /// The arm ends in a big soft claw.
    private static func lobsterArm() -> SKTexture {
        texture("sea-lobster-arm", armSize) { c in
            inked(c, rounded(CGRect(x: 8, y: 28, width: 14, height: 38), 7), Sea.red)
            inked(c, soft([(15, 38), (32, 28), (28, -2), (17, 14), (12, -2), (-4, 10), (0, 34)]), Sea.red, line: 5)
            dot(c, 9, 24, 3, 5, lite(Sea.red))
        }
    }

    private static func lobsterLeg() -> SKTexture {
        texture("sea-lobster-leg", legSize) { c in
            inked(c, rounded(CGRect(x: 8, y: 14, width: 16, height: 40), 7), Sea.red)
            stroke(c, [(9, 34), (23, 34)], dark(Sea.red, 0.4), 3)
            inked(c, soft([(4, 4), (30, 2), (30, 22), (6, 22)]), dark(Sea.red), line: 5)
        }
    }

    static let lobsterHoodSize = CGSize(width: 150, height: 130)
    private static func lobsterHood() -> SKTexture {
        texture("sea-lobster-hood", lobsterHoodSize) { c in
            for s: CGFloat in [-1, 1] {
                stroke(c, [(75 + s * 18, 60), (75 + s * 30, 112), (75 + s * 70, 122)], ink, 9)
                stroke(c, [(75 + s * 18, 60), (75 + s * 30, 112), (75 + s * 70, 122)], Sea.orange, 4)
                tube(c, [(75 + s * 24, 50), (75 + s * 30, 84)], Sea.red, 9, line: 4)
                eye(c, 75 + s * 31, 90, 14, look: (s * 0.4, 0.2))
            }
            filled(c, soft([(6, 8), (144, 8), (138, 60), (75, 92), (12, 60)]), Sea.red) {
                stroke(c, [(20, 40), (75, 54), (130, 40)], dark(Sea.red, 0.4), 4)
                dot(c, 44, 56, 14, 6, lite(Sea.red))
            }
        }
    }

    private static func touristTorso(_ k: Int, _ skin: NSColor, _ key: Int) -> SKTexture {
        texture("sea-tourist-torso-\(k)-\(key)", torsoSize) { c in
            let cloth = Sea.cloth[k % Sea.cloth.count]
            filled(c, shirtPath(), cloth) {
                for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(18, 70, 11), (64, 60, 12), (22, 36, 12), (62, 28, 10), (44, 12, 9)] {
                    blossom(c, x, y, r, r > 11 ? .white : lite(cloth, 0.6))
                }
                c.addPath(poly([(30, 96), (54, 96), (43, 58)])); c.setFillColor(skin.cgColor); c.fillPath()
            }
            stroke(c, [(30, 88), (43, 58), (54, 88)], ink, 3)
            stroke(c, [(43, 58), (43, 10)], ink, 3)
            // Camera on a strap
            stroke(c, [(16, 84), (43, 46), (68, 84)], NSColor(white: 0.15, alpha: 1), 3)
            inked(c, rounded(CGRect(x: 28, y: 32, width: 30, height: 20), 4), NSColor(white: 0.25, alpha: 1), line: 3)
            inked(c, ellipse(43, 42, 7, 7), Sea.rgb(0x9FE3F2), line: 2.5)
        }
    }

    private static func touristArm(_ k: Int, _ skin: NSColor, _ key: Int) -> SKTexture {
        texture("sea-tourist-arm-\(k)-\(key)", armSize) { c in
            inked(c, ellipse(15, 14, 10, 10), skin)
            inked(c, rounded(CGRect(x: 8, y: 18, width: 14, height: 34), 7), skin)
            inked(c, rounded(CGRect(x: 3, y: 42, width: 24, height: 24), 9), Sea.cloth[k % Sea.cloth.count])
        }
    }

    private static func flipperLeg(_ skin: NSColor, _ key: Int) -> SKTexture {
        texture("sea-flipper-leg-\(key)", legSize) { c in
            inked(c, rounded(CGRect(x: 9, y: 12, width: 14, height: 34), 6), skin)
            inked(c, rounded(CGRect(x: 5, y: 34, width: 22, height: 20), 5), Sea.rgb(0x2F6FD0), line: 5)
            inked(c, soft([(10, 22), (24, 22), (34, 0), (16, 5), (-2, 0)]), Sea.lime, line: 4)
        }
    }

    static let snorkelMaskSize = CGSize(width: 160, height: 110)
    /// Diving mask pushed up on the forehead, the snorkel sticking up beside it.
    private static func snorkelMask() -> SKTexture {
        texture("sea-snorkel-mask", snorkelMaskSize) { c in
            tube(c, [(136, 8), (146, 50), (138, 96)], Sea.orange, 11, line: 4)
            inked(c, rounded(CGRect(x: 130, y: 86, width: 18, height: 14), 4), Sea.red, line: 3)
            bar(c, 8, 18, 130, 12, ink)
            filled(c, soft([(30, 4), (72, 16), (116, 4), (128, 48), (72, 60), (18, 48)]), NSColor(white: 0.15, alpha: 1)) {}
            for x: CGFloat in [48, 98] {
                filled(c, soft([(x - 24, 12), (x + 22, 12), (x + 26, 46), (x - 24, 46)]), Sea.rgb(0x9FE3F2), line: 4) {
                    stroke(c, [(x - 12, 18), (x + 4, 42)], .white, 6)
                }
            }
        }
    }

    // MARK: - Nature

    static let airSize = CGSize(width: 64, height: 64)
    static func airBubble() -> SKTexture {
        texture("sea-bubble", airSize) { c in
            c.setFillColor(NSColor(srgbRed: 0.75, green: 0.95, blue: 1, alpha: 0.3).cgColor)
            c.fillEllipse(in: CGRect(x: 4, y: 4, width: 56, height: 56))
            c.setStrokeColor(NSColor(srgbRed: 0.05, green: 0.2, blue: 0.4, alpha: 0.85).cgColor); c.setLineWidth(3.5)
            c.strokeEllipse(in: CGRect(x: 4, y: 4, width: 56, height: 56))
            c.setStrokeColor(NSColor.white.cgColor); c.setLineWidth(5)
            c.addArc(center: CGPoint(x: 32, y: 32), radius: 19, startAngle: 1.7, endAngle: 2.9, clockwise: false); c.strokePath()
            dot(c, 44, 20, 3.5, nil, .white)
        }
    }

    static let seabedSize = CGSize(width: 1960, height: 360)
    /// The sea floor: rippled sand with pebbles and shells; `kind` 1 = a paved street, 2 = purple night sand.
    static func seabed(_ kind: Int) -> SKTexture {
        texture("sea-bed-\(kind)", seabedSize, scale: 1.5) { c in
            let base = kind == 2 ? Sea.rgb(0x5B4C9A) : Sea.sand, low = kind == 2 ? Sea.rgb(0x3C2F73) : Sea.sandDark
            let top: [P] = [(0, 318), (200, 336), (430, 316), (700, 334), (980, 314), (1260, 336), (1530, 318), (1760, 334), (1960, 318)]
            c.saveGState()
            let area = CGMutablePath()
            area.move(to: CGPoint(x: -10, y: -10)); area.addLine(to: CGPoint(x: -10, y: 318)); area.addLine(to: CGPoint(x: 0, y: 318))
            for i in 1..<(top.count - 1) {
                let e = i == top.count - 2 ? pt(top[i + 1]) : CGPoint(x: (top[i].0 + top[i + 1].0) / 2, y: (top[i].1 + top[i + 1].1) / 2)
                area.addQuadCurve(to: e, control: pt(top[i]))
            }
            area.addLine(to: CGPoint(x: 1970, y: 318)); area.addLine(to: CGPoint(x: 1970, y: -10)); area.closeSubpath()
            filled(c, area, base) {
                let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [lite(base, 0.3).cgColor, base.cgColor, low.cgColor] as CFArray, locations: [0, 0.35, 1])!
                c.drawLinearGradient(g, start: CGPoint(x: 0, y: 340), end: .zero, options: [.drawsAfterEndLocation])
                if kind == 1 {
                    // Street: sea-worn paving with a shell-dotted middle line
                    let road = poly([(-20, 236), (1980, 236), (1980, 84), (-20, 84)])
                    c.addPath(road); c.setFillColor(Sea.rgb(0x8FA7B8).cgColor); c.fillPath()
                    stroke(c, [(-20, 236), (600, 242), (1300, 230), (1980, 236)], ink, 6)
                    stroke(c, [(-20, 84), (600, 78), (1300, 90), (1980, 84)], ink, 6)
                    for i in 0..<15 {
                        let x = 60 + CGFloat(i) * 132
                        inked(c, rounded(CGRect(x: x, y: 154, width: 70, height: 11), 5), Sea.cream, line: 3)
                    }
                    specks(5, 70) { x, y, r in
                        c.setStrokeColor(Sea.rgb(0x6F8799).cgColor); c.setLineWidth(3)
                        c.strokeEllipse(in: CGRect(x: x * 1960, y: 92 + y * 130, width: 16 + r * 24, height: 6 + r * 6))
                    }
                }
                specks(UInt64(21 + kind), 46) { x, y, r in
                    let px = x * 1900, py = kind == 1 ? (y < 0.5 ? y * 140 : 250 + (y - 0.5) * 110) : y * 290
                    stroke(c, [(px, py), (px + 24, py + 8), (px + 50, py), (px + 76, py + 7)], low.withAlphaComponent(0.8), 4)
                    if r > 0.6 { inked(c, ellipse(px + 90, py, 5 + 8 * r, 4 + 4 * r), r > 0.8 ? Sea.coral : Sea.tin, line: 3) }
                }
            }
            c.restoreGState()
        }
    }

    static let seaSkylineSize = CGSize(width: 1960, height: 520)
    /// Far-off hills, kelp woods and junk towers of the town, in one hazy color.
    static func skyline(_ tint: Int) -> SKTexture {
        texture("sea-skyline-\(tint)", seaSkylineSize, scale: 1) { c in
            let far = [Sea.rgb(0x3A9CC4), Sea.rgb(0x4A3E9E), Sea.rgb(0x2B7C9C)][tint % 3], near = dark(far, 0.18)
            c.addPath(soft([(-60, -80), (2020, -80), (1960, 250), (1700, 360), (1420, 220), (1080, 400), (760, 240), (420, 380), (140, 230), (-80, 320)]))
            c.setFillColor(far.cgColor); c.fillPath()
            for (x, h, k): (CGFloat, CGFloat, Int) in [(90, 250, 0), (300, 330, 1), (620, 240, 2), (860, 360, 0), (1120, 290, 1), (1390, 380, 2), (1640, 270, 0), (1850, 340, 1)] {
                c.setFillColor(near.cgColor)
                switch k {
                case 0: // stacked cups
                    for i in 0..<3 { c.addPath(poly([(x - 55, CGFloat(i) * h / 3), (x + 55, CGFloat(i) * h / 3), (x + 70, CGFloat(i + 1) * h / 3 + 6), (x - 70, CGFloat(i + 1) * h / 3 + 6)])); c.fillPath() }
                case 1: // a bottle
                    c.addPath(soft([(x - 60, -40), (x + 60, -40), (x + 62, h * 0.62), (x + 18, h * 0.75), (x + 18, h), (x - 18, h), (x - 18, h * 0.75), (x - 62, h * 0.62)])); c.fillPath()
                default: // a boot
                    c.addPath(soft([(x - 60, -40), (x + 130, -40), (x + 130, h * 0.25), (x + 40, h * 0.35), (x + 44, h + 20), (x - 60, h + 20)])); c.fillPath()
                }
                c.setFillColor(Sea.yellow.withAlphaComponent(0.7).cgColor)
                for i in 0..<3 { c.fillEllipse(in: CGRect(x: x - 22 + CGFloat(i % 2) * 24, y: h * (0.2 + 0.16 * CGFloat(i)), width: 13, height: 17)) }
            }
        }
    }

    static let kelpSize = CGSize(width: 110, height: 520)
    static func kelp(_ kind: Int) -> SKTexture {
        texture("sea-kelp-\(kind % 3)", kelpSize) { c in
            let col = [Sea.rgb(0x3FA64B), Sea.rgb(0x8BB536), Sea.rgb(0x2A8F7B)][kind % 3]
            for i in 0..<11 {
                let y = 20 + CGFloat(i) * 43, s: CGFloat = i % 2 == 0 ? -1 : 1, x = 55 + 8 * sin(CGFloat(i))
                let len = 46 - CGFloat(i) * 1.6
                filled(c, soft([(x, y), (x + s * len * 0.6, y + 2), (x + s * len * 1.1, y + 38), (x + s * len * 0.4, y + 30)]), col, line: 4) {
                    stroke(c, [(x, y + 4), (x + s * len * 0.8, y + 28)], dark(col), 3)
                }
            }
            let stem: [P] = (0..<12).map { i -> P in
                let k = CGFloat(i)
                return (55 + 8 * sin(k), k * 43 + 4)
            }
            tube(c, stem, dark(col, 0.15), 9, line: 4)
            inked(c, soft([(55, 470), (72, 490), (52, 522), (40, 492)]), lite(col), line: 4)
        }
    }

    static let coralSize = CGSize(width: 200, height: 190)
    static func coral(_ kind: Int) -> SKTexture {
        texture("sea-coral-\(kind % 6)", coralSize) { c in
            let col = [Sea.coral, Sea.purple, Sea.yellow, Sea.pink, Sea.orange, Sea.teal][kind % 6]
            switch kind % 3 {
            case 0: // branches
                let b: [[P]] = [[(100, 6), (98, 80), (104, 170)], [(98, 50), (60, 80), (50, 140)], [(102, 60), (142, 84), (152, 146)], [(62, 88), (30, 100), (24, 128)], [(144, 96), (172, 104), (180, 126)]]
                for p in b { stroke(c, p, ink, 34) }
                for p in b { stroke(c, p, col, 23) }
                for p in b { stroke(c, p, lite(col), 5) }
            case 1: // tubes
                for (x, h, w): (CGFloat, CGFloat, CGFloat) in [(46, 110, 34), (152, 96, 36), (80, 160, 40), (120, 132, 38)] {
                    inked(c, rounded(CGRect(x: x - w / 2, y: 2, width: w, height: h), 12), col)
                    inked(c, ellipse(x, h, w / 2 + 3, 10), lite(col), line: 5)
                    dot(c, x, h, w / 2 - 6, 5, dark(col, 0.55))
                }
            default: // brain coral with a curly pattern
                filled(c, soft([(4, -10), (196, -10), (196, 90), (150, 150), (50, 150), (4, 90)]), col) {
                    for i in 0..<5 {
                        let y = 14 + CGFloat(i) * 24
                        let curl: [P] = (0..<9).map { k -> P in
                            let dy: CGFloat = k % 2 == 0 ? 10 : -8
                            return (CGFloat(k) * 26 - 4, y + dy)
                        }
                        stroke(c, curl, dark(col, 0.3), 5)
                    }
                }
            }
        }
    }

    static let urchinSize = CGSize(width: 110, height: 90)
    static func urchin() -> SKTexture {
        texture("sea-urchin", urchinSize) { c in
            for i in 0..<11 {
                let a = CGFloat(i) / 10 * .pi
                stroke(c, [(55, 26), (55 + cos(a) * 50, 26 + sin(a) * 56)], ink, 7)
                stroke(c, [(55, 26), (55 + cos(a) * 47, 26 + sin(a) * 52)], Sea.purple, 3)
            }
            inked(c, soft([(18, 2), (92, 2), (96, 40), (55, 66), (14, 40)]), Sea.rgb(0x5C3A9E))
            eye(c, 43, 34, 11, look: (0.3, 0.2)); eye(c, 68, 34, 11, look: (0.3, 0.2))
            stroke(c, [(44, 15), (56, 9), (68, 15)], ink, 4)
        }
    }

    // MARK: - Street

    static let teapotSize = CGSize(width: 620, height: 520)
    /// Where the spout ends (for its bubbles), relative to the texture's bottom center.
    static let teapotSpout = CGPoint(x: 258, y: 352)
    static func teapotHouse() -> SKTexture {
        texture("sea-teapot", teapotSize) { c in
            // Handle and spout
            tube(c, [(120, 340), (20, 360), (16, 170), (126, 140)], Sea.porcelain, 30, line: 7)
            let spout = soft([(470, 120), (560, 170), (556, 290), (604, 352), (560, 372), (500, 300), (452, 250)])
            filled(c, spout, Sea.porcelain, line: 8) { bar(c, 540, 330, 80, 14, Sea.rgb(0x2F6FD0)) }
            let pot = soft([(120, -30), (480, -30), (540, 130), (500, 330), (410, 400), (190, 400), (100, 330), (60, 130)])
            filled(c, pot, Sea.porcelain, line: 8) {
                bar(c, 0, 318, 620, 16, Sea.rgb(0x2F6FD0))
                bar(c, 0, 54, 620, 12, Sea.rgb(0x2F6FD0))
                for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(130, 250, 40), (470, 130, 36), (410, 272, 30), (112, 118, 28)] { blossom(c, x, y, r, r > 33 ? Sea.rgb(0x2F6FD0) : Sea.rgb(0x6FA6E8), petals: 6) }
                stroke(c, [(92, 90), (84, 190), (120, 300)], NSColor(white: 1, alpha: 1), 14)
                stroke(c, [(500, 340), (470, 280), (492, 220)], Sea.rgb(0x8FA7B8), 4) // a glued crack
            }
            // Lid with a chimney knob
            inked(c, soft([(160, 372), (440, 372), (400, 450), (300, 470), (200, 450)]), Sea.rgb(0xDCE8FA), line: 8)
            inked(c, ellipse(300, 474, 30, 26), Sea.rgb(0x2F6FD0), line: 7)
            // Round wooden door, windows, doorstep
            inked(c, soft([(232, -10), (368, -10), (372, 120), (300, 190), (228, 120)]), Sea.rgb(0x2F6FD0), line: 7)
            filled(c, soft([(246, -10), (354, -10), (358, 112), (300, 170), (242, 112)]), Sea.coral, line: 6) {
                for x: CGFloat in [272, 300, 328] { stroke(c, [(x, 0), (x, 170)], dark(Sea.coral), 4) }
            }
            inked(c, ellipse(340, 62, 8, 8), Sea.brass, line: 4)
            filled(c, ellipse(300, 112, 20, 20), Sea.rgb(0x9FE3F2), line: 5) { stroke(c, [(288, 102), (306, 124)], .white, 5) }
            for (x, y): (CGFloat, CGFloat) in [(178, 230), (412, 206)] { window(c, x, y, 38) }
            window(c, 296, 268, 34)
            // A washing line from lid to spout
            stroke(c, [(330, 470), (440, 424), (562, 372)], ink, 3)
            for (x, y, k): (CGFloat, CGFloat, Int) in [(384, 446, 0), (446, 424, 1), (500, 402, 4)] {
                inked(c, poly([(x, y), (x + 34, y - 12), (x + 32, y - 52), (x + 2, y - 44)]), Sea.cloth[k], line: 3.5)
            }
        }
    }

    /// A lit round window with a cross and curtains.
    private static func window(_ c: CGContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        inked(c, ellipse(x, y, r + 7, r + 7), Sea.brass, line: 5)
        filled(c, ellipse(x, y, r, r), Sea.rgb(0xFFE89A), line: 5) {
            c.addPath(soft([(x - r * 1.4, y - r), (x - r * 0.4, y - r * 0.2), (x - r * 0.2, y + r * 1.4), (x - r * 1.4, y + r * 1.4)]))
            c.setFillColor(Sea.coral.cgColor); c.fillPath()
            c.addPath(soft([(x + r * 1.4, y - r), (x + r * 0.4, y - r * 0.2), (x + r * 0.2, y + r * 1.4), (x + r * 1.4, y + r * 1.4)]))
            c.fillPath()
        }
        stroke(c, [(x - r, y), (x + r, y)], ink, 4); stroke(c, [(x, y - r), (x, y + r)], ink, 4)
    }

    static let grandPianoSize = CGSize(width: 680, height: 560)
    /// Keyboard area of the piano house (texture points).
    static let pianoKeys = CGRect(x: 92, y: 150, width: 468, height: 64)
    /// A grand piano that sank long ago; its raised lid is the roof.
    static func pianoHouse() -> SKTexture {
        texture("sea-piano-house", grandPianoSize) { c in
            // Raised lid and its prop stick
            filled(c, soft([(70, 300), (150, 312), (620, 420), (660, 540), (380, 560), (110, 420)]), Sea.mahogany, line: 8) {
                stroke(c, [(130, 350), (380, 500), (600, 490)], lite(Sea.mahogany), 10)
            }
            tube(c, [(548, 290), (560, 440)], Sea.brass, 9, line: 5)
            // Legs
            for x: CGFloat in [110, 330, 560] {
                inked(c, poly([(x - 26, 160), (x + 26, 160), (x + 15, 30), (x - 15, 30)]), dark(Sea.mahogany, 0.3), line: 7)
                inked(c, ellipse(x, 18, 18, 16), Sea.brass, line: 6)
            }
            // Case
            filled(c, soft([(40, 120), (640, 120), (652, 200), (640, 336), (40, 336), (30, 200)]), Sea.mahogany, line: 8) {
                bar(c, 0, 300, 680, 10, lite(Sea.mahogany, 0.25))
            }
            // Keys
            inked(c, rounded(pianoKeys.insetBy(dx: -10, dy: -10), 8), dark(Sea.mahogany, 0.45), line: 6)
            for i in 0..<18 { inked(c, CGPath(rect: CGRect(x: 92 + CGFloat(i) * 26, y: 150, width: 26, height: 64), transform: nil), Sea.cream, line: 3) }
            for i in 0..<17 where ![2, 6, 9, 13, 16].contains(i) { inked(c, CGPath(rect: CGRect(x: 110 + CGFloat(i) * 26, y: 176, width: 16, height: 38), transform: nil), ink, line: 2) }
            // The music stand is the front door, with windows beside it
            inked(c, rounded(CGRect(x: 270, y: 228, width: 130, height: 112), 12), dark(Sea.mahogany, 0.3), line: 6)
            filled(c, rounded(CGRect(x: 282, y: 232, width: 106, height: 98), 8), Sea.cream, line: 5) {
                for y: CGFloat in [300, 290, 280, 260, 250, 240] { stroke(c, [(286, y), (384, y)], ink, 2) }
                for (x, y): (CGFloat, CGFloat) in [(306, 284), (330, 292), (354, 246), (372, 254)] { dot(c, x, y, 7, 5, ink); stroke(c, [(x + 6, y), (x + 6, y + 24)], ink, 3) }
            }
            for x: CGFloat in [170, 500] { window(c, x, 276, 32) }
            // Barnacles and a plant that moved in
            for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(610, 170, 15), (628, 196, 11), (60, 260, 14), (592, 152, 9)] {
                inked(c, ellipse(x, y, r, r * 0.8), Sea.cream, line: 4); dot(c, x, y + 1, r * 0.4, nil, dark(Sea.cream, 0.5))
            }
            for s: CGFloat in [-16, 0, 16] { tube(c, [(420 + s * 0.3, 420), (420 + s, 456), (420 + s * 2.2, 494)], Sea.rgb(0x3FA64B), 7, line: 3.5) }
        }
    }

    static let tinHouseSize = CGSize(width: 300, height: 420)
    /// A tower of two fish tins with the lids rolled back.
    static func tinTower(_ kind: Int) -> SKTexture {
        texture("sea-tin-\(kind % 3)", tinHouseSize) { c in
            let label = [Sea.red, Sea.teal, Sea.purple][kind % 3]
            for (y, h, w): (CGFloat, CGFloat, CGFloat) in [(0, 180, 250), (180, 150, 210)] {
                filled(c, rounded(CGRect(x: 150 - w / 2, y: y, width: w, height: h), 26), Sea.tin, line: 7) {
                    bar(c, 0, y + 34, 300, h - 68, label)
                    bar(c, 0, y + h - 24, 300, 7, .white)
                }
            }
            tube(c, [(70, 338), (240, 350)], Sea.tin, 30, line: 6)
            stroke(c, [(80, 340), (230, 350)], .white, 5)
            tube(c, [(228, 330), (230, 396)], Sea.tin, 14, line: 5)
            inked(c, rounded(CGRect(x: 116, y: 2, width: 64, height: 104), 30), Sea.yellow, line: 6)
            dot(c, 166, 48, 5, nil, ink)
            window(c, 78, 104, 22); window(c, 222, 104, 22); window(c, 112, 256, 24); window(c, 190, 256, 24)
        }
    }

    static let lampSize = CGSize(width: 110, height: 330)
    /// A street lamp with a glowing jar.
    static func jarLamp() -> SKTexture {
        texture("sea-lamp", lampSize) { c in
            tube(c, [(55, 8), (55, 220)], Sea.teal, 12, line: 5)
            inked(c, rounded(CGRect(x: 28, y: 2, width: 54, height: 18), 8), dark(Sea.teal), line: 5)
            filled(c, soft([(24, 220), (86, 220), (96, 280), (80, 306), (30, 306), (14, 280)]), Sea.rgb(0xFFF1A8), line: 6) { dot(c, 55, 258, 18, 22, .white) }
            inked(c, rounded(CGRect(x: 26, y: 298, width: 58, height: 18), 6), Sea.coral, line: 5)
        }
    }

    static let mailboxSize = CGSize(width: 110, height: 150)
    static func mailbox(_ kind: Int) -> SKTexture {
        texture("sea-mailbox-\(kind % 2)", mailboxSize) { c in
            tube(c, [(52, 4), (52, 80)], Sea.spruce, 10, line: 4)
            inked(c, soft([(8, 66), (98, 66), (104, 110), (84, 138), (22, 138), (2, 110)]), kind % 2 == 0 ? Sea.coral : Sea.yellow)
            inked(c, rounded(CGRect(x: 24, y: 98, width: 50, height: 10), 4), ink, line: 2)
            inked(c, poly([(36, 100), (68, 100), (68, 122), (36, 122)]), .white, line: 3)
            tube(c, [(96, 100), (96, 142)], Sea.red, 5, line: 3)
        }
    }

    static let wheelSize = CGSize(width: 560, height: 560)
    static func ferrisWheel() -> SKTexture {
        texture("sea-wheel", wheelSize) { c in
            for i in 0..<8 {
                let a = CGFloat(i) / 8 * 2 * .pi
                tube(c, [(280, 280), (280 + cos(a) * 250, 280 + sin(a) * 250)], Sea.cream, 8, line: 4)
            }
            for r: CGFloat in [250, 150] {
                c.setStrokeColor(ink.cgColor); c.setLineWidth(20); c.strokeEllipse(in: CGRect(x: 280 - r, y: 280 - r, width: r * 2, height: r * 2))
                c.setStrokeColor((r > 200 ? Sea.coral : Sea.yellow).cgColor); c.setLineWidth(11); c.strokeEllipse(in: CGRect(x: 280 - r, y: 280 - r, width: r * 2, height: r * 2))
            }
            for i in 0..<24 { let a = CGFloat(i) / 24 * 2 * .pi; inked(c, ellipse(280 + cos(a) * 250, 280 + sin(a) * 250, 6, 6), i % 2 == 0 ? .white : Sea.yellow, line: 2) }
            inked(c, ellipse(280, 280, 34, 34), Sea.red); blossom(c, 280, 280, 26, .white)
        }
    }

    static let gondolaSize = CGSize(width: 90, height: 100)
    static func gondola(_ k: Int) -> SKTexture {
        texture("sea-gondola-\(k % 4)", gondolaSize) { c in
            stroke(c, [(45, 98), (45, 70)], ink, 6)
            inked(c, soft([(2, 52), (88, 52), (70, 84), (20, 84)]), Sea.cloth[k % 4], line: 5)
            eye(c, 34, 44, 9, look: (0.3, 0.3)); eye(c, 56, 44, 9, look: (-0.2, 0.3))
            inked(c, soft([(6, 40), (84, 40), (76, 4), (14, 4)]), lite(Sea.cloth[k % 4], 0.5), line: 5)
        }
    }

    static let snailSize = CGSize(width: 330, height: 220)
    /// The driver's seat on top of the snail taxi (texture points).
    static let snailSeat = CGPoint(x: 140, y: 168)
    /// A taxi snail, gliding to the right: checkered band on its shell and a TAXI sign.
    static func snailTaxi() -> SKTexture {
        texture("sea-snail", snailSize) { c in
            let skin = Sea.rgb(0xF2C879)
            tube(c, [(276, 70), (284, 120), (276, 158)], skin, 10, line: 5); tube(c, [(300, 66), (312, 110), (314, 150)], skin, 10, line: 5)
            filled(c, soft([(-10, 2), (200, 0), (316, 2), (334, 60), (290, 100), (240, 62), (120, 40), (30, 26)]), skin, line: 7) {
                stroke(c, [(0, 12), (160, 14), (320, 12)], dark(skin, 0.15), 8)
            }
            eye(c, 276, 166, 17, look: (0.7, 0)); eye(c, 314, 158, 17, look: (0.7, 0))
            stroke(c, [(290, 40), (304, 32), (318, 42)], ink, 5)
            let shell = soft([(46, 28), (230, 28), (250, 100), (200, 176), (90, 176), (30, 100)])
            filled(c, shell, Sea.yellow, line: 7) {
                for i in 0..<20 { bar(c, CGFloat(i) * 14, i % 2 == 0 ? 70 : 84, 14, 14, ink) }
                stroke(c, [(0, 69), (280, 69)], ink, 3); stroke(c, [(0, 99), (280, 99)], ink, 3)
                c.setStrokeColor(dark(Sea.yellow).cgColor); c.setLineWidth(7)
                c.addArc(center: CGPoint(x: 140, y: 132), radius: 26, startAngle: 0, endAngle: 4.6, clockwise: false); c.strokePath()
            }
        }
    }

    static let taxiSignSize = CGSize(width: 86, height: 44)
    /// Separate from the snail, so it stays readable when the taxi drives the other way.
    static func taxiSign() -> SKTexture {
        texture("sea-taxi-sign", taxiSignSize) { c in
            inked(c, rounded(CGRect(x: 6, y: 6, width: 74, height: 32), 7), .white, line: 5)
            drawText(c, "TAXI", in: CGRect(x: 6, y: 6, width: 74, height: 32), size: 25, color: Sea.red, stroke: 1.5)
        }
    }

    static let barLampSize = CGSize(width: 170, height: 300)
    /// A shell lampshade on a cord (anchor at the top).
    static func barLamp() -> SKTexture {
        texture("sea-bar-lamp", barLampSize) { c in
            stroke(c, [(85, 300), (85, 110)], ink, 6)
            inked(c, ellipse(85, 34, 24, 24), Sea.rgb(0xFFF1A8), line: 5)
            filled(c, soft([(4, 34), (166, 34), (130, 116), (85, 130), (40, 116)]), Sea.coral, line: 7) {
                for x: CGFloat in [20, 52, 85, 118, 150] { stroke(c, [(85, 130), (x, 20)], dark(Sea.coral, 0.2), 5) }
            }
        }
    }

    static let clamCarSize = CGSize(width: 270, height: 212)
    static func clamCar(_ k: Int) -> SKTexture {
        texture("sea-clam-\(k % 4)", clamCarSize) { c in
            let col = [Sea.pink, Sea.teal, Sea.orange, Sea.purple][k % 4]
            func shell(_ pts: [P], _ color: NSColor, _ from: P) {
                filled(c, soft(pts), color, line: 7) {
                    for i in 0..<7 { stroke(c, [from, (20 + CGFloat(i) * 40, from.1 > 100 ? 20 : 190)], dark(color, 0.22), 4) }
                }
            }
            shell([(20, 104), (70, 110), (190, 112), (250, 190), (130, 206), (30, 180)], lite(col, 0.2), (40, 90))
            inked(c, soft([(54, 80), (210, 80), (206, 112), (60, 112)]), Sea.cream, line: 5)
            shell([(4, 102), (266, 102), (262, 44), (196, 22), (70, 22), (8, 44)], col, (130, 160))
            for x: CGFloat in [72, 204] { inked(c, ellipse(x, 24, 25, 23), NSColor(white: 0.2, alpha: 1)); inked(c, ellipse(x, 24, 11, 10), Sea.cream, line: 4) }
            eye(c, 236, 72, 14, look: (0.5, 0)); eye(c, 208, 76, 14, look: (0.5, 0))
        }
    }

    // MARK: - The people

    static let folkSize = CGSize(width: 150, height: 252)
    /// Where arms attach (from the bottom center of the body texture, i.e. the hips).
    static let folkShoulder = CGPoint(x: 40, y: 84)
    static let folkSpecies = 6, folkOutfits = 6

    /// One of the town's everyday sea people (legs and arms are separate). `species`: perch, angelfish, eel,
    /// shrimp, flatfish, nautilus. `outfit`: office, overalls, dotted dress, striped jumper, holiday shirt, apron.
    static func folk(species: Int, skin: Int, outfit: Int, hat: Int, singing: Bool) -> SKTexture {
        let sp = species % folkSpecies, of = outfit % folkOutfits, ht = hat % 6
        return texture("sea-folk-\(sp)-\(skin % 8)-\(of)-\(ht)-\(singing)", folkSize, scale: 1.5) { c in
            let col = Sea.skins[skin % Sea.skins.count], fin = dark(col, 0.18)
            let cx: CGFloat = 75
            var body: CGPath
            var eyes: [P] = [(54, 134), (94, 134)], eyeR: CGFloat = 19, mouthY: CGFloat = 98, top: CGFloat = 172, mouthX = cx
            switch sp {
            case 0: // perch: spiky crest, ear fins
                inked(c, poly([(46, 160), (40, 196), (60, 178), (74, 206), (86, 178), (108, 196), (104, 158)]), fin, line: 5)
                for s: CGFloat in [-1, 1] { inked(c, soft([(cx + s * 40, 120), (cx + s * 78, 138), (cx + s * 70, 96), (cx + s * 40, 92)]), fin, line: 5) }
                body = soft([(36, -8), (114, -8), (128, 70), (122, 160), (75, 190), (28, 160), (22, 70)])
            case 1: // angelfish: wide, striped, long streamers
                inked(c, soft([(60, 150), (30, 206), (58, 208), (90, 168)]), fin, line: 5)
                body = soft([(44, -8), (106, -8), (126, 60), (152, 106), (112, 160), (75, 184), (38, 160), (-2, 106), (24, 60)])
                eyes = [(52, 124), (98, 124)]; mouthY = 90; top = 162
            case 2: // eel: long neck, sleepy
                body = soft([(42, -8), (108, -8), (112, 60), (98, 104), (112, 190), (75, 214), (38, 190), (52, 104), (38, 60)])
                eyes = [(59, 166), (91, 166)]; eyeR = 16; mouthY = 132; top = 192
            case 3: // shrimp: segments and antennae
                for s: CGFloat in [-1, 1] { stroke(c, [(cx + s * 14, 160), (cx + s * 26, 208), (cx + s * 66, 200)], ink, 5) }
                body = soft([(42, -8), (108, -8), (122, 50), (112, 150), (92, 184), (58, 184), (38, 150), (28, 50)])
                eyes = [(52, 158), (98, 158)]; eyeR = 18; mouthY = 116; top = 168
            case 4: // flatfish: broad, eyes crowded to one side
                for s: CGFloat in [-1, 1] { inked(c, soft([(cx + s * 50, 60), (cx + s * 80, 90), (cx + s * 72, 140), (cx + s * 50, 130)]), fin, line: 5) }
                body = soft([(40, -8), (110, -8), (140, 64), (144, 140), (90, 162), (30, 156), (6, 130), (10, 64)])
                eyes = [(64, 136), (106, 126)]; eyeR = 20; mouthY = 92; top = 146; mouthX = 82
            default: // nautilus: striped shell behind, tentacle moustache
                filled(c, ellipse(75, 130, 70, 66), Sea.cream, line: 6) {
                    for i in 0..<6 { let a = CGFloat(i) * 0.6 + 0.2; stroke(c, [(75, 120), (75 + cos(a) * 90, 120 + sin(a) * 90)], Sea.coral, 12) }
                }
                body = soft([(40, -8), (110, -8), (118, 60), (116, 140), (75, 160), (34, 140), (32, 60)])
                eyes = [(56, 124), (94, 124)]; mouthY = 92; top = 146
            }
            let cloth = Sea.cloth[(skin + outfit * 3) % Sea.cloth.count]
            filled(c, body, col) {
                if sp == 1 { for x: CGFloat in [18, 66, 118] { bar(c, x, 70, 14, 130, lite(col, 0.55)) } }
                if sp == 3 { for y: CGFloat in [100, 140, 176] { stroke(c, [(30, y - 6), (75, y - 16), (120, y - 6)], fin, 4) } }
                if sp == 4 { for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(30, 120, 7), (124, 92, 6), (40, 142, 5), (130, 130, 8)] { dot(c, x, y, r, nil, fin) } }
                if sp == 2 || sp == 0 { dot(c, 46, sp == 2 ? 110 : 100, 5, nil, fin); dot(c, 104, sp == 2 ? 120 : 104, 6, nil, fin) }
                // Clothes cover the lower half
                let hem: CGFloat = 76
                switch of {
                case 0: // office: shirt, tie, trousers
                    bar(c, 0, -10, 150, hem + 10, .white); bar(c, 0, -10, 150, 34, Sea.navy)
                    c.addPath(poly([(75, hem), (66, hem - 10), (70, 30), (75, 22), (80, 30), (84, hem - 10)])); c.setFillColor(cloth.cgColor); c.fillPath()
                case 1: // overalls over a light shirt
                    bar(c, 0, -10, 150, hem + 10, lite(cloth, 0.7)); bar(c, 0, -10, 150, 52, Sea.rgb(0x2F6FD0))
                    bar(c, 50, 30, 50, 34, Sea.rgb(0x2F6FD0)); stroke(c, [(52, 60), (40, 84)], Sea.rgb(0x2F6FD0), 9); stroke(c, [(98, 60), (110, 84)], Sea.rgb(0x2F6FD0), 9)
                    dot(c, 55, 58, 4, nil, Sea.yellow); dot(c, 95, 58, 4, nil, Sea.yellow)
                case 2: // dress with dots
                    bar(c, 0, -10, 150, hem + 10, cloth)
                    for r in 0..<4 { for i in 0..<7 { dot(c, 14 + CGFloat(i) * 22 + (r % 2 == 0 ? 0 : 11), 8 + CGFloat(r) * 19, 4.5, nil, .white) } }
                case 3: // striped jumper
                    bar(c, 0, -10, 150, hem + 10, cloth)
                    for y: CGFloat in [10, 34, 58] { bar(c, 0, y, 150, 10, lite(cloth, 0.75)) }
                case 4: // holiday shirt
                    bar(c, 0, -10, 150, hem + 10, cloth); bar(c, 0, -10, 150, 22, Sea.cream)
                    for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(40, 54, 13), (78, 34, 12), (112, 58, 13), (118, 26, 10), (38, 24, 10)] { blossom(c, x, y, r, .white) }
                default: // apron
                    bar(c, 0, -10, 150, hem + 10, Sea.rgb(0x8FA7B8)); c.addPath(soft([(46, -10), (104, -10), (104, 80), (46, 80)])); c.setFillColor(NSColor.white.cgColor); c.fillPath()
                    inked(c, rounded(CGRect(x: 60, y: 18, width: 30, height: 20), 4), .white, line: 3)
                }
                stroke(c, [(0, hem - 2), (75, hem - 10), (150, hem - 2)], ink, 4)
            }
            // Face
            let lid: NSColor? = [nil, col, nil, dark(col, 0.1)][(skin + species) % 4]
            for (i, e) in eyes.enumerated() { eye(c, e.0, e.1, eyeR, look: (i == 0 ? 0.35 : -0.25, 0.1), lid: lid, droop: 0.35) }
            if of == 2 { for e in eyes { for d: CGFloat in [-9, 0, 9] { stroke(c, [(e.0 + d, e.1 + eyeR), (e.0 + d * 1.5, e.1 + eyeR + 9)], ink, 3.5) } } }
            if singing {
                filled(c, ellipse(mouthX, mouthY, 15, 14), Sea.rgb(0x7A1430), line: 4) { dot(c, mouthX, mouthY - 10, 11, 7, Sea.coral) }
            } else {
                stroke(c, [(mouthX - 20, mouthY + 5), (mouthX, mouthY - 10), (mouthX + 20, mouthY + 5)], ink, 5)
                inked(c, soft([(mouthX - 14, mouthY + 2), (mouthX + 14, mouthY + 2), (mouthX, mouthY - 12)]), lite(col, 0.5), line: 3)
            }
            if sp == 5 { for d: CGFloat in [-24, -12, 12, 24] { tube(c, [(75 + d * 0.5, 106), (75 + d, 96), (75 + d * 1.3, 84)], col, 6, line: 3) } }
            // Hats
            switch ht {
            case 1:
                inked(c, soft([(cx - 30, top), (cx + 30, top), (cx + 26, top + 36), (cx - 26, top + 36)]), NSColor(white: 0.2, alpha: 1), line: 5)
                inked(c, ellipse(cx, top, 42, 8), NSColor(white: 0.2, alpha: 1), line: 5)
            case 2:
                inked(c, ellipse(cx, top, 56, 12), Costumes.straw, line: 5); inked(c, ellipse(cx, top + 14, 28, 18), Costumes.straw, line: 5)
                blossom(c, cx + 18, top + 8, 13, Sea.coral)
            case 3:
                inked(c, soft([(cx - 36, top - 8), (cx + 34, top - 8), (cx + 30, top + 26), (cx - 30, top + 26)]), cloth, line: 5)
                inked(c, soft([(cx + 8, top - 10), (cx + 66, top - 12), (cx + 60, top + 6), (cx + 8, top + 8)]), dark(cloth), line: 5)
            case 4:
                inked(c, poly([(cx, top), (cx - 28, top + 16), (cx - 28, top - 16)]), Sea.pink, line: 4); inked(c, poly([(cx, top), (cx + 28, top + 16), (cx + 28, top - 16)]), Sea.pink, line: 4)
                inked(c, ellipse(cx, top, 8, 8), Sea.red, line: 3)
            default: break
            }
        }
    }

    static let folkLegSize = CGSize(width: 36, height: 46)
    static func folkLeg(_ skin: Int) -> SKTexture {
        texture("sea-folk-leg-\(skin % 8)", folkLegSize) { c in
            let col = Sea.skins[skin % Sea.skins.count]
            tube(c, [(14, 42), (14, 14)], dark(col, 0.1), 9, line: 4)
            inked(c, soft([(2, 2), (36, 2), (34, 18), (6, 20)]), [Sea.rgb(0x31405C), Sea.red, Sea.rgb(0x7A5230)][skin % 3], line: 4)
        }
    }

    static let folkArmSize = CGSize(width: 36, height: 84)
    static func folkArm(_ skin: Int) -> SKTexture {
        texture("sea-folk-arm-\(skin % 8)", folkArmSize) { c in
            let col = Sea.skins[skin % Sea.skins.count]
            tube(c, [(17, 68), (14, 44), (17, 20)], col, 10, line: 4.5)
            inked(c, soft([(17, 30), (32, 20), (24, 2), (15, 8), (4, 2), (2, 20)]), col, line: 4)
        }
    }

    // MARK: - Homes inside

    static let homesSize = CGSize(width: 1920, height: 840)
    /// Cutaway of both houses: the round porcelain room on the left, the golden inside of the grand piano on
    /// the right, with the wall between them. Sits on the floor at its bottom edge.
    static func homesInside() -> SKTexture {
        texture("sea-homes", homesSize, scale: 1.5) { c in
            // --- Teapot
            let pot = soft([(-60, -60), (940, -60), (960, 300), (900, 640), (680, 800), (260, 800), (40, 640), (-40, 300)])
            c.saveGState()
            filled(c, pot, Sea.rgb(0xDCE8FA), line: 10) {
                for row in 0..<6 { for i in 0..<9 {
                    let x = 40 + CGFloat(i) * 112 + (row % 2 == 0 ? 0 : 56), y = 60 + CGFloat(row) * 130
                    blossom(c, x, y, 26, (i + row) % 2 == 0 ? Sea.rgb(0xA9C6F0) : Sea.rgb(0xC3D6F5), petals: 6)
                } }
                bar(c, -20, 0, 1000, 26, Sea.rgb(0x2F6FD0))
                // Tea still stands in the upper part, like an aquarium
                stroke(c, [(0, 690), (300, 704), (600, 688), (940, 700)], Sea.rgb(0xC98A4B), 12)
            }
            // Upper floor on a spoon, reached by a ladder of sugar tongs
            tube(c, [(40, 396), (470, 396)], Sea.tin, 20, line: 7); inked(c, ellipse(510, 396, 66, 26), Sea.tin, line: 7); inked(c, ellipse(510, 400, 44, 13), lite(Sea.tin), line: 4)
            for x: CGFloat in [560, 620] { tube(c, [(x + 30, 0), (x, 394)], Sea.spruce, 11, line: 5) }
            for i in 0..<7 { let y = 40 + CGFloat(i) * 52; tube(c, [(588 - y * 0.075 + 4, y), (648 - y * 0.075 - 4, y)], Sea.spruce, 9, line: 4) }
            // Window to the sea, pictures, shelf of cups
            inked(c, ellipse(760, 480, 104, 104), Sea.brass, line: 8)
            filled(c, ellipse(760, 480, 86, 86), Sea.rgb(0x49B6DC), line: 6) {
                blossom(c, 730, 520, 34, Sea.rgb(0x7BD3EE)); blossom(c, 800, 450, 26, Sea.rgb(0x7BD3EE))
                c.addPath(soft([(660, 380), (860, 380), (860, 420), (760, 440), (660, 420)])); c.setFillColor(Sea.sand.cgColor); c.fillPath()
                stroke(c, [(700, 440), (740, 540)], NSColor(white: 1, alpha: 0.7), 10)
            }
            for (x, y, k): (CGFloat, CGFloat, Int) in [(130, 250, 0), (260, 270, 3), (400, 240, 5)] {
                inked(c, rounded(CGRect(x: x - 46, y: y - 50, width: 92, height: 100), 6), Sea.brass, line: 6)
                inked(c, CGPath(rect: CGRect(x: x - 34, y: y - 38, width: 68, height: 76), transform: nil), lite(Sea.cloth[k % 7], 0.3), line: 4)
                eye(c, x - 12, y + 8, 11); eye(c, x + 12, y + 8, 11); stroke(c, [(x - 14, y - 14), (x, y - 22), (x + 14, y - 14)], ink, 4)
            }
            tube(c, [(120, 590), (430, 590)], Sea.spruce, 12, line: 5)
            for i in 0..<5 { let x = 150 + CGFloat(i) * 62; inked(c, soft([(x - 20, 600), (x + 20, 600), (x + 24, 640), (x - 24, 640)]), Sea.cloth[i], line: 5); stroke(c, [(x + 20, 632), (x + 36, 622), (x + 18, 610)], ink, 5) }
            c.restoreGState()
            // --- Piano
            let case_ = poly([(985, -20), (1940, -20), (1940, 800), (1250, 800), (985, 560)])
            filled(c, case_, Sea.spruce, line: 12) {
                for i in 0..<11 { stroke(c, [(985 + CGFloat(i) * 96, 0), (1010 + CGFloat(i) * 92, 800)], dark(Sea.spruce, 0.1), 4) } // wood
                // Golden frame with round holes
                c.setStrokeColor(ink.cgColor); c.setLineWidth(40); c.addPath(line([(1040, 110), (1300, 240), (1600, 220), (1920, 300)])); c.strokePath()
                c.setStrokeColor(Sea.brass.cgColor); c.setLineWidth(28); c.addPath(line([(1040, 110), (1300, 240), (1600, 220), (1920, 300)])); c.strokePath()
                for (x, y): (CGFloat, CGFloat) in [(1180, 182), (1420, 230), (1680, 238)] { inked(c, ellipse(x, y, 13, 13), dark(Sea.brass, 0.4), line: 4) }
                // Strings, fanned out
                for i in 0..<20 {
                    let x = 1060 + CGFloat(i) * 44
                    stroke(c, [(x, 130 + CGFloat(i) * 8), (x + 60, 780)], ink, 6); stroke(c, [(x, 130 + CGFloat(i) * 8), (x + 60, 780)], i % 3 == 0 ? Sea.brass : Sea.porcelain, 3)
                }
                bar(c, 985, 0, 960, 22, Sea.mahogany)
            }
            // A row of felt hammers as bunk beds
            for i in 0..<4 {
                let x = 1070 + CGFloat(i) * 210, y = 470 + CGFloat(i % 2) * 44
                tube(c, [(x - 60, y), (x + 100, y)], Sea.rgb(0x9C5A2C), 14, line: 5)
                inked(c, rounded(CGRect(x: x - 66, y: y + 4, width: 130, height: 34), 14), [Sea.red, Sea.teal, Sea.purple, Sea.coral][i], line: 6)
                inked(c, ellipse(x - 44, y + 44, 26, 15), .white, line: 5)
            }
            // Tuning pins as coat hooks and a metronome on a ledge
            for i in 0..<9 { inked(c, ellipse(1320 + CGFloat(i) * 62, 752, 10, 10), Sea.tin, line: 4) }
            // The wall between the houses, with a knocked-through hole
            filled(c, soft([(930, -40), (1000, -40), (1012, 300), (994, 620), (1030, 860), (900, 860), (926, 600), (914, 300)]), Sea.sandDark, line: 9) {
                specks(77, 40) { x, y, r in dot(c, 900 + x * 130, y * 840, 5 + r * 8, nil, dark(Sea.sandDark, 0.15)) }
            }
            inked(c, soft([(922, 40), (1004, 30), (1022, 120), (996, 210), (934, 216), (906, 130)]), dark(Sea.sandDark, 0.6), line: 7)
        }
    }

    static let recordPlayerSize = CGSize(width: 196, height: 236)
    /// An old gramophone with a shell for a horn (the record spins separately).
    static func gramophone() -> SKTexture {
        texture("sea-gramophone", recordPlayerSize) { c in
            inked(c, rounded(CGRect(x: 14, y: 4, width: 150, height: 60), 8), Sea.mahogany)
            tube(c, [(140, 64), (160, 100), (130, 120)], Sea.brass, 9, line: 4)
            filled(c, soft([(120, 96), (140, 130), (190, 190), (110, 226), (20, 190), (74, 120)]), Sea.pink, line: 6) {
                for x: CGFloat in [40, 72, 106, 140, 172] { stroke(c, [(122, 106), (x, 210)], dark(Sea.pink, 0.2), 5) }
            }
            inked(c, ellipse(84, 70, 62, 12), ink, line: 3)
        }
    }

    static let hammockSize = CGSize(width: 320, height: 110)
    static func hammock() -> SKTexture {
        texture("sea-hammock", hammockSize) { c in
            stroke(c, [(4, 104), (44, 70)], ink, 5); stroke(c, [(316, 104), (276, 70)], ink, 5)
            filled(c, soft([(24, 86), (80, 64), (160, 52), (240, 64), (296, 86), (250, 8), (160, -12), (70, 8)]), Sea.coral) {
                for x: CGFloat in [60, 110, 160, 210, 260] { stroke(c, [(x, 0), (x, 100)], Sea.cream, 10) }
            }
        }
    }

    static let trampolineSize = CGSize(width: 340, height: 120)
    static func trampoline() -> SKTexture {
        texture("sea-trampoline", trampolineSize) { c in
            for x: CGFloat in [40, 300] { tube(c, [(x, 80), (x + (x < 100 ? -16 : 16), 8)], Sea.tin, 10, line: 5) }
            inked(c, ellipse(170, 84, 160, 28), Sea.rgb(0x2F6FD0), line: 7)
            filled(c, ellipse(170, 86, 130, 19), Sea.navy, line: 5) {
                for i in 0..<9 { stroke(c, [(50 + CGFloat(i) * 30, 60), (50 + CGFloat(i) * 30, 110)], Sea.brass, 3) }
            }
        }
    }

    static let hermitSize = CGSize(width: 190, height: 170)
    /// A hermit crab living in a tea cup; the claws are drawn open or shut.
    static func hermit(_ open: Bool) -> SKTexture {
        texture("sea-hermit-\(open)", hermitSize) { c in
            for x: CGFloat in [44, 66, 120, 142] { tube(c, [(x, 40), (x + (x < 90 ? -20 : 20), 26), (x + (x < 90 ? -24 : 24), 5)], Sea.orange, 9, line: 4) }
            // Cup on its back
            stroke(c, [(146, 140), (186, 130), (152, 92)], ink, 18); stroke(c, [(146, 140), (186, 130), (152, 92)], Sea.porcelain, 9)
            filled(c, soft([(46, 60), (144, 60), (162, 160), (32, 160)]), Sea.porcelain) { bar(c, 0, 138, 190, 9, Sea.rgb(0x2F6FD0)); blossom(c, 98, 108, 20, Sea.rgb(0x2F6FD0)) }
            inked(c, soft([(46, 22), (142, 22), (150, 60), (94, 80), (38, 60)]), Sea.orange)
            for x: CGFloat in [74, 110] { tube(c, [(x, 64), (x, 84)], Sea.orange, 7, line: 4); eye(c, x, 92, 14, look: (0.2, 0.1)) }
            stroke(c, [(76, 44), (92, 34), (110, 44)], ink, 5)
            for (x, s): (CGFloat, CGFloat) in [(22, -1), (166, 1)] {
                inked(c, soft([(x, 34), (x + s * 26, 50), (x + s * (open ? 26 : 8), 84), (x, 62), (x - s * (open ? 18 : 4), 82), (x - s * 18, 50)]), Sea.red, line: 5)
            }
        }
    }

    // MARK: - Burger bar

    static let submarineSize = CGSize(width: 1260, height: 640)
    /// The conning tower's hatch (texture points): where the captain looks out.
    static let submarineHatch = CGPoint(x: 560, y: 500)
    /// A stranded yellow-orange submarine: patched hull, awning over the entrance, big portholes.
    static func submarine() -> SKTexture {
        texture("sea-submarine", submarineSize, scale: 1.5) { c in
            // Tail with screw
            inked(c, soft([(1080, 200), (1200, 320), (1236, 420), (1150, 400), (1040, 320)]), dark(Sea.hull), line: 8)
            inked(c, soft([(1080, 170), (1200, 60), (1236, 0), (1130, 10), (1040, 90)]), dark(Sea.hull), line: 8)
            for s: CGFloat in [-1, 1] { inked(c, soft([(1212, 200), (1256, 200 + s * 60), (1228, 200 + s * 110), (1196, 200 + s * 50)]), Sea.brass, line: 7) }
            // Tower
            filled(c, soft([(430, 320), (700, 320), (680, 500), (640, 520), (460, 520), (420, 490)]), Sea.hull, line: 9) { bar(c, 380, 440, 360, 16, Sea.red) }
            window(c, 500, 400, 24); window(c, 606, 400, 24)
            let hull = soft([(40, 60), (140, -40), (1080, -40), (1230, 180), (1120, 330), (820, 390), (260, 380), (60, 270)])
            filled(c, hull, Sea.hull, line: 10) {
                bar(c, 0, 0, 1260, 78, Sea.red); bar(c, 0, 78, 1260, 10, ink)
                stroke(c, [(90, 250), (240, 350), (700, 366)], lite(Sea.hull, 0.6), 18)
                for x: CGFloat in [330, 620, 900] { stroke(c, [(x, 80), (x + 14, 240), (x, 400)], dark(Sea.hull, 0.2), 5) }
                for i in 0..<22 { let x = 60 + CGFloat(i) * 54; dot(c, x, 102, 5, nil, dark(Sea.hull, 0.45)) }
                // Patches
                for (x, y, k): (CGFloat, CGFloat, Int) in [(930, 290, 1), (250, 140, 0)] {
                    inked(c, poly([(x, y), (x + 84, y + 10), (x + 78, y + 66), (x - 6, y + 58)]), Sea.cloth[k + 4], line: 5)
                    for d: CGFloat in [10, 34, 58] { stroke(c, [(x + d, y + 70), (x + d + 4, y + 52)], ink, 4) }
                }
            }
            for x: CGFloat in [190, 390, 790, 990] {
                inked(c, ellipse(x, 226, 62, 62), Sea.brass, line: 7)
                filled(c, ellipse(x, 226, 47, 47), Sea.rgb(0xFFE89A), line: 6) {
                    c.addPath(soft([(x - 50, 150), (x + 50, 150), (x + 50, 204), (x, 214), (x - 50, 204)])); c.setFillColor(Sea.coral.cgColor); c.fillPath()
                    stroke(c, [(x - 24, 206), (x + 4, 256)], .white, 9)
                }
                for i in 0..<8 { let a = CGFloat(i) / 8 * 2 * .pi; dot(c, x + cos(a) * 55, 226 + sin(a) * 55, 4, nil, ink) }
            }
            // Entrance with striped awning
            inked(c, rounded(CGRect(x: 510, y: -20, width: 160, height: 240), 60), dark(Sea.mahogany, 0.3), line: 8)
            for x: CGFloat in [530, 596] {
                inked(c, rounded(CGRect(x: x, y: -20, width: 56, height: 210), 26), Sea.teal, line: 6)
                filled(c, ellipse(x + 28, 130, 17, 24), Sea.rgb(0xFFE89A), line: 4) {}
            }
            for i in 0..<6 {
                let x = 470 + CGFloat(i) * 40
                inked(c, soft([(x + 6, 262), (x + 34, 262), (x + 46, 196), (x + 20, 172), (x - 6, 196)]), i % 2 == 0 ? Sea.red : .white, line: 5)
            }
            inked(c, rounded(CGRect(x: 480, y: 252, width: 222, height: 18), 8), Sea.brass, line: 5)
            // Half sunk in the sand
            inked(c, soft([(0, -30), (1260, -30), (1240, 22), (1000, 40), (860, 10), (700, 8), (640, -20), (520, -20), (460, 12), (240, 34), (40, 24)]), Sea.sand, line: 7)
            bar(c, 0, -10, 1260, 14, Sea.sand)
        }
    }

    static let periscopeSize = CGSize(width: 110, height: 220)
    static func periscope() -> SKTexture {
        texture("sea-periscope", periscopeSize) { c in
            tube(c, [(36, 0), (36, 150), (40, 184), (74, 184)], Sea.tin, 24, line: 6)
            inked(c, ellipse(84, 184, 17, 25), Sea.brass)
            eye(c, 88, 184, 14, look: (0.5, 0), lid: Sea.brass, droop: 0.3)
        }
    }

    static let neonSize = CGSize(width: 460, height: 300)
    /// Neon sign: a burger and the bar's name. `lit` 0 = off, 1/2 = the two flashing states.
    static func burgerNeon(_ lit: Int) -> SKTexture {
        texture("sea-neon-\(lit)", neonSize) { c in
            for x: CGFloat in [110, 350] { tube(c, [(x, 0), (x, 60)], Sea.tin, 12, line: 5) }
            inked(c, rounded(CGRect(x: 20, y: 40, width: 420, height: 240), 40), Sea.rgb(0x1B2340), line: 8)
            func neon(_ pts: [P], _ col: NSColor, _ on: Bool) {
                stroke(c, pts, (on ? col : dark(col, 0.6)).withAlphaComponent(on ? 0.35 : 0.5), 18); stroke(c, pts, on ? col : dark(col, 0.6), 8)
                if on { stroke(c, pts, .white, 3) }
            }
            // Bun, salad, patty, bun; the top lifts off on every other beat.
            let up: CGFloat = lit == 2 ? 14 : 0, on = lit > 0
            neon([(142, 198 + up), (150, 252 + up), (230, 262 + up), (310, 252 + up), (318, 198 + up), (230, 198 + up), (142, 198 + up)], Sea.orange, on)
            for x: CGFloat in [196, 230, 264] { neon([(x, 226 + up), (x + 8, 230 + up)], Sea.yellow, on) }
            neon([(132, 180), (160, 192), (185, 172), (210, 190), (235, 172), (260, 190), (285, 172), (305, 190), (328, 180)], Sea.lime, on)
            neon([(138, 156), (322, 156)], Sea.red, on)
            neon([(142, 134), (150, 108), (230, 106), (310, 108), (318, 134), (230, 134), (142, 134)], Sea.orange, on)
            drawText(c, "ZUM NASSEN BRÖTCHEN", in: CGRect(x: 30, y: 52, width: 400, height: 42), size: 34, color: lit == 2 ? Sea.pink : (lit == 1 ? Sea.rgb(0x8FE3FF) : Sea.tin), stroke: 2)
            for i in 0..<16 {
                let x = 44 + CGFloat(i % 8) * 53, y: CGFloat = i < 8 ? 268 : 46
                inked(c, ellipse(x, y, 7, 7), lit > 0 && i % 2 == lit - 1 ? Sea.yellow : Sea.rgb(0x7A6A3A), line: 2.5)
            }
        }
    }

    static let menuBoardSize = CGSize(width: 170, height: 220)
    static func menuBoard() -> SKTexture {
        texture("sea-menu", menuBoardSize) { c in
            tube(c, [(30, 200), (16, 6)], Sea.spruce, 10, line: 4); tube(c, [(140, 200), (154, 6)], Sea.spruce, 10, line: 4)
            inked(c, rounded(CGRect(x: 18, y: 40, width: 134, height: 170), 8), Sea.spruce)
            inked(c, rounded(CGRect(x: 28, y: 50, width: 114, height: 150), 4), Sea.rgb(0x24403A), line: 4)
            for (i, t) in ["HEUTE:", "BURGER", "MORGEN:", "BURGER"].enumerated() {
                drawText(c, t, in: CGRect(x: 30, y: 164 - CGFloat(i) * 35, width: 110, height: 32), size: 25, color: i % 2 == 0 ? .white : Sea.yellow, stroke: 1)
            }
        }
    }

    static let galleySize = CGSize(width: 1920, height: 860)
    /// Inside the submarine: riveted ribs, portholes onto the sea, pipes, shelves of bowls and bottles.
    static func galley() -> SKTexture {
        texture("sea-galley", galleySize, scale: 1.5) { c in
            let wall = Sea.rgb(0x2E8C8A)
            bar(c, 0, 0, 1920, 860, wall)
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [dark(wall, 0.45).cgColor, wall.cgColor, lite(wall, 0.15).cgColor] as CFArray, locations: [0, 0.5, 1])!
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: 860), end: .zero, options: [])
            // Checkered wainscot
            for i in 0..<48 { for r in 0..<3 { bar(c, CGFloat(i) * 40, CGFloat(r) * 40, 40, 40, (i + r) % 2 == 0 ? Sea.cream : Sea.coral) } }
            tube(c, [(-20, 128), (1940, 128)], Sea.brass, 14, line: 6)
            // Ribs with rivets
            for x: CGFloat in [40, 420, 980, 1500, 1880] {
                inked(c, CGPath(rect: CGRect(x: x - 22, y: 128, width: 44, height: 760), transform: nil), dark(wall, 0.25), line: 7)
                for y in stride(from: CGFloat(160), to: 860, by: 62) { inked(c, ellipse(x, y, 7, 7), Sea.brass, line: 3) }
            }
            // Portholes
            for (i, x) in [CGFloat(230), 1240, 1690].enumerated() {
                inked(c, ellipse(x, 450, 128, 128), Sea.brass, line: 9)
                filled(c, ellipse(x, 450, 102, 102), Sea.rgb(0x37A6D6), line: 7) {
                    blossom(c, x - 40, 490, 40, Sea.rgb(0x63C2E8)); blossom(c, x + 46, 440, 30, Sea.rgb(0x63C2E8))
                    c.addPath(soft([(x - 130, 320), (x + 130, 320), (x + 130, 390), (x, 410), (x - 130, 390)])); c.setFillColor(Sea.sand.cgColor); c.fillPath()
                    tube(c, [(x - 50 + CGFloat(i) * 40, 380), (x - 60 + CGFloat(i) * 40, 440), (x - 40 + CGFloat(i) * 40, 500)], Sea.rgb(0x3FA64B), 10, line: 4)
                    stroke(c, [(x - 70, 420), (x - 20, 520)], NSColor(white: 1, alpha: 0.7), 14)
                }
                for k in 0..<10 { let a = CGFloat(k) / 10 * 2 * .pi; inked(c, ellipse(x + cos(a) * 115, 450 + sin(a) * 115, 6, 6), dark(Sea.brass), line: 2) }
            }
            // Pipes with valves and a pressure gauge
            for (y, col): (CGFloat, NSColor) in [(760, Sea.red), (716, Sea.tin)] {
                tube(c, [(-20, y), (1940, y)], col, 22, line: 6)
                for x: CGFloat in [160, 620, 1120, 1640] { inked(c, rounded(CGRect(x: x, y: y - 18, width: 28, height: 36), 5), dark(col), line: 5) }
            }
            inked(c, ellipse(330, 690, 46, 46), Sea.brass, line: 6); inked(c, ellipse(330, 690, 34, 34), .white, line: 4); stroke(c, [(330, 690), (350, 712)], Sea.red, 6)
            for a in stride(from: CGFloat(0.2), to: 3.1, by: 0.48) { stroke(c, [(330 + cos(a) * 24, 690 + sin(a) * 24), (330 + cos(a) * 31, 690 + sin(a) * 31)], ink, 3) }
            // Kitchen shelves in the middle
            for (r, y) in [CGFloat(560), 440].enumerated() {
                tube(c, [(470, y), (930, y)], Sea.spruce, 14, line: 5)
                for i in 0..<7 {
                    let x = 500 + CGFloat(i) * 64
                    if (i + r) % 3 == 0 { // bottle
                        inked(c, soft([(x - 14, y + 8), (x + 14, y + 8), (x + 14, y + 54), (x + 5, y + 66), (x + 5, y + 88), (x - 5, y + 88), (x - 5, y + 66), (x - 14, y + 54)]), Sea.cloth[(i + r) % 7], line: 5)
                    } else { // stack of bowls
                        for k in 0..<3 { inked(c, soft([(x - 14, y + 8 + CGFloat(k) * 15), (x + 14, y + 8 + CGFloat(k) * 15), (x + 26, y + 30 + CGFloat(k) * 15), (x - 26, y + 30 + CGFloat(k) * 15)]), [Sea.porcelain, Sea.coral, Sea.yellow][k], line: 4) }
                    }
                }
            }
        }
    }

    static let galleyFloorSize = CGSize(width: 1960, height: 340)
    static func galleyFloor() -> SKTexture {
        texture("sea-galley-floor", galleyFloorSize, scale: 1.5) { c in
            bar(c, 0, 0, 1960, 330, Sea.rgb(0xB06B3A))
            for r in 0..<6 {
                let y = 330 - pow(CGFloat(r + 1) / 6, 1.35) * 330
                stroke(c, [(0, y), (1960, y)], dark(Sea.rgb(0xB06B3A), 0.45), 5)
                for i in 0..<9 { let x = CGFloat(i) * 240 + (r % 2 == 0 ? 60 : 180); stroke(c, [(x, y), (x, y + 60)], dark(Sea.rgb(0xB06B3A), 0.3), 4) }
            }
            bar(c, 0, 318, 1960, 14, ink)
        }
    }

    static let counterSize = CGSize(width: 900, height: 200)
    /// The bar in front of the cook, with a stove top, the order bell and stacks of bowls.
    static func counter() -> SKTexture {
        texture("sea-counter", counterSize) { c in
            filled(c, rounded(CGRect(x: 20, y: -20, width: 860, height: 170), 20), Sea.mahogany, line: 8) {
                for i in 0..<9 { c.addPath(rounded(CGRect(x: 40 + CGFloat(i) * 94, y: 16, width: 74, height: 96), 10)); c.setFillColor(lite(Sea.mahogany, 0.14).cgColor); c.fillPath()
                    blossom(c, 77 + CGFloat(i) * 94, 64, 22, Sea.brass) }
                bar(c, 0, 0, 900, 12, Sea.brass)
            }
            inked(c, rounded(CGRect(x: 4, y: 132, width: 892, height: 30), 12), Sea.spruce, line: 7)
            // Bell
            inked(c, soft([(770, 158), (826, 158), (822, 184), (798, 200), (774, 184)]), Sea.yellow, line: 5); dot(c, 798, 190, 5, nil, ink)
            for k in 0..<2 { let y = 160 + CGFloat(k) * 14; inked(c, soft([(70, y), (110, y), (124, y + 22), (56, y + 22)]), [Sea.porcelain, Sea.coral][k], line: 4) }
        }
    }

    static let stoolSize = CGSize(width: 90, height: 120)
    static func stool() -> SKTexture {
        texture("sea-stool", stoolSize) { c in
            tube(c, [(45, 90), (45, 12)], Sea.tin, 10, line: 5); inked(c, ellipse(45, 10, 30, 8), Sea.tin, line: 5)
            inked(c, soft([(6, 88), (84, 88), (86, 112), (4, 112)]), Sea.red)
        }
    }

    static let burgerTableSize = CGSize(width: 260, height: 180)
    static func burgerTable(_ k: Int) -> SKTexture {
        texture("sea-table-\(k % 2)", burgerTableSize) { c in
            tube(c, [(130, 100), (130, 14)], Sea.tin, 18, line: 6); inked(c, ellipse(130, 12, 60, 10), Sea.tin)
            filled(c, ellipse(130, 108, 122, 28), k % 2 == 0 ? Sea.cream : Sea.teal, line: 7) {
                for i in 0..<9 { stroke(c, [(CGFloat(i) * 34 - 4, 70), (CGFloat(i) * 34 + 10, 140)], Sea.coral, 8) }
            }
            for (x, y): (CGFloat, CGFloat) in [(84, 112), (176, 108)] {
                inked(c, ellipse(x, y, 40, 10), Sea.porcelain, line: 5)
                c.saveGState(); c.translateBy(x: x - 32, y: y); c.scaleBy(x: 0.64, y: 0.64); drawBurger(c); c.restoreGState()
            }
        }
    }

    static let burgerSize = CGSize(width: 100, height: 84)
    static func burger() -> SKTexture { texture("sea-burger", burgerSize) { drawBurger($0) } }

    /// A burger of the house, with a kelp leaf hanging out (100 x 84, from the origin).
    private static func drawBurger(_ c: CGContext) {
        inked(c, soft([(10, 4), (90, 4), (94, 24), (6, 24)]), Sea.spruce, line: 5)
        inked(c, rounded(CGRect(x: 7, y: 20, width: 86, height: 15), 7), Sea.rgb(0x7A3F22), line: 4)
        inked(c, poly([(14, 37), (88, 37), (72, 22), (58, 35)]), Sea.yellow, line: 3)
        inked(c, soft([(2, 42), (16, 30), (30, 42), (44, 30), (58, 42), (72, 30), (86, 42), (100, 32), (94, 50), (6, 50)]), Sea.lime, line: 4)
        filled(c, soft([(4, 44), (96, 44), (94, 72), (66, 86), (34, 86), (6, 72)]), Sea.rgb(0xE8A04E), line: 5) { dot(c, 30, 70, 12, 5, lite(Sea.rgb(0xE8A04E))) }
        for (x, y): (CGFloat, CGFloat) in [(34, 60), (50, 70), (66, 60), (78, 66), (50, 56)] { dot(c, x, y, 3.5, 2.5, Sea.cream) }
    }

    static let toppingSize = CGSize(width: 90, height: 64)
    /// What flies around on a drop: kelp leaf, tomato slice, cheese, chips.
    static func topping(_ k: Int) -> SKTexture {
        texture("sea-topping-\(k % 4)", toppingSize) { c in
            switch k % 4 {
            case 0: inked(c, soft([(4, 30), (20, 50), (36, 44), (52, 60), (68, 44), (88, 36), (70, 12), (50, 18), (34, 4), (18, 16)]), Sea.lime, line: 4); stroke(c, [(14, 30), (76, 34)], dark(Sea.lime), 3)
            case 1:
                inked(c, ellipse(45, 32, 38, 26), Sea.red, line: 5)
                for a in stride(from: CGFloat(0.3), to: 6, by: 1.26) { dot(c, 45 + cos(a) * 20, 32 + sin(a) * 13, 8, 5, lite(Sea.coral)) }
            case 2:
                filled(c, poly([(6, 10), (80, 6), (84, 52), (12, 58)]), Sea.yellow, line: 5) { dot(c, 30, 38, 8, nil, dark(Sea.yellow)); dot(c, 60, 24, 6, nil, dark(Sea.yellow)) }
            default:
                for (i, x) in [CGFloat(26), 38, 52, 64].enumerated() { inked(c, rounded(CGRect(x: x - 5, y: 22, width: 11, height: 34 + CGFloat(i % 2) * 6), 3), Sea.yellow, line: 3) }
                inked(c, poly([(16, 34), (74, 34), (64, 4), (26, 4)]), Sea.red, line: 4)
            }
        }
    }

    static let grillSize = CGSize(width: 230, height: 70)
    static func grill() -> SKTexture {
        texture("sea-grill", grillSize) { c in
            inked(c, rounded(CGRect(x: 8, y: 4, width: 214, height: 34), 8), Sea.rgb(0x4A5568), line: 5)
            for x: CGFloat in [36, 74, 156, 194] { inked(c, ellipse(x, 20, 8, 8), Sea.red, line: 3) }
            inked(c, rounded(CGRect(x: 2, y: 34, width: 226, height: 12), 5), Sea.rgb(0x2D3542), line: 4)
            for x: CGFloat in [46, 115, 184] { inked(c, rounded(CGRect(x: x - 28, y: 45, width: 56, height: 15), 7), Sea.rgb(0x7A3F22), line: 4) }
        }
    }

    static let grannySize = CGSize(width: 300, height: 350)
    /// The tops of her tubes (from the bottom center), where the steam comes out.
    static let grannyTubes = [CGPoint(x: -92, y: 226), CGPoint(x: 2, y: 326), CGPoint(x: 92, y: 262)]
    /// Oma Schwamm, the grill cook: a cluster of raspberry chimney sponges, steaming from every tube, with
    /// little round glasses, a spotted headscarf and an apron (her arms are separate).
    static func grannySponge(_ laugh: Bool) -> SKTexture {
        texture("sea-granny-\(laugh)", grannySize) { c in
            let col = Sea.rgb(0xD94F86), hole = dark(col, 0.6)
            func chimney(_ x: CGFloat, _ top: CGFloat, _ w: CGFloat, _ bend: CGFloat) {
                let body = soft([(x - bend - w * 0.4, -20), (x - bend + w * 0.4, -20), (x + w * 0.62, top * 0.45), (x + w * 0.5, top * 0.8), (x + w * 0.62, top + 8),
                                 (x - w * 0.62, top + 8), (x - w * 0.5, top * 0.8), (x - w * 0.62, top * 0.45)])
                filled(c, body, col, line: 7) {
                    for i in 0..<5 { let u = (CGFloat(i) - 2) / 2; stroke(c, [(x - bend + u * w * 0.4, 0), (x + u * w * 0.6, top * 0.5), (x + u * w * 0.5, top)], dark(col, 0.14), 4) }
                }
                inked(c, ellipse(x, top, w * 0.5, w * 0.17), lite(col, 0.3), line: 6)
                dot(c, x, top, w * 0.35, w * 0.1, hole)
            }
            chimney(58, 226, 84, -26); chimney(242, 262, 88, 26); chimney(152, 326, 156, 0)
            // Buds growing on the sides
            for (x, y): (CGFloat, CGFloat) in [(38, 120), (264, 150)] { inked(c, ellipse(x, y, 17, 15), col, line: 5); dot(c, x, y + 4, 7, 4, hole) }
            // Headscarf, tied at the side
            filled(c, soft([(74, 262), (230, 262), (236, 300), (152, 318), (68, 300)]), Sea.teal, line: 6) {
                for i in 0..<9 { dot(c, 72 + CGFloat(i) * 20, i % 2 == 0 ? 276 : 296, 5, nil, .white) }
            }
            inked(c, poly([(228, 282), (262, 300), (258, 276)]), Sea.teal, line: 4); inked(c, poly([(228, 282), (256, 256), (238, 248)]), Sea.teal, line: 4)
            // Glasses, wrinkles, mouth
            for x: CGFloat in [120, 184] {
                eye(c, x, 222, 19, look: (0, -0.3), lid: lite(col, 0.15), droop: 0.3)
                c.setStrokeColor(Sea.brass.cgColor); c.setLineWidth(6); c.strokeEllipse(in: CGRect(x: x - 29, y: 193, width: 58, height: 58))
                c.setStrokeColor(ink.cgColor); c.setLineWidth(2.5); c.strokeEllipse(in: CGRect(x: x - 33, y: 189, width: 66, height: 66))
            }
            stroke(c, [(149, 226), (155, 226)], Sea.brass, 7)
            for x: CGFloat in [98, 206] { dot(c, x, 180, 13, 8, Sea.coral) }
            if laugh {
                filled(c, soft([(118, 180), (186, 180), (178, 138), (152, 130), (126, 138)]), Sea.rgb(0x6A1035), line: 5) { dot(c, 152, 138, 22, 10, Sea.coral); bar(c, 146, 166, 13, 12, .white) }
            } else {
                stroke(c, [(120, 172), (152, 150), (184, 172)], ink, 6)
            }
            // Apron
            filled(c, soft([(92, -20), (212, -20), (214, 108), (90, 108)]), Sea.cream, line: 6) { for i in 0..<7 { bar(c, 80 + CGFloat(i) * 22, -20, 9, 130, Sea.lime) } }
            inked(c, rounded(CGRect(x: 124, y: 34, width: 56, height: 34), 8), .white, line: 4)
        }
    }

    static let grannyArmSize = CGSize(width: 70, height: 220)
    /// A thin finger of sponge with a spatula (root at the bottom).
    static func grannyArm() -> SKTexture {
        texture("sea-granny-arm", grannyArmSize) { c in
            tube(c, [(35, 120), (35, 164)], Sea.spruce, 7, line: 4)
            inked(c, rounded(CGRect(x: 11, y: 160, width: 48, height: 52), 8), Sea.tin, line: 5)
            for x: CGFloat in [25, 35, 45] { stroke(c, [(x, 172), (x, 200)], ink, 4) }
            tube(c, [(35, 10), (24, 60), (35, 116)], Sea.rgb(0xD94F86), 22, line: 6)
            inked(c, ellipse(35, 120, 18, 16), lite(Sea.rgb(0xD94F86), 0.2), line: 5)
        }
    }

    static let curtainBubbleSize = CGSize(width: 260, height: 260)
    /// A solid bubble for the scene-change curtain (nothing shows through).
    static func curtainBubble(_ k: Int) -> SKTexture {
        texture("sea-curtain-\(k % 4)", curtainBubbleSize, scale: 1) { c in
            let col = [Sea.rgb(0x38B6E3), Sea.rgb(0x5CCBEE), Sea.rgb(0x2C9FD0), Sea.rgb(0x7FDCEB)][k % 4]
            filled(c, ellipse(130, 130, 122, 122), col, line: 8) {
                let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [lite(col, 0.45).cgColor, col.cgColor, dark(col, 0.12).cgColor] as CFArray, locations: [0, 0.55, 1])!
                c.drawRadialGradient(g, startCenter: CGPoint(x: 95, y: 175), startRadius: 0, endCenter: CGPoint(x: 120, y: 140), endRadius: 150, options: [.drawsAfterEndLocation])
                c.setStrokeColor(NSColor.white.cgColor); c.setLineWidth(15); c.setLineCap(.round)
                c.addArc(center: CGPoint(x: 130, y: 130), radius: 88, startAngle: 1.8, endAngle: 2.8, clockwise: false); c.strokePath()
                dot(c, 186, 74, 11, nil, NSColor(white: 1, alpha: 0.8))
            }
        }
    }

    /// A solid snowball for the snowstorm curtain: white with icy blue shading.
    static func curtainSnowball(_ k: Int) -> SKTexture {
        texture("ski-curtain-ball-\(k % 4)", curtainBubbleSize, scale: 1) { c in
            let col = [Sea.rgb(0xFFFFFF), Sea.rgb(0xEEF5FC), Sea.rgb(0xDCEAF7), Sea.rgb(0xF5FAFF)][k % 4]
            filled(c, ellipse(130, 130, 122, 122), col, line: 8) {
                let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [NSColor.white.cgColor, col.cgColor, Sea.rgb(0xA9C8E6).cgColor] as CFArray, locations: [0, 0.6, 1])!
                c.drawRadialGradient(g, startCenter: CGPoint(x: 100, y: 170), startRadius: 0, endCenter: CGPoint(x: 125, y: 140), endRadius: 150, options: [.drawsAfterEndLocation])
                for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(80, 90, 9), (170, 70, 7), (190, 150, 6), (110, 190, 5)] { dot(c, x, y, r, nil, Sea.rgb(0xC6DCF0)) }
            }
        }
    }

    /// A big inked snowflake for the snowstorm curtain.
    static func curtainFlake(_ k: Int) -> SKTexture {
        texture("ski-curtain-flake-\(k % 3)", curtainBubbleSize, scale: 1) { c in
            let m = CGPoint(x: 130, y: 130), r: CGFloat = 112, tint = [Sea.rgb(0xFFFFFF), Sea.rgb(0xCFE6FA), Sea.rgb(0xA8D4F5)][k % 3]
            let arms = CGMutablePath()
            for i in 0..<6 {
                let a = CGFloat(i) * .pi / 3 + 0.26
                let tip = CGPoint(x: m.x + cos(a) * r, y: m.y + sin(a) * r)
                arms.move(to: m); arms.addLine(to: tip)
                for f: CGFloat in [0.45, 0.72] {
                    let b = CGPoint(x: m.x + cos(a) * r * f, y: m.y + sin(a) * r * f), l = r * (0.5 - 0.25 * f)
                    for s: CGFloat in [-0.7, 0.7] { arms.move(to: b); arms.addLine(to: CGPoint(x: b.x + cos(a + s) * l, y: b.y + sin(a + s) * l)) }
                }
            }
            c.setLineCap(.round); c.setLineJoin(.round)
            c.addPath(arms); c.setStrokeColor(ink.cgColor); c.setLineWidth(26); c.strokePath()
            c.addPath(arms); c.setStrokeColor(tint.cgColor); c.setLineWidth(13); c.strokePath()
            dot(c, 130, 130, 24, 8, tint)
        }
    }

    static let octoSize = CGSize(width: 260, height: 300)
    /// The octopus cook's head and apron (his arms are separate).
    static func octoCook(_ shout: Bool) -> SKTexture {
        texture("sea-octo-\(shout)", octoSize) { c in
            let col = Sea.purple
            inked(c, soft([(70, -20), (190, -20), (196, 90), (64, 90)]), .white, line: 6)
            inked(c, rounded(CGRect(x: 104, y: 20, width: 52, height: 30), 6), .white, line: 4)
            filled(c, soft([(56, 70), (204, 70), (244, 130), (226, 220), (130, 252), (34, 220), (16, 130)]), col, line: 7) {
                for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(52, 180, 9), (70, 204, 6), (212, 170, 8), (196, 200, 6), (204, 110, 6)] { dot(c, x, y, r, nil, lite(col)) }
            }
            // Chef's hat, squashed to one side
            blob(c, [ellipse(96, 262, 30, 25), ellipse(132, 272, 34, 26), ellipse(170, 258, 28, 24)], .white, line: 5)
            inked(c, soft([(88, 222), (176, 218), (180, 246), (86, 250)]), .white, line: 5)
            eye(c, 96, 164, 27, look: (0.2, -0.3), lid: dark(col, 0.1), droop: 0.2); eye(c, 164, 164, 27, look: (-0.2, -0.3), lid: dark(col, 0.1), droop: 0.2)
            if shout { filled(c, ellipse(130, 104, 28, 24), Sea.rgb(0x5A1038), line: 5) { dot(c, 130, 88, 20, 11, Sea.coral) } } else { stroke(c, [(106, 106), (130, 94), (154, 106)], ink, 6) }
            // Moustache
            inked(c, soft([(130, 132), (176, 142), (208, 118), (170, 114), (130, 122), (90, 114), (52, 118), (84, 142)]), NSColor(white: 0.16, alpha: 1), line: 4)
            for x: CGFloat in [64, 196] { dot(c, x, 134, 12, 8, Sea.pink) }
        }
    }

    static let octoArmSize = CGSize(width: 90, height: 230)
    /// One arm: root at the bottom, curling tip at the top.
    static func octoArm() -> SKTexture {
        texture("sea-octo-arm", octoArmSize) { c in
            let pts: [P] = [(42, 4), (30, 70), (58, 140), (46, 200), (66, 218)]
            stroke(c, pts, ink, 40); stroke(c, pts, Sea.purple, 28)
            for (x, y): (CGFloat, CGFloat) in [(45, 36), (44, 66), (52, 98), (60, 130), (60, 162)] { inked(c, ellipse(x, y, 7, 6), Sea.pink, line: 2.5) }
        }
    }

    static let pufferSize = CGSize(width: 260, height: 260)
    /// The pufferfish waiter; `full` = blown up like a spiky ball.
    static func puffer(_ full: Bool) -> SKTexture {
        texture("sea-puffer-\(full)", pufferSize) { c in
            let col = Sea.rgb(0xF6C445), r: CGFloat = full ? 94 : 66, cy: CGFloat = full ? 120 : 90
            for i in 0..<(full ? 18 : 10) {
                let a = CGFloat(i) / CGFloat(full ? 18 : 10) * 2 * .pi + 0.1, len: CGFloat = full ? 28 : 12
                inked(c, poly([(130 + cos(a - 0.1) * (r - 6), cy + sin(a - 0.1) * (r - 6)), (130 + cos(a) * (r + len), cy + sin(a) * (r + len)), (130 + cos(a + 0.1) * (r - 6), cy + sin(a + 0.1) * (r - 6))]), dark(col), line: 4)
            }
            filled(c, ellipse(130, cy, r, r * 0.97), col, line: 7) {
                dot(c, 130, cy - r * 0.75, r, r * 0.8, Sea.cream)
                for (x, y): (CGFloat, CGFloat) in [(-0.5, 0.6), (0.45, 0.68), (0, 0.8)] { dot(c, 130 + x * r, cy + y * r, 8, 6, dark(col)) }
            }
            inked(c, poly([(130, cy - r * 0.62), (104, cy - r * 0.46), (104, cy - r * 0.78)]), ink, line: 2); inked(c, poly([(130, cy - r * 0.62), (156, cy - r * 0.46), (156, cy - r * 0.78)]), ink, line: 2)
            let e: CGFloat = full ? 26 : 20
            eye(c, 130 - r * 0.4, cy + r * 0.28, e, look: (0.1, -0.2), lid: full ? nil : dark(col, 0.1), droop: 0.45)
            eye(c, 130 + r * 0.4, cy + r * 0.28, e, look: (-0.1, -0.2), lid: full ? nil : dark(col, 0.1), droop: 0.45)
            stroke(c, [(130 - r * 0.7, cy + r * 0.72), (130 - r * 0.2, cy + r * 0.56)], ink, 7); stroke(c, [(130 + r * 0.7, cy + r * 0.72), (130 + r * 0.2, cy + r * 0.56)], ink, 7)
            if full { filled(c, ellipse(130, cy - 18, 22, 18), Sea.rgb(0x7A1430), line: 5) {} } else { stroke(c, [(110, cy - 24), (130, cy - 12), (150, cy - 24)], ink, 6) }
        }
    }

    // MARK: - Jellyfish meadow

    static let jellySize = CGSize(width: 190, height: 150)
    static func jellyBell(_ k: Int, shades: Bool) -> SKTexture {
        texture("sea-jelly-\(k % 5)-\(shades)", jellySize) { c in
            let col = Sea.jelly[k % Sea.jelly.count]
            let bell = CGMutablePath()
            bell.move(to: CGPoint(x: 10, y: 34))
            bell.addCurve(to: CGPoint(x: 180, y: 34), control1: CGPoint(x: 4, y: 182), control2: CGPoint(x: 186, y: 182))
            for i in 0..<5 { let x = 180 - CGFloat(i) * 34; bell.addQuadCurve(to: CGPoint(x: x - 34, y: 34), control: CGPoint(x: x - 17, y: 4)) }
            bell.closeSubpath()
            filled(c, bell, col.withAlphaComponent(0.88), line: 6) {
                dot(c, 60, 106, 18, 24, NSColor(white: 1, alpha: 0.65))
                for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(100, 126, 9), (132, 112, 12), (152, 82, 8), (30, 72, 7)] { dot(c, x, y, r, nil, dark(col, 0.2).withAlphaComponent(0.7)) }
                bar(c, 0, 30, 190, 9, lite(col, 0.6))
            }
            if shades {
                stroke(c, [(40, 76), (150, 76)], ink, 7)
                for x: CGFloat in [70, 120] { inked(c, soft([(x - 24, 82), (x + 24, 82), (x + 18, 50), (x - 18, 50)]), ink, line: 2); stroke(c, [(x - 10, 60), (x - 2, 74)], .white, 4) }
            } else {
                eye(c, 72, 70, 14, look: (0.2, 0.2)); eye(c, 118, 70, 14, look: (-0.2, 0.2))
            }
            stroke(c, [(82, 48), (95, 41), (108, 48)], ink, 4)
        }
    }

    static let jellyArmSize = CGSize(width: 34, height: 150)
    static func jellyArm(_ k: Int) -> SKTexture {
        texture("sea-jelly-arm-\(k % 5)", jellyArmSize) { c in
            let pts: [P] = [(17, 148), (30, 112), (4, 76), (30, 42), (15, 8)]
            stroke(c, pts, ink, 13); stroke(c, pts, lite(Sea.jelly[k % 5], 0.2), 6)
        }
    }

    static let giantFlowerSize = CGSize(width: 220, height: 300)
    /// An anemone that opens its petals on the beat (drawn open).
    static func anemone(_ k: Int) -> SKTexture {
        texture("sea-anemone-\(k % 4)", giantFlowerSize) { c in
            let col = [Sea.coral, Sea.yellow, Sea.pink, Sea.lime][k % 4]
            tube(c, [(110, 4), (100, 70), (110, 170)], Sea.teal, 26, line: 6)
            for i in 0..<10 {
                let a = CGFloat(i) / 10 * 2 * .pi
                let x = 110 + cos(a) * 62, y = 196 + sin(a) * 54
                tube(c, [(110, 196), (x, y), (x + cos(a + 0.5) * 26, y + sin(a + 0.5) * 24)], col, 17, line: 5)
            }
            inked(c, ellipse(110, 196, 34, 30), dark(col), line: 6)
            eye(c, 98, 202, 10, look: (0.2, 0.2)); eye(c, 122, 202, 10, look: (-0.2, 0.2)); stroke(c, [(100, 184), (110, 179), (120, 184)], ink, 4)
        }
    }

    // MARK: - Shell theatre

    static let theatreSize = CGSize(width: 1920, height: 860)
    /// The stage: a huge scallop shell as the back wall, pearl footlights, columns and boxes left and right.
    static func theatre() -> SKTexture {
        texture("sea-theatre", theatreSize, scale: 1.5) { c in
            // Ribbed shell
            let shell = CGMutablePath()
            shell.move(to: CGPoint(x: 960, y: -60))
            let lobes = 13
            for i in 0...lobes {
                let a = CGFloat.pi - CGFloat(i) / CGFloat(lobes) * .pi
                let x = 960 + cos(a) * 780, y = 60 + sin(a) * 700
                if i == 0 { shell.addLine(to: CGPoint(x: x, y: y)) } else {
                    let m = CGFloat.pi - (CGFloat(i) - 0.5) / CGFloat(lobes) * .pi
                    shell.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: 960 + cos(m) * 890, y: 60 + sin(m) * 800))
                }
            }
            shell.closeSubpath()
            filled(c, shell, Sea.pink, line: 11) {
                for i in 0..<lobes {
                    let a = CGFloat.pi - CGFloat(i) / CGFloat(lobes) * .pi, b = CGFloat.pi - CGFloat(i + 1) / CGFloat(lobes) * .pi
                    c.addPath(poly([(960, -20), (960 + cos(a) * 950, 60 + sin(a) * 900), (960 + cos(b) * 950, 60 + sin(b) * 900)]))
                    c.setFillColor((i % 2 == 0 ? Sea.rgb(0xFF9EC7) : Sea.rgb(0xFFC2DC)).cgColor); c.fillPath()
                    stroke(c, [(960, -20), (960 + cos(a) * 950, 60 + sin(a) * 900)], dark(Sea.pink, 0.35), 6)
                }
                for r: CGFloat in [300, 480] { c.setStrokeColor(NSColor(white: 1, alpha: 0.45).cgColor); c.setLineWidth(12); c.addArc(center: CGPoint(x: 960, y: 40), radius: r, startAngle: 0, endAngle: .pi, clockwise: false); c.strokePath() }
            }
            // Side towers with boxes
            for s: CGFloat in [-1, 1] {
                let x = 960 + s * 840
                inked(c, CGPath(rect: CGRect(x: x - 100, y: -20, width: 200, height: 780), transform: nil), Sea.teal, line: 9)
                for y: CGFloat in [250, 470] {
                    inked(c, rounded(CGRect(x: x - 72, y: y, width: 144, height: 150), 66), dark(Sea.teal, 0.6), line: 7)
                    inked(c, soft([(x - 98, y + 34), (x + 98, y + 34), (x + 84, y - 26), (x - 84, y - 26)]), Sea.red, line: 7)
                    for d: CGFloat in [-60, -20, 20, 60] { inked(c, ellipse(x + d, y - 8, 10, 10), Sea.yellow, line: 4) }
                }
                inked(c, soft([(x - 140, 740), (x + 140, 740), (x + 60, 860), (x - 60, 860)]), Sea.coral, line: 9)
                blossom(c, x, 786, 36, .white)
                for y: CGFloat in [30, 100, 170] { inked(c, ellipse(x, y, 20, 20), Sea.yellow, line: 5) }
            }
        }
    }

    static let boardsSize = CGSize(width: 1960, height: 340)
    static func boards() -> SKTexture {
        texture("sea-boards", boardsSize, scale: 1.5) { c in
            bar(c, 0, 60, 1960, 264, Sea.rgb(0x9C4F8E))
            for i in 0..<25 { let x = CGFloat(i) * 82; stroke(c, [(980 + (x - 980) * 0.8, 324), (x, 60)], dark(Sea.rgb(0x9C4F8E), 0.35), 5) }
            bar(c, 0, 318, 1960, 12, ink)
            filled(c, CGPath(rect: CGRect(x: -20, y: -20, width: 2000, height: 96), transform: nil), Sea.navy, line: 8) {}
            for i in 0..<20 {
                let x = 50 + CGFloat(i) * 98
                inked(c, soft([(x - 34, 66), (x + 34, 66), (x + 24, 110), (x - 24, 110)]), Sea.coral, line: 5); inked(c, ellipse(x, 88, 13, 13), Sea.cream, line: 4)
            }
        }
    }

    static let beamSize = CGSize(width: 320, height: 960)
    /// A soft light cone, apex at the top.
    static func lightBeam() -> SKTexture {
        texture("sea-beam", beamSize, scale: 1) { c in
            c.addPath(poly([(150, 960), (170, 960), (310, 0), (10, 0)])); c.clip()
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: [NSColor(white: 1, alpha: 0.75).cgColor, NSColor(white: 1, alpha: 0).cgColor] as CFArray, locations: [0, 1])!
            c.drawLinearGradient(g, start: CGPoint(x: 0, y: 960), end: .zero, options: [])
        }
    }

    static let maestroSize = CGSize(width: 220, height: 300)
    /// The lobster conductor in tails (claws separate).
    static func maestro() -> SKTexture {
        texture("sea-maestro", maestroSize) { c in
            for s: CGFloat in [-1, 1] {
                stroke(c, [(110 + s * 20, 220), (110 + s * 44, 284), (110 + s * 100, 268)], ink, 10); stroke(c, [(110 + s * 20, 220), (110 + s * 44, 284), (110 + s * 100, 268)], Sea.orange, 4)
                for k in 0..<2 { tube(c, [(110 + s * 30, 40), (110 + s * (54 + CGFloat(k) * 22), 26), (110 + s * (60 + CGFloat(k) * 22), 4)], Sea.red, 8, line: 4) }
                inked(c, poly([(110 + s * 10, 70), (110 + s * 66, 66), (110 + s * 54, 4), (110 + s * 34, 30)]), NSColor(white: 0.14, alpha: 1), line: 5)
            }
            filled(c, soft([(50, 30), (170, 30), (186, 110), (160, 180), (60, 180), (34, 110)]), NSColor(white: 0.14, alpha: 1), line: 7) {
                c.addPath(poly([(78, 190), (142, 190), (110, 60)])); c.setFillColor(NSColor.white.cgColor); c.fillPath()
                for y: CGFloat in [84, 106, 128] { dot(c, 110, y, 4, nil, ink) }
            }
            inked(c, soft([(56, 160), (164, 160), (176, 210), (150, 250), (70, 250), (44, 210)]), Sea.red, line: 7)
            inked(c, poly([(110, 162), (78, 178), (78, 146)]), .white, line: 4); inked(c, poly([(110, 162), (142, 178), (142, 146)]), .white, line: 4)
            for x: CGFloat in [84, 136] { tube(c, [(x, 244), (x, 262)], Sea.red, 8, line: 4); eye(c, x, 270, 18, look: (0, -0.2), lid: Sea.red, droop: 0.3) }
            stroke(c, [(76, 206), (96, 192), (110, 200), (124, 192), (144, 206)], NSColor(white: 0.95, alpha: 1), 10)
            stroke(c, [(98, 184), (110, 178), (122, 184)], ink, 5)
        }
    }

    static let clawSize = CGSize(width: 100, height: 170)
    static func claw(baton: Bool) -> SKTexture {
        texture("sea-claw-\(baton)", clawSize) { c in
            if baton { stroke(c, [(56, 110), (92, 168)], ink, 9); stroke(c, [(56, 110), (92, 168)], .white, 4) }
            tube(c, [(40, 8), (36, 50), (46, 84)], NSColor(white: 0.14, alpha: 1), 20, line: 5)
            inked(c, soft([(44, 68), (84, 88), (76, 150), (54, 118), (34, 152), (8, 116), (16, 82)]), Sea.red)
            dot(c, 30, 108, 6, 10, lite(Sea.red))
        }
    }

    static let conchHornSize = CGSize(width: 162, height: 134)
    static func conchHorn() -> SKTexture {
        texture("sea-conch", conchHornSize) { c in
            tube(c, [(8, 24), (40, 30), (64, 50)], Sea.brass, 10, line: 4)
            filled(c, soft([(40, 20), (96, 8), (150, 40), (146, 124), (90, 118), (46, 72)]), Sea.orange) {
                for d: CGFloat in [0, 24, 48] { stroke(c, [(44 + d, 24), (74 + d, 110)], dark(Sea.orange, 0.2), 6) }
            }
            inked(c, ellipse(122, 82, 22, 34), Sea.pink, line: 5); dot(c, 122, 82, 11, 20, dark(Sea.pink, 0.5))
        }
    }

    static let drumSize = CGSize(width: 190, height: 150)
    static func shellDrum() -> SKTexture {
        texture("sea-drum", drumSize) { c in
            filled(c, soft([(24, -10), (166, -10), (186, 120), (4, 120)]), Sea.teal, line: 7) {
                for i in 0..<7 { stroke(c, [(CGFloat(i) * 32, 0), (CGFloat(i) * 32 + 16, 110)], Sea.yellow, 6); stroke(c, [(CGFloat(i) * 32 + 32, 0), (CGFloat(i) * 32 + 16, 110)], Sea.yellow, 6) }
            }
            inked(c, ellipse(95, 116, 84, 26), Sea.cream, line: 7)
        }
    }

    static let crowdSize = CGSize(width: 1000, height: 170)
    /// A dark row of spectators seen from behind: fins, shells, stalk eyes, hats and waving arms.
    static func crowdRow(_ k: Int) -> SKTexture {
        texture("sea-crowd-\(k % 2)", crowdSize, scale: 1) { c in
            let col = k % 2 == 0 ? Sea.rgb(0x1B1440) : Sea.rgb(0x2A1F5C)
            c.setFillColor(col.cgColor)
            for i in 0..<11 {
                let x = 46 + CGFloat(i) * 91, h: CGFloat = 72 + CGFloat((i * 37 + k * 11) % 5) * 9
                c.addPath(soft([(x - 48, -30), (x + 48, -30), (x + 42, h), (x, h + 22), (x - 42, h)])); c.fillPath()
                switch (i + k) % 4 {
                case 0: c.addPath(poly([(x - 22, h), (x - 10, h + 44), (x + 4, h + 10), (x + 16, h + 46), (x + 28, h)])); c.fillPath()
                case 1: for s: CGFloat in [-1, 1] { stroke(c, [(x + s * 14, h), (x + s * 20, h + 40)], col, 9); dot(c, x + s * 20, h + 44, 12, nil, col) }
                case 2: dot(c, x, h + 10, 46, 9, col); dot(c, x, h + 22, 25, 22, col)
                default: for s: CGFloat in [-1, 1] { stroke(c, [(x + s * 36, h * 0.6), (x + s * 48, h + 50)], col, 15) }
                }
            }
        }
    }

    // MARK: - Geode

    static let geodeBowlSize = CGSize(width: 580, height: 190)
    private static let geodeGrey = Sea.rgb(0x8C8FA3)
    private static func crystals(_ c: CGContext, _ range: ClosedRange<CGFloat>, _ y: CGFloat, up: CGFloat) {
        var x = range.lowerBound, i = 0
        while x < range.upperBound {
            let w: CGFloat = 34 + CGFloat(i * 7 % 3) * 9, h = up * (34 + CGFloat(i * 5 % 4) * 11)
            inked(c, poly([(x - 4, y), (x + w * 0.12, y + h * 0.7), (x + w * 0.5, y + h), (x + w * 0.9, y + h * 0.66), (x + w + 4, y)]),
                  [Sea.purple, lite(Sea.purple), Sea.pink][i % 3], line: 4)
            stroke(c, [(x + w * 0.35, y + h * 0.15), (x + w * 0.45, y + h * 0.8)], .white, 3)
            x += w; i += 1
        }
    }

    /// The lower half of the geode: rough stone outside, a rim of crystals.
    static func geodeBowl() -> SKTexture {
        texture("sea-geode-bowl", geodeBowlSize) { c in
            crystals(c, 46...520, 112, up: 1)
            filled(c, poly([(20, 124), (90, 112), (170, 126), (260, 110), (350, 124), (440, 110), (510, 124), (562, 116), (548, 48), (490, 8), (90, 8), (36, 46)]), geodeGrey, line: 8) {
                bar(c, 0, 0, 580, 34, dark(geodeGrey, 0.2))
                specks(31, 26) { x, y, r in dot(c, 40 + x * 500, 14 + y * 90, 4 + r * 10, 3 + r * 6, r > 0.5 ? dark(geodeGrey, 0.18) : lite(geodeGrey, 0.25)) }
                stroke(c, [(150, 120), (170, 80), (150, 50)], dark(geodeGrey, 0.45), 5); stroke(c, [(400, 116), (385, 84), (410, 60)], dark(geodeGrey, 0.45), 5)
            }
        }
    }

    static let geodeBackSize = CGSize(width: 540, height: 300)
    /// The dark, sparkling hollow behind Kalle, so nobody passing behind the stone shows through it.
    static func geodeBack() -> SKTexture {
        texture("sea-geode-back", geodeBackSize) { c in
            let deep = Sea.rgb(0x3A2368)
            filled(c, soft([(10, -30), (530, -30), (540, 130), (440, 270), (270, 310), (100, 270), (0, 130)]), deep, line: 7) {
                for (x, y, h): (CGFloat, CGFloat, CGFloat) in [(60, 60, 110), (130, 110, 120), (210, 150, 110), (300, 150, 120), (380, 110, 130), (460, 60, 110)] {
                    inked(c, poly([(x - 30, y), (x - 24, y + h * 0.6), (x, y + h), (x + 24, y + h * 0.6), (x + 30, y)]), dark(Sea.purple, 0.25), line: 4)
                    stroke(c, [(x - 8, y + 12), (x - 4, y + h * 0.7)], lite(Sea.purple), 4)
                }
                for (x, y): (CGFloat, CGFloat) in [(100, 200), (250, 110), (340, 240), (430, 180), (180, 80), (480, 50)] { dot(c, x, y, 4, nil, .white) }
            }
        }
    }

    static let geodeLidSize = CGSize(width: 580, height: 290)
    /// The upper half; it swings up around its left end.
    static func geodeLid() -> SKTexture {
        texture("sea-geode-lid", geodeLidSize) { c in
            crystals(c, 46...520, 62, up: -1)
            filled(c, poly([(16, 58), (90, 50), (170, 62), (260, 48), (350, 62), (440, 48), (510, 62), (566, 54), (548, 150), (470, 226), (372, 250), (300, 280), (190, 252), (94, 214), (32, 140)]), geodeGrey, line: 8) {
                c.addPath(poly([(60, 150), (110, 200), (200, 238), (300, 264), (230, 200), (130, 140)])); c.setFillColor(lite(geodeGrey, 0.28).cgColor); c.fillPath()
                specks(32, 34) { x, y, r in dot(c, 30 + x * 520, 70 + y * 190, 4 + r * 12, 3 + r * 7, r > 0.45 ? dark(geodeGrey, 0.18) : lite(geodeGrey, 0.2)) }
                stroke(c, [(420, 236), (400, 180), (430, 140), (410, 100)], dark(geodeGrey, 0.45), 5)
            }
            tube(c, [(150, 236), (146, 262), (160, 284)], Sea.rgb(0x3FA64B), 8, line: 3.5)
        }
    }

    static let cucumberSize = CGSize(width: 250, height: 250)
    /// Kalle, the sea cucumber who lives in the geode: knobbly, in shades and a bathrobe, coconut drink in hand.
    static func cucumber(_ sip: Bool) -> SKTexture {
        texture("sea-cucumber-\(sip)", cucumberSize) { c in
            let col = Sea.rgb(0x8FA83E)
            for i in 0..<7 { let a = CGFloat(i) / 6 * .pi; tube(c, [(120 + cos(a) * 30, 206 + sin(a) * 8), (120 + cos(a) * 46, 216 + sin(a) * 24)], Sea.orange, 7, line: 3) }
            filled(c, soft([(56, -20), (184, -20), (190, 80), (178, 190), (120, 228), (62, 190), (50, 80)]), col, line: 7) {
                for (x, y): (CGFloat, CGFloat) in [(76, 188), (164, 192), (70, 118), (172, 124), (120, 206)] { dot(c, x, y, 9, 7, lite(col)) }
                c.addPath(poly([(30, -20), (30, 108), (70, 104), (120, 26), (170, 104), (210, 108), (210, -20)])); c.setFillColor(Sea.teal.cgColor); c.fillPath()
                stroke(c, [(68, 108), (120, 24)], Sea.cream, 12); stroke(c, [(172, 108), (120, 24)], Sea.cream, 12)
            }
            for (x, y): (CGFloat, CGFloat) in [(54, 150), (188, 156)] { inked(c, ellipse(x, y, 10, 9), col, line: 4) }
            stroke(c, [(58, 166), (182, 166)], ink, 8)
            for x: CGFloat in [92, 148] { inked(c, soft([(x - 30, 176), (x + 30, 176), (x + 24, 134), (x - 24, 134)]), ink, line: 2); stroke(c, [(x - 12, 148), (x, 166)], .white, 5) }
            if sip { inked(c, ellipse(128, 118, 8, 7), Sea.rgb(0x7A1430), line: 4) } else { stroke(c, [(98, 124), (122, 110), (150, 126)], ink, 6) }
            // Drink: half a coconut with straw and umbrella
            let d: CGPoint = sip ? CGPoint(x: 176, y: 56) : CGPoint(x: 198, y: 34)
            stroke(c, [(d.x, d.y + 20), (d.x - 24, d.y + 58)], ink, 9); stroke(c, [(d.x, d.y + 20), (d.x - 24, d.y + 58)], Sea.red, 4)
            stroke(c, [(d.x + 12, d.y + 20), (d.x + 24, d.y + 52)], ink, 4)
            inked(c, poly([(d.x - 2, d.y + 46), (d.x + 24, d.y + 70), (d.x + 46, d.y + 38)]), Sea.pink, line: 4)
            inked(c, soft([(d.x - 34, d.y + 22), (d.x + 34, d.y + 22), (d.x + 22, d.y - 22), (d.x - 22, d.y - 22)]), Sea.rgb(0x7A5230), line: 5)
            inked(c, ellipse(d.x, d.y + 16, 26, 7), Sea.cream, line: 4)
            tube(c, [(168, 20), (d.x - 6, d.y - 22), (d.x + 12, d.y - 6)], col, 15, line: 4.5)
        }
    }

    static let quietSignSize = CGSize(width: 220, height: 190)
    static func quietSign() -> SKTexture {
        texture("sea-quiet-sign", quietSignSize) { c in
            tube(c, [(110, 4), (110, 90)], Sea.spruce, 12, line: 5)
            inked(c, rounded(CGRect(x: 12, y: 70, width: 196, height: 108), 10), Sea.spruce, line: 6)
            for (i, t) in ["BITTE NICHT", "STÖREN"].enumerated() { drawText(c, t, in: CGRect(x: 20, y: 124 - CGFloat(i) * 46, width: 180, height: 44), size: 31, color: i == 0 ? .white : Sea.coral, stroke: 2) }
        }
    }

    // MARK: - Plankton

    static let seaBoomboxSize = CGSize(width: 330, height: 190)
    static func seaBoombox() -> SKTexture {
        texture("sea-boombox", seaBoomboxSize) { c in
            stroke(c, [(60, 140), (70, 186), (260, 186), (270, 140)], ink, 18); stroke(c, [(60, 140), (70, 186), (260, 186), (270, 140)], Sea.tin, 8)
            filled(c, rounded(CGRect(x: 8, y: 6, width: 314, height: 142), 20), Sea.navy, line: 7) { bar(c, 0, 116, 330, 8, Sea.coral) }
            for x: CGFloat in [76, 254] {
                inked(c, ellipse(x, 66, 50, 50), Sea.tin, line: 6); inked(c, ellipse(x, 66, 37, 37), NSColor(white: 0.16, alpha: 1), line: 4); inked(c, ellipse(x, 66, 14, 14), Sea.coral, line: 4)
            }
            inked(c, rounded(CGRect(x: 136, y: 62, width: 58, height: 40), 5), Sea.cream, line: 4)
            for x: CGFloat in [152, 178] { inked(c, ellipse(x, 82, 8, 8), ink, line: 2) }
            for i in 0..<4 { inked(c, rounded(CGRect(x: 135 + CGFloat(i) * 16, y: 30, width: 12, height: 16), 3), [Sea.red, Sea.yellow, Sea.lime, Sea.pink][i], line: 3) }
        }
    }

    static let planktonSize = CGSize(width: 150, height: 150)
    /// The plankton gang, tiny glassy creatures: 0 = a spiky glass star, 1 = a water flea with feathery arms,
    /// 2 = a spiral of beads.
    static func plankton(_ k: Int) -> SKTexture {
        texture("sea-plankton-\(k % 3)", planktonSize) { c in
            func face(_ x: CGFloat, _ y: CGFloat) {
                eye(c, x - 14, y + 5, 12, look: (0.2, 0.2)); eye(c, x + 14, y + 5, 12, look: (-0.2, 0.2))
                filled(c, ellipse(x, y - 16, 10, 8), Sea.rgb(0x7A1430), line: 3) { dot(c, x, y - 22, 7, 4, Sea.coral) }
            }
            switch k % 3 {
            case 0:
                for i in 0..<10 {
                    let a = CGFloat(i) / 10 * 2 * .pi + 0.3, r: CGFloat = i % 2 == 0 ? 70 : 56
                    tube(c, [(75, 75), (75 + cos(a) * r, 75 + sin(a) * r)], Sea.yellow, 6, line: 3)
                }
                filled(c, ellipse(75, 75, 41, 41), Sea.orange, line: 5) { dot(c, 58, 98, 12, 7, lite(Sea.orange, 0.6)) }
                face(75, 75)
            case 1:
                for s: CGFloat in [-1, 1] {
                    tube(c, [(75 + s * 24, 96), (75 + s * 46, 122), (75 + s * 62, 140)], Sea.pink, 6, line: 3)
                    for i in 0..<3 { let u = CGFloat(i) * 9; stroke(c, [(75 + s * (44 + u * 0.8), 118 + u), (75 + s * (64 + u * 0.3), 108 + u)], ink, 4) }
                }
                tube(c, [(75, 20), (84, 10), (100, 6)], Sea.pink, 6, line: 3)
                filled(c, soft([(75, 4), (122, 34), (124, 92), (75, 132), (26, 92), (28, 34)]), lite(Sea.pink, 0.35), line: 5) {
                    dot(c, 75, 34, 22, 14, Sea.coral); dot(c, 48, 100, 8, 14, .white)
                }
                face(75, 82)
            default:
                for i in (1..<11).reversed() {
                    let a = CGFloat(i) * 0.72, r = 22 + CGFloat(i) * 4.4
                    inked(c, ellipse(75 + cos(a) * r, 72 + sin(a) * r, 13 - CGFloat(i) * 0.5, 13 - CGFloat(i) * 0.5), i % 2 == 0 ? Sea.rgb(0x8FE3FF) : Sea.purple, line: 4)
                }
                inked(c, ellipse(75, 72, 34, 34), Sea.rgb(0x8FE3FF), line: 5)
                face(75, 74)
            }
        }
    }

    // MARK: - Guests

    static let anglerSize = CGSize(width: 400, height: 280)
    static let anglerLamp = CGPoint(x: 372, y: 214)
    /// A grumpy anglerfish swimming to the right, its lamp dangling in front.
    static func angler(_ bite: Bool) -> SKTexture {
        texture("sea-angler-\(bite)", anglerSize) { c in
            let col = Sea.rgb(0x4A4E8C)
            stroke(c, [(220, 220), (260, 290), (350, 280), (372, 226)], ink, 13); stroke(c, [(220, 220), (260, 290), (350, 280), (372, 226)], lite(col), 6)
            inked(c, ellipse(372, 214, 18, 18), Sea.rgb(0xFFF1A8), line: 5)
            inked(c, soft([(70, 130), (0, 210), (10, 130), (0, 50)]), dark(col), line: 7)
            inked(c, soft([(130, 220), (170, 276), (230, 250), (220, 210)]), dark(col), line: 6)
            filled(c, soft([(50, 130), (120, 224), (270, 236), (350, 150), (310, 40), (180, 16), (90, 50)]), col, line: 8) {
                for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(130, 170, 12), (170, 196, 8), (120, 110, 9)] { dot(c, x, y, r, nil, lite(col, 0.2)) }
            }
            let gape: CGFloat = bite ? 8 : 40
            filled(c, soft([(190, 96), (270, 104 + gape * 0.5), (346, 128 + gape * 0.4), (338, 82 - gape * 0.4), (262, 62 - gape * 0.5)]), Sea.rgb(0x40102C), line: 6) {}
            for i in 0..<5 { let x = 220 + CGFloat(i) * 25; inked(c, poly([(x, 110 + gape * 0.4), (x + 18, 114 + gape * 0.4), (x + 10, 88 + gape * 0.2)]), Sea.cream, line: 3); inked(c, poly([(x, 70 - gape * 0.4), (x + 18, 72 - gape * 0.4), (x + 10, 94 - gape * 0.3)]), Sea.cream, line: 3) }
            eye(c, 258, 178, 24, look: (0.5, 0.2), lid: dark(col), droop: 0.4)
            inked(c, soft([(130, 100), (170, 96), (150, 40), (110, 60)]), dark(col), line: 6)
        }
    }

    static let squidSize = CGSize(width: 520, height: 260)
    /// A giant squid swimming to the left (arms trailing right).
    static func giantSquid(_ frame: Int) -> SKTexture {
        texture("sea-squid-\(frame)", squidSize) { c in
            let col = Sea.rgb(0xD8475F), f: CGFloat = frame == 0 ? 1 : -1
            for i in 0..<7 {
                let y = 60 + CGFloat(i) * 23
                let pts: [P] = [(290, 130 + (y - 130) * 0.6), (370, y + f * 18), (420, y - f * 18), (470 + CGFloat(i * 3 % 4) * 10, y + f * 14)]
                stroke(c, pts, ink, 24); stroke(c, pts, i % 2 == 0 ? col : dark(col), 14)
            }
            inked(c, soft([(70, 130), (120, 236), (170, 200), (170, 60), (120, 24)]), dark(col), line: 7)
            filled(c, soft([(0, 130), (90, 190), (230, 204), (330, 176), (330, 84), (230, 56), (90, 70)]), col, line: 8) {
                for (x, y, r): (CGFloat, CGFloat, CGFloat) in [(100, 150, 12), (140, 110, 9), (180, 166, 8), (70, 122, 7)] { dot(c, x, y, r, nil, lite(col)) }
            }
            eye(c, 256, 140, 34, look: (-0.4, 0)); stroke(c, [(222, 190), (270, 182)], ink, 8)
        }
    }
}
