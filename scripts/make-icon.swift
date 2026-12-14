// Draws the app icon (a dancing pirate captain behind a DJ desk, cutlass raised) and writes
// Resources/AppIcon.icns. Run: scripts/make-icon.sh
import AppKit

let S: CGFloat = 1024
let ink = NSColor(white: 0.07, alpha: 1).cgColor
func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CGColor { CGColor(srgbRed: r, green: g, blue: b, alpha: 1) }
let gold = rgb(1, 0.78, 0.12), goldDark = rgb(0.8, 0.55, 0.05)
let coat = rgb(0.82, 0.12, 0.14), coatDark = rgb(0.6, 0.06, 0.1)
let skin = rgb(1, 0.8, 0.62), beard = rgb(0.25, 0.14, 0.08)

let ctx = CGContext(data: nil, width: Int(S), height: Int(S), bitsPerComponent: 8, bytesPerRow: 0,
                    space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
let c = ctx

func inked(_ p: CGPath, _ fill: CGColor, _ line: CGFloat = 14) {
    c.addPath(p); c.setFillColor(fill); c.fillPath()
    c.addPath(p); c.setStrokeColor(ink); c.setLineWidth(line); c.setLineJoin(.round); c.setLineCap(.round); c.strokePath()
}
func ellipse(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
    CGPath(ellipseIn: CGRect(x: x - rx, y: y - ry, width: 2 * rx, height: 2 * ry), transform: nil)
}
func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> CGPath {
    CGPath(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerWidth: r, cornerHeight: r, transform: nil)
}
func poly(_ pts: [CGPoint]) -> CGPath {
    let p = CGMutablePath(); p.addLines(between: pts); p.closeSubpath(); return p
}
/// A thick limb from a to b (rounded tube).
func limb(_ a: CGPoint, _ b: CGPoint, _ w: CGFloat, _ fill: CGColor) {
    let p = CGMutablePath(); p.move(to: a); p.addLine(to: b)
    c.addPath(p); c.setStrokeColor(ink); c.setLineWidth(w + 28); c.setLineCap(.round); c.strokePath()
    c.addPath(p); c.setStrokeColor(fill); c.setLineWidth(w); c.strokePath()
}

// MARK: Background: rounded square (macOS icon grid), purple club light with a sunburst.
let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
let tilePath = CGPath(roundedRect: tile, cornerWidth: 185, cornerHeight: 185, transform: nil)
c.saveGState()
c.addPath(tilePath); c.clip()
let bg = CGGradient(colorsSpace: nil, colors: [rgb(0.98, 0.25, 0.55), rgb(0.42, 0.12, 0.62), rgb(0.12, 0.05, 0.3)] as CFArray,
                    locations: [0, 0.5, 1])!
c.drawRadialGradient(bg, startCenter: CGPoint(x: 512, y: 640), startRadius: 0, endCenter: CGPoint(x: 512, y: 640), endRadius: 620, options: .drawsAfterEndLocation)
// Sunburst rays
c.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.09))
for i in 0..<16 where i % 2 == 0 {
    let a0 = CGFloat(i) / 16 * 2 * .pi, a1 = CGFloat(i + 1) / 16 * 2 * .pi
    c.move(to: CGPoint(x: 512, y: 640))
    c.addLine(to: CGPoint(x: 512 + 900 * cos(a0), y: 640 + 900 * sin(a0)))
    c.addLine(to: CGPoint(x: 512 + 900 * cos(a1), y: 640 + 900 * sin(a1)))
    c.closePath(); c.fillPath()
}
// Spotlight beams from the top corners
for (x, col) in [(CGFloat(140), rgb(0.3, 0.95, 1)), (884, rgb(1, 0.95, 0.3))] {
    c.setFillColor(col.copy(alpha: 0.18)!)
    c.move(to: CGPoint(x: x, y: 930)); c.addLine(to: CGPoint(x: 512 + (x < 512 ? -40 : 40), y: 300))
    c.addLine(to: CGPoint(x: 512 + (x < 512 ? 160 : -160), y: 300)); c.closePath(); c.fillPath()
}

// MARK: The captain, leaning into the beat (upper body tilted around the hips).
c.saveGState()
c.translateBy(x: 512, y: 380); c.rotate(by: -0.08); c.scaleBy(x: 0.86, y: 0.86); c.translateBy(x: -512, y: -390)

// Sword arm (his left, our right): raised high, cutlass pointing up and out.
let shoulderR = CGPoint(x: 615, y: 590), handR = CGPoint(x: 735, y: 735)
// Cutlass behind the hand: curved blade plus a gold guard.
let blade = CGMutablePath()
blade.move(to: CGPoint(x: 745, y: 760))
blade.addQuadCurve(to: CGPoint(x: 850, y: 905), control: CGPoint(x: 760, y: 870))
blade.addQuadCurve(to: CGPoint(x: 775, y: 750), control: CGPoint(x: 820, y: 800))
blade.closeSubpath()
inked(blade, rgb(0.9, 0.93, 0.97), 12)
c.setStrokeColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 0.9)); c.setLineWidth(6)
c.move(to: CGPoint(x: 768, y: 790)); c.addQuadCurve(to: CGPoint(x: 828, y: 878), control: CGPoint(x: 778, y: 860)); c.strokePath()
limb(shoulderR, handR, 62, coat)
inked(rect(705, 735, 80, 22, 10), gold, 10) // cross guard
inked(ellipse(735, 730, 34, 30), skin, 12)   // fist

