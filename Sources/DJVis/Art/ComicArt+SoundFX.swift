import AppKit
import SpriteKit

/// Props for the soundboard effects (see `Stage+SoundFX`): the Illuminati triangle, banknotes, a tumbleweed,
/// balloons, exclamation marks and the rewind sign.
extension ComicArt {
    static let illuminatiSize = CGSize(width: 520, height: 460)

    /// A golden pyramid with the all-seeing eye.
    static func illuminati() -> SKTexture {
        texture("illuminati", illuminatiSize) { c in
            let tri = CGMutablePath()
            tri.move(to: CGPoint(x: 20, y: 20)); tri.addLine(to: CGPoint(x: 500, y: 20)); tri.addLine(to: CGPoint(x: 260, y: 440)); tri.closeSubpath()
            c.saveGState()
            c.addPath(tri); c.clip()
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                               colors: [NSColor(srgbRed: 1, green: 0.88, blue: 0.35, alpha: 1).cgColor,
                                        NSColor(srgbRed: 0.85, green: 0.55, blue: 0.08, alpha: 1).cgColor] as CFArray, locations: [0, 1])!
            c.drawLinearGradient(g, start: CGPoint(x: 260, y: 440), end: CGPoint(x: 260, y: 20), options: [])
            // Brick lines of the pyramid's lower part
            c.setStrokeColor(NSColor(srgbRed: 0.55, green: 0.33, blue: 0.02, alpha: 0.8).cgColor); c.setLineWidth(4)
            for (i, y) in stride(from: 70.0, through: 190, by: 50).enumerated() {
                c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: 520, y: y)); c.strokePath()
                for x in stride(from: (i % 2 == 0 ? 60.0 : 100), to: 500, by: 80) {
                    c.move(to: CGPoint(x: x, y: y - 50)); c.addLine(to: CGPoint(x: x, y: y)); c.strokePath()
                }
            }
            c.restoreGState()
            c.addPath(tri); c.setStrokeColor(ink.cgColor); c.setLineWidth(10); c.strokePath()
            // The eye
            let eye = CGMutablePath()
            eye.move(to: CGPoint(x: 170, y: 290))
            eye.addQuadCurve(to: CGPoint(x: 350, y: 290), control: CGPoint(x: 260, y: 370))
            eye.addQuadCurve(to: CGPoint(x: 170, y: 290), control: CGPoint(x: 260, y: 210))
            inked(c, eye, .white, line: 7)
            inked(c, ellipse(260, 290, 34, 34), NSColor(srgbRed: 0.2, green: 0.55, blue: 0.3, alpha: 1), line: 5)
            c.setFillColor(ink.cgColor); c.fillEllipse(in: CGRect(x: 244, y: 274, width: 32, height: 32))
            c.setFillColor(NSColor.white.cgColor); c.fillEllipse(in: CGRect(x: 266, y: 296, width: 10, height: 10))
        }
    }

    static let raysSize = CGSize(width: 1000, height: 1000)

    /// Light rays all around (white, for tinting and additive blending).
    static func rays() -> SKTexture {
        texture("rays", raysSize, scale: 1) { c in
            let center = CGPoint(x: 500, y: 500)
            let n = 18
            for i in 0..<n {
                let a = CGFloat(i) / CGFloat(n) * 2 * .pi
                let w = 0.09
                let p = CGMutablePath()
                p.move(to: center)
                p.addLine(to: CGPoint(x: center.x + cos(a - w) * 520, y: center.y + sin(a - w) * 520))
                p.addLine(to: CGPoint(x: center.x + cos(a + w) * 520, y: center.y + sin(a + w) * 520))
                p.closeSubpath()
                c.saveGState()
                c.addPath(p); c.clip()
                let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                                   colors: [NSColor(white: 1, alpha: 0.9).cgColor, NSColor(white: 1, alpha: 0).cgColor] as CFArray,
                                   locations: [0, 1])!
                c.drawRadialGradient(g, startCenter: center, startRadius: 0, endCenter: center, endRadius: 500, options: [])
                c.restoreGState()
            }
        }
    }

    static let banknoteSize = CGSize(width: 130, height: 64)

    static func banknote() -> SKTexture {
        texture("banknote", banknoteSize) { c in
            inked(c, rounded(CGRect(x: 3, y: 3, width: 124, height: 58), 6), NSColor(srgbRed: 0.55, green: 0.8, blue: 0.5, alpha: 1), line: 3)
            c.setStrokeColor(NSColor(srgbRed: 0.2, green: 0.45, blue: 0.2, alpha: 1).cgColor); c.setLineWidth(2.5)
            c.stroke(CGRect(x: 11, y: 10, width: 108, height: 44))
            inked(c, ellipse(65, 32, 17, 17), NSColor(srgbRed: 0.75, green: 0.92, blue: 0.7, alpha: 1), line: 2.5)
            drawText(c, "$", in: CGRect(x: 45, y: 12, width: 40, height: 40), size: 28, color: NSColor(srgbRed: 0.15, green: 0.4, blue: 0.15, alpha: 1), stroke: 0)
        }
    }

    static let coinSize = CGSize(width: 54, height: 54)

    static func coin() -> SKTexture {
        texture("coin", coinSize) { c in
            inked(c, ellipse(27, 27, 23, 23), NSColor(srgbRed: 1, green: 0.8, blue: 0.2, alpha: 1), line: 3)
            c.addPath(ellipse(27, 27, 15, 15)); c.setStrokeColor(NSColor(srgbRed: 0.8, green: 0.55, blue: 0.05, alpha: 1).cgColor); c.setLineWidth(3); c.strokePath()
        }
    }

    static let tumbleweedSize = CGSize(width: 180, height: 180)

    /// A dry, tangled ball of twigs.
    static func tumbleweed() -> SKTexture {
        texture("tumbleweed", tumbleweedSize) { c in
            let center = CGPoint(x: 90, y: 90)
            for pass in 0..<2 {
                // Both passes draw the same twigs: a thick ink line first, the dry straw color on top.
                var rng = SeededRandom(seed: 7)
                c.setStrokeColor((pass == 0 ? ink : NSColor(srgbRed: 0.72, green: 0.55, blue: 0.3, alpha: 1)).cgColor)
                c.setLineWidth(pass == 0 ? 7 : 3.5)
                for _ in 0..<26 {
                    let a0 = CGFloat(rng.next()) * 2 * .pi, a1 = a0 + 1.2 + CGFloat(rng.next()) * 2
                    let r = 40 + CGFloat(rng.next()) * 42
                    let cx = center.x + CGFloat(rng.next() - 0.5) * 30, cy = center.y + CGFloat(rng.next() - 0.5) * 30
                    // Keep every twig inside the texture.
                    let rr = min(r, 86 - max(abs(cx - 90), abs(cy - 90)))
                    c.addArc(center: CGPoint(x: cx, y: cy), radius: rr, startAngle: a0, endAngle: a1, clockwise: false)
                    c.strokePath()
                }
            }
        }
    }

    static let balloonSize = CGSize(width: 100, height: 230)

    /// A balloon on a string (light gray, for tinting).
    static func balloon() -> SKTexture {
        texture("balloon", balloonSize) { c in
            c.setStrokeColor(ink.cgColor); c.setLineWidth(2.5)
            c.move(to: CGPoint(x: 50, y: 108)); c.addCurve(to: CGPoint(x: 50, y: 0), control1: CGPoint(x: 30, y: 70), control2: CGPoint(x: 70, y: 40)); c.strokePath()
            let knot = CGMutablePath(); knot.move(to: CGPoint(x: 43, y: 104)); knot.addLine(to: CGPoint(x: 57, y: 104)); knot.addLine(to: CGPoint(x: 50, y: 116)); knot.closeSubpath()
            inked(c, knot, NSColor(white: 0.9, alpha: 1), line: 3)
            inked(c, ellipse(50, 168, 44, 56), NSColor(white: 0.95, alpha: 1), line: 4)
            c.setFillColor(NSColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: 24, y: 178, width: 16, height: 26))
        }
    }

    static let exclaimSize = CGSize(width: 70, height: 160)

    static func exclaim() -> SKTexture {
        texture("exclaim", exclaimSize) { c in
            let bar = CGMutablePath()
            bar.move(to: CGPoint(x: 14, y: 150)); bar.addLine(to: CGPoint(x: 56, y: 150)); bar.addLine(to: CGPoint(x: 44, y: 52)); bar.addLine(to: CGPoint(x: 26, y: 52)); bar.closeSubpath()
            inked(c, bar, NSColor(srgbRed: 1, green: 0.2, blue: 0.15, alpha: 1), line: 6)
            inked(c, ellipse(35, 22, 16, 16), NSColor(srgbRed: 1, green: 0.2, blue: 0.15, alpha: 1), line: 6)
        }
    }

    static let rewindSize = CGSize(width: 300, height: 150)

    /// The ◀◀ sign of a video recorder.
    static func rewindSign() -> SKTexture {
        texture("rewind", rewindSize) { c in
            for x in [20.0, 140.0] {
                let t = CGMutablePath()
                t.move(to: CGPoint(x: x, y: 75)); t.addLine(to: CGPoint(x: x + 130, y: 140)); t.addLine(to: CGPoint(x: x + 130, y: 10)); t.closeSubpath()
                inked(c, t, .white, line: 8)
            }
        }
    }
}