// Body: captain's coat with gold buttons and lapels.
let body = CGMutablePath()
body.move(to: CGPoint(x: 395, y: 360))
body.addLine(to: CGPoint(x: 410, y: 600))
body.addQuadCurve(to: CGPoint(x: 614, y: 600), control: CGPoint(x: 512, y: 650))
body.addLine(to: CGPoint(x: 629, y: 360))
body.closeSubpath()
inked(body, coat)
inked(poly([CGPoint(x: 470, y: 610), CGPoint(x: 512, y: 470), CGPoint(x: 554, y: 610)]), rgb(0.97, 0.95, 0.9), 10) // shirt
c.setFillColor(coatDark)
for side in [CGFloat(-1), 1] { // lapels
    let l = poly([CGPoint(x: 512 + side * 42, y: 612), CGPoint(x: 512 + side * 8, y: 470), CGPoint(x: 512 + side * 70, y: 540)])
    inked(l, coatDark, 10)
}
for y in stride(from: CGFloat(440), through: 380, by: -40) {
    for x in [CGFloat(480), 544] { inked(ellipse(x, y, 11, 11), gold, 6) }
}
// Gold epaulettes
for x in [CGFloat(420), 604] {
    inked(ellipse(x, 600, 48, 22), gold, 10)
    c.setStrokeColor(goldDark); c.setLineWidth(6)
    for k in -2...2 { c.move(to: CGPoint(x: x + CGFloat(k) * 16, y: 584)); c.addLine(to: CGPoint(x: x + CGFloat(k) * 18, y: 556)); c.strokePath() }
}

// Head
let headC = CGPoint(x: 512, y: 705)
inked(ellipse(headC.x, headC.y, 98, 106), skin)
// Big beard
let b = CGMutablePath()
b.move(to: CGPoint(x: 418, y: 700))
b.addQuadCurve(to: CGPoint(x: 512, y: 568), control: CGPoint(x: 410, y: 590))
b.addQuadCurve(to: CGPoint(x: 606, y: 700), control: CGPoint(x: 614, y: 590))
b.addQuadCurve(to: CGPoint(x: 512, y: 660), control: CGPoint(x: 570, y: 650))
b.addQuadCurve(to: CGPoint(x: 418, y: 700), control: CGPoint(x: 454, y: 650))
b.closeSubpath()
inked(b, beard, 12)
// Grin
let m = CGMutablePath()
m.move(to: CGPoint(x: 470, y: 662)); m.addQuadCurve(to: CGPoint(x: 554, y: 662), control: CGPoint(x: 512, y: 610)); m.closeSubpath()
inked(m, rgb(0.55, 0.05, 0.08), 9)
inked(rect(482, 646, 60, 14, 4), .white, 6)
// Nose
inked(ellipse(512, 700, 20, 17), rgb(0.98, 0.66, 0.52), 9)
// Eye + eyepatch
inked(ellipse(548, 740, 18, 21), .white, 8)
c.setFillColor(ink); c.fillEllipse(in: CGRect(x: 543, y: 733, width: 15, height: 17))
c.setStrokeColor(ink); c.setLineWidth(10)
c.move(to: CGPoint(x: 418, y: 770)); c.addLine(to: CGPoint(x: 606, y: 712)); c.strokePath()
inked(ellipse(472, 745, 32, 27), ink, 6)
// Bushy brow over the eye
c.setLineWidth(14); c.move(to: CGPoint(x: 528, y: 774)); c.addLine(to: CGPoint(x: 574, y: 766)); c.strokePath()

// Captain's tricorn: big, gold trim, white feather plume, skull & crossbones.
let feather = CGMutablePath()
feather.move(to: CGPoint(x: 380, y: 820))
feather.addQuadCurve(to: CGPoint(x: 290, y: 905), control: CGPoint(x: 300, y: 830))
feather.addQuadCurve(to: CGPoint(x: 420, y: 835), control: CGPoint(x: 380, y: 900))
feather.closeSubpath()
inked(feather, rgb(0.97, 0.97, 1), 10)
let hat = CGMutablePath()
hat.move(to: CGPoint(x: 352, y: 780))
hat.addQuadCurve(to: CGPoint(x: 672, y: 780), control: CGPoint(x: 512, y: 735))
hat.addQuadCurve(to: CGPoint(x: 600, y: 885), control: CGPoint(x: 668, y: 860))
hat.addQuadCurve(to: CGPoint(x: 424, y: 885), control: CGPoint(x: 512, y: 950))
hat.addQuadCurve(to: CGPoint(x: 352, y: 780), control: CGPoint(x: 356, y: 860))
hat.closeSubpath()
inked(hat, rgb(0.1, 0.1, 0.14))
c.setStrokeColor(gold); c.setLineWidth(12)
c.move(to: CGPoint(x: 372, y: 790)); c.addQuadCurve(to: CGPoint(x: 652, y: 790), control: CGPoint(x: 512, y: 748)); c.strokePath()
c.move(to: CGPoint(x: 432, y: 872)); c.addQuadCurve(to: CGPoint(x: 592, y: 872), control: CGPoint(x: 512, y: 930)); c.strokePath()
c.setStrokeColor(.white); c.setLineWidth(10)
c.move(to: CGPoint(x: 482, y: 800)); c.addLine(to: CGPoint(x: 542, y: 852)); c.strokePath()
c.move(to: CGPoint(x: 542, y: 800)); c.addLine(to: CGPoint(x: 482, y: 852)); c.strokePath()
inked(ellipse(512, 838, 24, 22), .white, 6)
c.setFillColor(ink)
c.fillEllipse(in: CGRect(x: 499, y: 834, width: 10, height: 10)); c.fillEllipse(in: CGRect(x: 515, y: 834, width: 10, height: 10))

// Other arm reaches down onto the left turntable.
limb(CGPoint(x: 410, y: 585), CGPoint(x: 345, y: 455), 62, coat)
c.restoreGState()

// MARK: DJ desk in front.
let desk = poly([CGPoint(x: 150, y: 120), CGPoint(x: 874, y: 120), CGPoint(x: 840, y: 420), CGPoint(x: 184, y: 420)])
inked(desk, rgb(0.16, 0.16, 0.22))
inked(poly([CGPoint(x: 184, y: 420), CGPoint(x: 840, y: 420), CGPoint(x: 852, y: 380), CGPoint(x: 172, y: 380)]), rgb(0.32, 0.32, 0.4), 12) // top edge
c.setStrokeColor(gold); c.setLineWidth(10)
c.move(to: CGPoint(x: 176, y: 340)); c.addLine(to: CGPoint(x: 848, y: 340)); c.strokePath()
// Turntables (seen at an angle) with records.
for x in [CGFloat(320), 704] {
    inked(ellipse(x, 400, 120, 42), rgb(0.07, 0.07, 0.09), 10)
    c.setStrokeColor(CGColor(gray: 1, alpha: 0.18)); c.setLineWidth(4)
    for r in [CGFloat(90), 64] { c.addPath(ellipse(x, 400, r, r * 0.35)); c.strokePath() }
    inked(ellipse(x, 400, 30, 11), x < 512 ? rgb(0.3, 0.95, 1) : rgb(1, 0.4, 0.6), 6)
}
// Fist on the left record.
inked(ellipse(345, 440, 36, 30), skin, 12)
// Mixer between the decks: knobs and LEDs.
inked(rect(462, 352, 100, 62, 10), rgb(0.24, 0.24, 0.3), 10)
for (i, col) in [rgb(0.3, 1, 0.4), rgb(1, 0.85, 0.2), rgb(1, 0.3, 0.3)].enumerated() {
    c.setFillColor(col); c.fillEllipse(in: CGRect(x: 480 + CGFloat(i) * 26, y: 384, width: 14, height: 14))
}
// Desk front: speaker-ish skull logo and equalizer bars.
let bars: [CGFloat] = [60, 110, 150, 90, 130, 70, 120, 160, 100, 60]
for (i, h) in bars.enumerated() {
    let x = 250 + CGFloat(i) * 54
    let col = i % 3 == 0 ? rgb(0.3, 0.95, 1) : i % 3 == 1 ? rgb(1, 0.4, 0.6) : gold
    c.setFillColor(col); c.fill(CGRect(x: x, y: 160, width: 34, height: h))
}
c.restoreGState()

// Music notes floating around the captain.
func note(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ col: CGColor) {
    c.saveGState(); c.translateBy(x: x, y: y); c.scaleBy(x: s, y: s)
    inked(rect(18, 0, 10, 80), col, 7)
    inked(poly([CGPoint(x: 18, y: 80), CGPoint(x: 62, y: 66), CGPoint(x: 62, y: 46), CGPoint(x: 18, y: 60)]), col, 7)
    inked(ellipse(10, 0, 24, 18), col, 7)
    c.restoreGState()
}
note(196, 650, 1.1, rgb(0.3, 0.95, 1))
note(780, 560, 0.9, gold)
note(250, 830, 0.75, rgb(1, 0.5, 0.75))

// Inked outline around the whole tile.
c.addPath(tilePath); c.setStrokeColor(ink); c.setLineWidth(16); c.strokePath()

let out = CommandLine.arguments[1]
let rep = NSBitmapImageRep(cgImage: c.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: out))