/// Tiny deterministic random numbers, so drawn props look the same every time.
struct SeededRandom {
    private var state: UInt64
    init(seed: UInt64) { state = seed &* 0x9E3779B97F4A7C15 | 1 }
    mutating func next() -> Double {
        state ^= state << 13; state ^= state >> 7; state ^= state << 17
        return Double(state % 1_000_000) / 1_000_000
    }
}

extension ComicArt {
    static let spotlightSize = CGSize(width: 512, height: 512)

    /// Black everywhere except a soft round hole in the middle (scaled up huge, it darkens the whole screen).
    static func spotlight() -> SKTexture {
        texture("spotlight", spotlightSize, scale: 1) { c in
            c.setFillColor(NSColor.black.cgColor)
            c.fill(CGRect(origin: .zero, size: spotlightSize))
            c.setBlendMode(.clear)
            c.fillEllipse(in: CGRect(x: 256 - 15, y: 256 - 15, width: 30, height: 30))
            c.setBlendMode(.normal)
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                               colors: [NSColor(white: 0, alpha: 0).cgColor, NSColor(white: 0, alpha: 1).cgColor] as CFArray, locations: [0, 1])!
            c.saveGState()
            c.setBlendMode(.copy)
            c.drawRadialGradient(g, startCenter: CGPoint(x: 256, y: 256), startRadius: 15, endCenter: CGPoint(x: 256, y: 256), endRadius: 24, options: [])
            c.restoreGState()
        }
    }
}
