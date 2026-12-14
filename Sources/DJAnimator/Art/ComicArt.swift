import AppKit
import DJAnimatorCore
import SpriteKit

/// Procedural comic-style art: CoreGraphics drawings with thick ink outlines, rasterized
/// once into SpriteKit textures so they batch on the GPU. Everything here is placeholder
/// art that can later be swapped for PNGs.
enum ComicArt {
    static let inkWidth: CGFloat = 6
    static let ink = NSColor.black

    enum Palette {
        static let sand = NSColor(srgbRed: 0.98, green: 0.82, blue: 0.45, alpha: 1)
        static let wetSand = NSColor(srgbRed: 0.85, green: 0.65, blue: 0.35, alpha: 1)
        static let grass = NSColor(srgbRed: 0.35, green: 0.75, blue: 0.3, alpha: 1)
        static let leaf = NSColor(srgbRed: 0.2, green: 0.68, blue: 0.3, alpha: 1)
        static let leafDark = NSColor(srgbRed: 0.1, green: 0.45, blue: 0.2, alpha: 1)
        static let wood = NSColor(srgbRed: 0.55, green: 0.33, blue: 0.18, alpha: 1)
        static let woodDark = NSColor(srgbRed: 0.38, green: 0.22, blue: 0.12, alpha: 1)
        static let sail = NSColor(srgbRed: 1, green: 0.96, blue: 0.85, alpha: 1)
        static let stone = NSColor(srgbRed: 0.62, green: 0.6, blue: 0.68, alpha: 1)
        static let stoneDark = NSColor(srgbRed: 0.42, green: 0.4, blue: 0.5, alpha: 1)
        static let gold = NSColor(srgbRed: 1, green: 0.8, blue: 0.1, alpha: 1)
        static let red = NSColor(srgbRed: 0.9, green: 0.15, blue: 0.15, alpha: 1)
        static let shirts: [NSColor] = [
            NSColor(srgbRed: 0.9, green: 0.15, blue: 0.2, alpha: 1),
            NSColor(srgbRed: 0.15, green: 0.4, blue: 0.85, alpha: 1),
            NSColor(srgbRed: 0.1, green: 0.6, blue: 0.45, alpha: 1),
            NSColor(srgbRed: 0.6, green: 0.2, blue: 0.7, alpha: 1),
            NSColor(srgbRed: 0.95, green: 0.55, blue: 0.1, alpha: 1),
            NSColor(srgbRed: 0.15, green: 0.15, blue: 0.2, alpha: 1),
        ]
        static let pants: [NSColor] = [
            NSColor(srgbRed: 0.25, green: 0.25, blue: 0.45, alpha: 1),
            NSColor(srgbRed: 0.45, green: 0.3, blue: 0.2, alpha: 1),
            NSColor(srgbRed: 0.85, green: 0.82, blue: 0.7, alpha: 1),
        ]
        static let skins: [NSColor] = [
            NSColor(srgbRed: 1, green: 0.85, blue: 0.7, alpha: 1),
            NSColor(srgbRed: 0.93, green: 0.72, blue: 0.55, alpha: 1),
            NSColor(srgbRed: 0.75, green: 0.52, blue: 0.35, alpha: 1),
            NSColor(srgbRed: 0.5, green: 0.33, blue: 0.22, alpha: 1),
        ]
        static let beards: [NSColor] = [
            NSColor(srgbRed: 0.15, green: 0.1, blue: 0.08, alpha: 1),
            NSColor(srgbRed: 0.75, green: 0.35, blue: 0.1, alpha: 1),
            NSColor(srgbRed: 0.4, green: 0.25, blue: 0.12, alpha: 1),
            NSColor(srgbRed: 0.85, green: 0.85, blue: 0.85, alpha: 1),
        ]
    }

    // MARK: - Core helpers

    private static var cache: [String: SKTexture] = [:]
    static var allTextures: [SKTexture] { Array(cache.values) }

    /// Draws into a bitmap of `size` points at 2× and wraps it in a texture. Cached by `key`.
    static func texture(_ key: String, _ size: CGSize, scale: CGFloat = 2, _ draw: (CGContext) -> Void) -> SKTexture {
        if let t = cache[key] { return t }
        let t = SKTexture(cgImage: image(size, scale: scale, draw))
        cache[key] = t
        return t
    }

    static func image(_ size: CGSize, scale: CGFloat = 2, _ draw: (CGContext) -> Void) -> CGImage {
        let ctx = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale),
                            bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: scale, y: scale)
        ctx.setLineJoin(.round)
        ctx.setLineCap(.round)
        draw(ctx)
        return ctx.makeImage()!
    }

    static func inked(_ c: CGContext, _ path: CGPath, _ fill: NSColor, line: CGFloat = inkWidth) {
        c.addPath(path)
        c.setFillColor(fill.cgColor)
        c.fillPath()
        c.addPath(path)
        c.setStrokeColor(ink.cgColor)
        c.setLineWidth(line)
        c.strokePath()
    }

    /// Fills the union of shapes with a single outer outline (no inner seams), like a cartoon cloud.
    static func blob(_ c: CGContext, _ paths: [CGPath], _ fill: NSColor, line: CGFloat = inkWidth) {
        c.setStrokeColor(ink.cgColor)
        c.setLineWidth(line * 2)
        for p in paths { c.addPath(p); c.strokePath() }
        c.setFillColor(fill.cgColor)
        for p in paths { c.addPath(p); c.fillPath() }
    }

    static func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> CGPath {
        CGPath(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2), transform: nil)
    }

    static func rounded(_ r: CGRect, _ radius: CGFloat) -> CGPath {
        CGPath(roundedRect: r, cornerWidth: min(radius, r.width / 2), cornerHeight: min(radius, r.height / 2), transform: nil)
    }

    /// Largest font size ≤ `size` at which `text` fits `width` on one line (not below `minSize`).
    static func fittingSize(_ text: String, width: CGFloat, size: CGFloat, minSize: CGFloat = 20) -> CGFloat {
        let font = NSFont(name: "Impact", size: size) ?? NSFont.systemFont(ofSize: size, weight: .black)
        let w = NSAttributedString(string: text, attributes: [.font: font]).size().width
        return w <= width ? size : max(minSize, size * width / w)
    }

    static func drawText(_ c: CGContext, _ text: String, in rect: CGRect, size: CGFloat, color: NSColor, stroke: CGFloat = 4) {
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
        let font = NSFont(name: "Impact", size: size) ?? NSFont.systemFont(ofSize: size, weight: .black)
        let para = NSMutableParagraphStyle()
        para.alignment = .center
        let outlined = NSAttributedString(string: text, attributes: [
            .font: font, .paragraphStyle: para, .foregroundColor: ink, .strokeColor: ink, .strokeWidth: -stroke * 4,
        ])
        let filled = NSAttributedString(string: text, attributes: [.font: font, .paragraphStyle: para, .foregroundColor: color])
        let h = outlined.size().height
        let r = CGRect(x: rect.minX, y: rect.midY - h / 2, width: rect.width, height: h)
        outlined.draw(in: r)
        filled.draw(in: r)
        NSGraphicsContext.restoreGraphicsState()
    }

    // MARK: - Pirate parts

    static let torsoSize = CGSize(width: 84, height: 96)

    static func torso(shirt: Int, striped: Bool) -> SKTexture {
        texture("torso-\(shirt)-\(striped)", torsoSize) { c in
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 14, y: 8))
            body.addLine(to: CGPoint(x: 70, y: 8))
            body.addQuadCurve(to: CGPoint(x: 78, y: 82), control: CGPoint(x: 80, y: 40))
            body.addQuadCurve(to: CGPoint(x: 6, y: 82), control: CGPoint(x: 42, y: 94))
            body.addQuadCurve(to: CGPoint(x: 14, y: 8), control: CGPoint(x: 4, y: 40))
            body.closeSubpath()
            let color = Palette.shirts[shirt % Palette.shirts.count]
            c.addPath(body); c.setFillColor(color.cgColor); c.fillPath()
            if striped {
                c.saveGState()
                c.addPath(body); c.clip()
                c.setFillColor(NSColor.white.cgColor)
                var y: CGFloat = 30
                while y < 96 { c.fill(CGRect(x: 0, y: y, width: 84, height: 7)); y += 15 }
                c.restoreGState()
            }
            // Belt + buckle
            c.saveGState()
            c.addPath(body); c.clip()
            c.setFillColor(Palette.woodDark.cgColor)
            c.fill(CGRect(x: 0, y: 8, width: 84, height: 16))
            c.restoreGState()
            inked(c, rounded(CGRect(x: 33, y: 9, width: 18, height: 14), 3), Palette.gold, line: 3)
            c.addPath(body); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
        }
    }

    static let armSize = CGSize(width: 30, height: 70)

    static func arm(shirt: Int, skin: Int) -> SKTexture {
        texture("arm-\(shirt)-\(skin)", armSize) { c in
            inked(c, ellipse(15, 14, 11, 11), Palette.skins[skin % Palette.skins.count])
            inked(c, rounded(CGRect(x: 5, y: 20, width: 20, height: 46), 10), Palette.shirts[shirt % Palette.shirts.count])
        }
    }

    static let legSize = CGSize(width: 32, height: 56)

    static func leg(pants: Int) -> SKTexture {
        texture("leg-\(pants)", legSize) { c in
            inked(c, rounded(CGRect(x: 7, y: 16, width: 18, height: 38), 7), Palette.pants[pants % Palette.pants.count])
            inked(c, rounded(CGRect(x: 3, y: 3, width: 28, height: 18), 8), NSColor(white: 0.12, alpha: 1))
        }
    }

    static let hatSize = CGSize(width: 140, height: 70)

    static func hat(kind: Int) -> SKTexture {
        texture("hat-\(kind)-v2", hatSize) { c in
            if kind % 2 == 0 {
                // Tricorn with skull
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 6, y: 18))
                p.addQuadCurve(to: CGPoint(x: 134, y: 18), control: CGPoint(x: 70, y: 0))
                p.addQuadCurve(to: CGPoint(x: 104, y: 50), control: CGPoint(x: 128, y: 40))
                p.addQuadCurve(to: CGPoint(x: 36, y: 50), control: CGPoint(x: 70, y: 78))
                p.addQuadCurve(to: CGPoint(x: 6, y: 18), control: CGPoint(x: 12, y: 40))
                p.closeSubpath()
                inked(c, p, NSColor(white: 0.1, alpha: 1))
                c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(3)
                c.move(to: CGPoint(x: 14, y: 20)); c.addQuadCurve(to: CGPoint(x: 126, y: 20), control: CGPoint(x: 70, y: 4)); c.strokePath()
                c.setStrokeColor(NSColor.white.cgColor); c.setLineWidth(4)
                c.move(to: CGPoint(x: 58, y: 24)); c.addLine(to: CGPoint(x: 82, y: 44)); c.strokePath()
                c.move(to: CGPoint(x: 82, y: 24)); c.addLine(to: CGPoint(x: 58, y: 44)); c.strokePath()
                inked(c, ellipse(70, 38, 10, 9), .white, line: 2)
                c.setFillColor(ink.cgColor)
                c.fillEllipse(in: CGRect(x: 64, y: 36, width: 4, height: 4))
                c.fillEllipse(in: CGRect(x: 72, y: 36, width: 4, height: 4))
            } else {
                // Bandana with polka dots and knot tails
                inked(c, rounded(CGRect(x: 112, y: 14, width: 26, height: 12), 6), Palette.red, line: 4)
                inked(c, rounded(CGRect(x: 114, y: 2, width: 20, height: 12), 6), Palette.red, line: 4)
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 18, y: 14))
                p.addQuadCurve(to: CGPoint(x: 122, y: 14), control: CGPoint(x: 70, y: 76))
                p.closeSubpath()
                inked(c, p, Palette.red)
                // Even polka dots in staggered rows, clipped to the cloth (inside the ink line).
                c.saveGState()
                c.addPath(p)
                c.clip()
                c.setFillColor(NSColor.white.cgColor)
                for (row, y) in [CGFloat(21), 32].enumerated() {
                    var x: CGFloat = row % 2 == 0 ? 36 : 47
                    while x < 110 {
                        c.fillEllipse(in: CGRect(x: x - 3.5, y: y - 3.5, width: 7, height: 7))
                        x += 22
                    }
                }
                c.restoreGState()
                // Redraw the outline over the dots so the edge stays clean.
                c.addPath(p)
                c.setStrokeColor(ink.cgColor)
                c.setLineWidth(inkWidth)
                c.strokePath()
            }
        }
    }

    // MARK: - Faces

    static let faceSize = CGSize(width: 128, height: 128)
    /// PNG faces are drawn bigger on screen, so they're rasterized at double resolution.
    static let photoFaceSize = CGSize(width: 384, height: 384)

    /// A user face (already cut out, transparent background) turned into a comic head. Empty margins are
    /// trimmed so the *height* of the head sets its size (wide and narrow photos get the same head height);
    /// the bottom is cut into an oval so shoulders and collars disappear; a thin ink outline follows the silhouette.
    static func face(from raw: CGImage) -> SKTexture {
        let source = trimmed(raw)
        let aspect = min(1.5, max(0.55, CGFloat(source.width) / CGFloat(max(1, source.height))))
        let h = photoFaceSize.height, pad: CGFloat = 12
        let s = CGSize(width: ceil((h - pad * 2) * aspect + pad * 2), height: h)
        let drawRect = CGRect(x: pad, y: pad, width: s.width - pad * 2, height: h - pad * 2)
        let cut = image(s) { c in
            // Keep the top half as is, round off the bottom half like a chin.
            c.setFillColor(NSColor.white.cgColor)
            c.fill(CGRect(x: drawRect.minX, y: drawRect.minY + drawRect.height * 0.5, width: drawRect.width, height: drawRect.height * 0.5))
            c.fillEllipse(in: CGRect(x: drawRect.midX - drawRect.width * 0.47, y: drawRect.minY,
                                     width: drawRect.width * 0.94, height: drawRect.height))
            c.setBlendMode(.sourceIn)
            c.draw(source, in: drawRect)
        }
        let silhouette = image(s) { c in
            c.draw(cut, in: CGRect(origin: .zero, size: s))
            c.setBlendMode(.sourceIn)
            c.setFillColor(ink.cgColor)
            c.fill(CGRect(origin: .zero, size: s))
        }
        let img = image(s) { c in
            let o: CGFloat = 5
            for (dx, dy) in [(-o, 0), (o, 0), (0, -o), (0, o), (-o * 0.7, -o * 0.7), (o * 0.7, o * 0.7), (-o * 0.7, o * 0.7), (o * 0.7, -o * 0.7)] {
                c.draw(silhouette, in: CGRect(origin: CGPoint(x: dx, y: dy), size: s))
            }
            c.draw(cut, in: CGRect(origin: .zero, size: s))
        }
        return SKTexture(cgImage: img)
    }

    /// Crops away fully transparent margins.
    private static func trimmed(_ image: CGImage) -> CGImage {
        let w = image.width, h = image.height
        guard w > 0, h > 0, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                                space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                                bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue),
              let data = ctx.data else { return image }
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
        let px = data.bindMemory(to: UInt8.self, capacity: w * h * 4)
        var minX = w, minY = h, maxX = -1, maxY = -1
        for y in 0..<h {
            for x in 0..<w where px[(y * w + x) * 4 + 3] > 24 {
                minX = min(minX, x); maxX = max(maxX, x); minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard maxX >= minX, maxY >= minY else { return image }
        // Bitmap rows run top to bottom, like `cropping(to:)`.
        return image.cropping(to: CGRect(x: minX, y: minY, width: maxX - minX + 1, height: maxY - minY + 1)) ?? image
    }

    /// A generated cartoon pirate face, used to fill the crew until enough real faces are in the folder.
    static func placeholderFace(seed: UInt64) -> SKTexture {
        var rng = SplitMix64(seed: seed)
        let skin = Palette.skins[Int(rng.next() % UInt64(Palette.skins.count))]
        let beard = Palette.beards[Int(rng.next() % UInt64(Palette.beards.count))]
        let patch = rng.next() % 2 == 0
        let hasBeard = rng.next() % 3 != 0
        return texture("face-\(seed)", faceSize) { c in
            let cx: CGFloat = 64, cy: CGFloat = 64
            if hasBeard {
                blob(c, [ellipse(cx, cy - 22, 42, 34), ellipse(cx - 26, cy - 8, 20, 22), ellipse(cx + 26, cy - 8, 20, 22)], beard)
            }
            inked(c, ellipse(cx, cy + 4, 46, 48), skin)
            if hasBeard {
                c.setFillColor(beard.cgColor)
                c.fillEllipse(in: CGRect(x: cx - 30, y: cy - 34, width: 60, height: 40))
            }
            // Big grin
            let mouth = CGMutablePath()
            mouth.move(to: CGPoint(x: cx - 20, y: cy - 8))
            mouth.addQuadCurve(to: CGPoint(x: cx + 20, y: cy - 8), control: CGPoint(x: cx, y: cy - 38))
            mouth.closeSubpath()
            inked(c, mouth, NSColor(srgbRed: 0.5, green: 0.05, blue: 0.08, alpha: 1), line: 4)
            c.setFillColor(NSColor.white.cgColor)
            c.fill(CGRect(x: cx - 14, y: cy - 14, width: 28, height: 6))
            // Nose
            inked(c, ellipse(cx, cy + 4, 9, 7), skin.blended(withFraction: 0.2, of: .red) ?? skin, line: 3)
            // Eyes
            inked(c, ellipse(cx + 17, cy + 22, 11, 13), .white, line: 3)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: cx + 14, y: cy + 17, width: 8, height: 9))
            if patch {
                c.setStrokeColor(ink.cgColor); c.setLineWidth(4)
                c.move(to: CGPoint(x: cx - 44, y: cy + 36)); c.addLine(to: CGPoint(x: cx + 40, y: cy + 14)); c.strokePath()
                c.fillEllipse(in: CGRect(x: cx - 30, y: cy + 12, width: 24, height: 22))
            } else {
                inked(c, ellipse(cx - 17, cy + 22, 11, 13), .white, line: 3)
                c.setFillColor(ink.cgColor) // inked() leaves the fill white
                c.fillEllipse(in: CGRect(x: cx - 20, y: cy + 17, width: 8, height: 9))
            }
            // Brows
            c.setLineWidth(6)
            c.move(to: CGPoint(x: cx + 6, y: cy + 38)); c.addLine(to: CGPoint(x: cx + 28, y: cy + 42)); c.strokePath()
            if !patch { c.move(to: CGPoint(x: cx - 6, y: cy + 38)); c.addLine(to: CGPoint(x: cx - 28, y: cy + 42)); c.strokePath() }
        }
    }

    // MARK: - Scenery

    static let islandSize = CGSize(width: 1000, height: 300)

    static func island() -> SKTexture {
        texture("island", islandSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 10, y: 40))
            p.addCurve(to: CGPoint(x: 500, y: 250), control1: CGPoint(x: 120, y: 200), control2: CGPoint(x: 300, y: 260))
            p.addCurve(to: CGPoint(x: 990, y: 40), control1: CGPoint(x: 700, y: 260), control2: CGPoint(x: 880, y: 200))
            p.addQuadCurve(to: CGPoint(x: 10, y: 40), control: CGPoint(x: 500, y: -10))
            p.closeSubpath()
            c.addPath(p); c.setFillColor(Palette.sand.cgColor); c.fillPath()
            c.saveGState(); c.addPath(p); c.clip()
            c.setFillColor(Palette.wetSand.cgColor)
            c.fillEllipse(in: CGRect(x: -50, y: -120, width: 1100, height: 200))
            c.setFillColor(Palette.sand.blended(withFraction: 0.3, of: .white)!.cgColor)
            c.fillEllipse(in: CGRect(x: 300, y: 170, width: 260, height: 50))
            c.restoreGState()
            c.addPath(p); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            // Grass tufts
            c.setStrokeColor(Palette.leafDark.cgColor); c.setLineWidth(4)
            for x in stride(from: 200, through: 800, by: 150) {
                let y = 150 + 80 * sin(CGFloat(x) / 1000 * .pi)
                for dx in [-10, 0, 10] {
                    c.move(to: CGPoint(x: CGFloat(x + dx), y: y))
                    c.addLine(to: CGPoint(x: CGFloat(x + dx * 2), y: y + 22))
                }
                c.strokePath()
            }
        }
    }

    static let beachSize = CGSize(width: 1920, height: 560)

    static func beach() -> SKTexture {
        texture("beach", beachSize, scale: 1) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 0, y: 0))
            p.addLine(to: CGPoint(x: 0, y: 470))
            p.addCurve(to: CGPoint(x: 1920, y: 450), control1: CGPoint(x: 600, y: 560), control2: CGPoint(x: 1300, y: 380))
            p.addLine(to: CGPoint(x: 1920, y: 0))
            p.closeSubpath()
            c.addPath(p); c.setFillColor(Palette.sand.cgColor); c.fillPath()
            c.saveGState(); c.addPath(p); c.clip()
            c.setFillColor(Palette.sand.blended(withFraction: 0.12, of: .orange)!.cgColor)
            for i in 0..<40 {
                let x = CGFloat((i * 397) % 1920), y = CGFloat((i * 211) % 420)
                c.fillEllipse(in: CGRect(x: x, y: y, width: 30, height: 10))
            }
            c.restoreGState()
            c.addPath(p); c.setStrokeColor(ink.cgColor); c.setLineWidth(8); c.strokePath()
        }
    }

    static let palmSize = CGSize(width: 300, height: 440)

    static func palm() -> SKTexture {
        texture("palm", palmSize) { c in
            // Curved segmented trunk
            for i in 0..<9 {
                let t = CGFloat(i) / 9
                let x = 120 + 50 * t * t
                let y = 10 + t * 320
                inked(c, rounded(CGRect(x: x - 20 + t * 4, y: y, width: 40 - t * 10, height: 44), 10), Palette.wood, line: 4)
            }
            let top = CGPoint(x: 172, y: 350)
            let leafAngles: [CGFloat] = [-0.3, 0.4, 1.2, 2.0, 2.8, 3.5]
            for a in leafAngles {
                let tip = CGPoint(x: top.x + cos(a) * 140, y: top.y + sin(a) * 70 - 30)
                let leaf = CGMutablePath()
                leaf.move(to: top)
                leaf.addQuadCurve(to: tip, control: CGPoint(x: top.x + cos(a) * 80, y: top.y + 80 + sin(a) * 30))
                leaf.addQuadCurve(to: top, control: CGPoint(x: top.x + cos(a) * 60, y: top.y + 10 + sin(a) * 20))
                leaf.closeSubpath()
                inked(c, leaf, Palette.leaf, line: 4)
            }
            for dx in [-14.0, 6.0] {
                inked(c, ellipse(top.x + dx, top.y - 18, 12, 12), Palette.woodDark, line: 3)
            }
        }
    }

    static let shipSize = CGSize(width: 760, height: 620)
    /// Deck height inside the ship texture (from the bottom), used to stand pirates on it.
    static let shipDeckY: CGFloat = 196
    static let shipMastX: CGFloat = 380

    static func ship() -> SKTexture {
        texture("ship", shipSize) { c in
            // Mast + sails
            inked(c, CGPath(rect: CGRect(x: shipMastX - 12, y: 180, width: 24, height: 420), transform: nil), Palette.wood, line: 5)
            for (y, w, h) in [(250.0, 360.0, 150.0), (420.0, 280.0, 120.0)] {
                let s = CGMutablePath()
                s.move(to: CGPoint(x: shipMastX - w / 2, y: y + h))
                s.addLine(to: CGPoint(x: shipMastX + w / 2, y: y + h))
                s.addQuadCurve(to: CGPoint(x: shipMastX + w / 2 - 10, y: y), control: CGPoint(x: shipMastX + w / 2 + 40, y: y + h / 2))
                s.addLine(to: CGPoint(x: shipMastX - w / 2 + 10, y: y))
                s.addQuadCurve(to: CGPoint(x: shipMastX - w / 2, y: y + h), control: CGPoint(x: shipMastX - w / 2 + 40, y: y + h / 2))
                s.closeSubpath()
                inked(c, s, Palette.sail)
            }
            // Skull on the big sail
            inked(c, ellipse(shipMastX, 330, 34, 30), .white, line: 4)
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: shipMastX - 20, y: 325, width: 14, height: 14))
            c.fillEllipse(in: CGRect(x: shipMastX + 6, y: 325, width: 14, height: 14))
            // Crow's nest
            inked(c, rounded(CGRect(x: shipMastX - 40, y: 560, width: 80, height: 30), 6), Palette.woodDark, line: 5)
            // Hull
            let hull = CGMutablePath()
            hull.move(to: CGPoint(x: 20, y: 230))
            hull.addLine(to: CGPoint(x: 140, y: 200))
            hull.addLine(to: CGPoint(x: 620, y: 200))
            hull.addLine(to: CGPoint(x: 740, y: 250))
            hull.addQuadCurve(to: CGPoint(x: 600, y: 30), control: CGPoint(x: 730, y: 60))
            hull.addLine(to: CGPoint(x: 140, y: 30))
            hull.addQuadCurve(to: CGPoint(x: 20, y: 230), control: CGPoint(x: 30, y: 60))
            hull.closeSubpath()
            c.addPath(hull); c.setFillColor(Palette.wood.cgColor); c.fillPath()
            c.saveGState(); c.addPath(hull); c.clip()
            c.setStrokeColor(Palette.woodDark.cgColor); c.setLineWidth(4)
            for y in stride(from: 60.0, through: 200, by: 34) {
                c.move(to: CGPoint(x: 0, y: y)); c.addLine(to: CGPoint(x: 760, y: y)); c.strokePath()
            }
            c.setFillColor(Palette.gold.cgColor)
            c.fill(CGRect(x: 0, y: 176, width: 760, height: 10))
            c.restoreGState()
            c.addPath(hull); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            // Cannon ports
            for x in stride(from: 200.0, through: 560, by: 120) {
                inked(c, ellipse(x, 120, 20, 20), NSColor(white: 0.1, alpha: 1), line: 4)
                inked(c, ellipse(x, 120, 10, 10), NSColor(white: 0.3, alpha: 1), line: 3)
            }
        }
    }

    static let flagSize = CGSize(width: 130, height: 84)

    static func flag() -> SKTexture {
        texture("flag", flagSize) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 4, y: 4))
            p.addQuadCurve(to: CGPoint(x: 124, y: 10), control: CGPoint(x: 64, y: 20))
            p.addLine(to: CGPoint(x: 120, y: 76))
            p.addQuadCurve(to: CGPoint(x: 4, y: 80), control: CGPoint(x: 64, y: 64))
            p.closeSubpath()
            inked(c, p, NSColor(white: 0.08, alpha: 1), line: 4)
            inked(c, ellipse(62, 48, 16, 14), .white, line: 2)
            c.setStrokeColor(NSColor.white.cgColor); c.setLineWidth(5)
            c.move(to: CGPoint(x: 40, y: 18)); c.addLine(to: CGPoint(x: 84, y: 36)); c.strokePath()
            c.move(to: CGPoint(x: 84, y: 18)); c.addLine(to: CGPoint(x: 40, y: 36)); c.strokePath()
            c.setFillColor(ink.cgColor)
            c.fillEllipse(in: CGRect(x: 53, y: 44, width: 7, height: 7))
            c.fillEllipse(in: CGRect(x: 64, y: 44, width: 7, height: 7))
        }
    }

    static let castleSize = CGSize(width: 1100, height: 760)
    static let castleFlagXs: [CGFloat] = [110, 990]
    /// Window bottom-centers (castle texture points), on the climbing columns so climbers pass them.
    static let castleWindows: [CGPoint] = [CGPoint(x: 120, y: 410), CGPoint(x: 300, y: 280), CGPoint(x: 800, y: 280), CGPoint(x: 980, y: 410)]
    static let castleWindowSize = CGSize(width: 66, height: 100)
    static let castleFlagTopY: CGFloat = 750
    /// Climbable wall columns (x in texture space) and the tower-top platforms pirates jump from.
    static let castleClimbXs: [CGFloat] = [120, 300, 375, 450, 720, 800, 870, 980]
    static let castleTopY: [CGFloat] = [664, 500, 500, 500, 500, 500, 500, 664]
    /// Columns with a ladder leaning against the wall (indices into `castleClimbXs`); climbing those is quicker.
    static let castleLadders: [Int] = [2, 4, 6]
    /// Walkable tops (texture x ranges and height): left tower, wall, right tower.
    static let castlePlatforms: [(ClosedRange<CGFloat>, CGFloat)] = [(40...180, 664), (230...870, 500), (920...1060, 664)]

    static func castle() -> SKTexture {
        texture("castle", castleSize, scale: 1.5) { c in
            func crenellated(_ r: CGRect) -> CGPath {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: r.minX, y: r.minY))
                p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
                let teeth = max(3, Int(r.width / 50))
                let w = r.width / CGFloat(teeth * 2 - 1)
                for i in 0..<(teeth * 2 - 1) {
                    let x = r.minX + CGFloat(i) * w
                    let up = i % 2 == 0
                    p.addLine(to: CGPoint(x: x, y: r.maxY + (up ? 34 : 0)))
                    p.addLine(to: CGPoint(x: x + w, y: r.maxY + (up ? 34 : 0)))
                    p.addLine(to: CGPoint(x: x + w, y: r.maxY))
                }
                p.addLine(to: CGPoint(x: r.maxX, y: r.minY))
                p.closeSubpath()
                return p
            }
            func bricks(_ path: CGPath, _ r: CGRect) {
                c.saveGState(); c.addPath(path); c.clip()
                c.setStrokeColor(Palette.stoneDark.cgColor); c.setLineWidth(3)
                var row = 0
                for y in stride(from: r.minY, through: r.maxY + 40, by: 36) {
                    c.move(to: CGPoint(x: r.minX, y: y)); c.addLine(to: CGPoint(x: r.maxX, y: y)); c.strokePath()
                    let off: CGFloat = row % 2 == 0 ? 0 : 35
                    for x in stride(from: r.minX + off, through: r.maxX, by: 70) {
                        c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x, y: y + 36)); c.strokePath()
                    }
                    row += 1
                }
                c.restoreGState()
                c.addPath(path); c.setStrokeColor(ink.cgColor); c.setLineWidth(inkWidth); c.strokePath()
            }
            let wallRect = CGRect(x: 200, y: 10, width: 700, height: 480)
            let wall = crenellated(wallRect)
            c.addPath(wall); c.setFillColor(Palette.stone.cgColor); c.fillPath()
            bricks(wall, wallRect)
            for x in [20.0, 900.0] {
                let r = CGRect(x: x, y: 10, width: 180, height: 640)
                let tower = crenellated(r)
                c.addPath(tower); c.setFillColor(Palette.stone.blended(withFraction: 0.1, of: .white)!.cgColor); c.fillPath()
                bricks(tower, r)
            }
            for w in castleWindows {
                inked(c, rounded(CGRect(x: w.x - castleWindowSize.width / 2, y: w.y, width: castleWindowSize.width, height: castleWindowSize.height),
                                 castleWindowSize.width / 2), NSColor(white: 0.08, alpha: 1), line: 5)
            }
            // Gate
            let gate = CGMutablePath()
            gate.addRoundedRect(in: CGRect(x: 470, y: 10, width: 160, height: 220), cornerWidth: 80, cornerHeight: 80)
            inked(c, gate, Palette.woodDark)
            c.setStrokeColor(ink.cgColor); c.setLineWidth(4)
            for x in stride(from: 500.0, through: 600, by: 32) {
                c.move(to: CGPoint(x: x, y: 14)); c.addLine(to: CGPoint(x: x, y: 200)); c.strokePath()
            }
            // Flag poles on the towers (the pennants are separate, waving sprites).
            for x in castleFlagXs {
                c.setStrokeColor(ink.cgColor); c.setLineWidth(6)
                c.move(to: CGPoint(x: x, y: 684)); c.addLine(to: CGPoint(x: x, y: 752)); c.strokePath()
            }
        }
    }

    static let cloudSize = CGSize(width: 280, height: 140)

    static func cloud() -> SKTexture {
        texture("cloud", cloudSize) { c in
            blob(c, [ellipse(80, 60, 60, 45), ellipse(150, 80, 70, 55), ellipse(210, 58, 55, 40), ellipse(140, 45, 100, 35)], .white, line: 5)
        }
    }

    static let puffSize = CGSize(width: 160, height: 140)

    static func puff() -> SKTexture {
        texture("puff", puffSize) { c in
            blob(c, [ellipse(60, 60, 40, 36), ellipse(100, 76, 44, 40), ellipse(90, 44, 40, 32), ellipse(64, 92, 30, 28)],
                 NSColor(white: 0.95, alpha: 1), line: 4)
        }
    }

    static let sunSize = CGSize(width: 260, height: 260)

    static func sun(moon: Bool) -> SKTexture {
        texture("sun-\(moon)", sunSize) { c in
            if moon {
                inked(c, ellipse(130, 130, 90, 90), NSColor(srgbRed: 1, green: 0.97, blue: 0.8, alpha: 1))
                c.setFillColor(NSColor(srgbRed: 0.85, green: 0.82, blue: 0.65, alpha: 1).cgColor)
                for (x, y, r) in [(100.0, 150.0, 18.0), (160.0, 110.0, 12.0), (150.0, 170.0, 9.0)] {
                    c.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
                }
            } else {
                inked(c, ellipse(130, 130, 90, 90), NSColor(srgbRed: 1, green: 0.85, blue: 0.2, alpha: 1))
                c.setFillColor(NSColor(srgbRed: 1, green: 0.95, blue: 0.6, alpha: 1).cgColor)
                c.fillEllipse(in: CGRect(x: 80, y: 140, width: 50, height: 40))
            }
        }
    }

    static func sunRays() -> SKTexture {
        texture("rays", CGSize(width: 420, height: 420)) { c in
            let center = CGPoint(x: 210, y: 210)
            for i in 0..<12 {
                let a = CGFloat(i) / 12 * 2 * .pi
                let p = CGMutablePath()
                p.move(to: CGPoint(x: center.x + cos(a - 0.1) * 110, y: center.y + sin(a - 0.1) * 110))
                p.addLine(to: CGPoint(x: center.x + cos(a) * 200, y: center.y + sin(a) * 200))
                p.addLine(to: CGPoint(x: center.x + cos(a + 0.1) * 110, y: center.y + sin(a + 0.1) * 110))
                p.closeSubpath()
                inked(c, p, NSColor(srgbRed: 1, green: 0.65, blue: 0.1, alpha: 1), line: 4)
            }
        }
    }

    static let burstSize = CGSize(width: 560, height: 340)

    /// Comic "BOOM!" style starburst with a word in it.
    static func burst(_ word: String, color: NSColor = Palette.gold) -> SKTexture {
        texture("burst-\(word)", burstSize) { c in
            let center = CGPoint(x: 280, y: 170)
            func star(_ scale: CGFloat) -> CGPath {
                let p = CGMutablePath()
                let n = 18
                for i in 0..<(n * 2) {
                    let a = CGFloat(i) / CGFloat(n * 2) * 2 * .pi
                    let r: CGFloat = (i % 2 == 0 ? 1 : 0.72) * scale
                    let pt = CGPoint(x: center.x + cos(a) * r * 270, y: center.y + sin(a) * r * 160)
                    i == 0 ? p.move(to: pt) : p.addLine(to: pt)
                }
                p.closeSubpath()
                return p
            }
            inked(c, star(1), Palette.red)
            inked(c, star(0.8), color, line: 4)
            drawText(c, word, in: CGRect(x: 0, y: 0, width: 560, height: 340), size: 110, color: .white, stroke: 5)
        }
    }

    static func spark() -> SKTexture {
        texture("spark", CGSize(width: 24, height: 24)) { c in
            c.setFillColor(NSColor.white.cgColor)
            c.fillEllipse(in: CGRect(x: 4, y: 4, width: 16, height: 16))
        }
    }

    // MARK: - Siren (Ö)

    static let sirenBeamSize = CGSize(width: 1100, height: 360)
    /// One light cone, from the lamp (left middle) outward: bright at the root, fading toward the tip.
    static func sirenBeam() -> SKTexture {
        let sz = sirenBeamSize
        return texture("sirenBeam", sz, scale: 1) { c in
            let path = CGMutablePath()
            path.move(to: CGPoint(x: 0, y: sz.height / 2 - 14))
            path.addLine(to: CGPoint(x: sz.width, y: 0))
            path.addLine(to: CGPoint(x: sz.width, y: sz.height))
            path.addLine(to: CGPoint(x: 0, y: sz.height / 2 + 14))
            path.closeSubpath()
            c.addPath(path)
            c.clip()
            let g = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB)!,
                               colors: [NSColor.white.cgColor, NSColor.white.withAlphaComponent(0.55).cgColor,
                                        NSColor.white.withAlphaComponent(0).cgColor] as CFArray,
                               locations: [0, 0.25, 1])!
            c.drawLinearGradient(g, start: .zero, end: CGPoint(x: sz.width, y: 0), options: [])
        }
    }

    static let sirenLampSize = CGSize(width: 150, height: 150)
    /// The rotating beacon: a red glass dome on a dark base, comic style.
    static func sirenLamp() -> SKTexture {
        texture("sirenLamp", sirenLampSize) { c in
            let base = CGPath(roundedRect: CGRect(x: 15, y: 10, width: 120, height: 30), cornerWidth: 8, cornerHeight: 8, transform: nil)
            inked(c, base, NSColor(white: 0.18, alpha: 1))
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: 28, y: 40))
            dome.addLine(to: CGPoint(x: 28, y: 90))
            dome.addArc(center: CGPoint(x: 75, y: 90), radius: 47, startAngle: .pi, endAngle: 0, clockwise: true)
            dome.addLine(to: CGPoint(x: 122, y: 40))
            dome.closeSubpath()
            inked(c, dome, NSColor(red: 0.95, green: 0.08, blue: 0.08, alpha: 1))
            // Glass highlight and the bulb inside.
            c.setFillColor(NSColor(red: 1, green: 0.8, blue: 0.7, alpha: 0.9).cgColor)
            c.fillEllipse(in: CGRect(x: 58, y: 55, width: 34, height: 40))
            c.setStrokeColor(NSColor.white.withAlphaComponent(0.75).cgColor)
            c.setLineWidth(7)
            c.addArc(center: CGPoint(x: 75, y: 90), radius: 33, startAngle: .pi * 0.62, endAngle: .pi * 0.88, clockwise: false)
            c.strokePath()
            c.move(to: CGPoint(x: 42, y: 50)); c.addLine(to: CGPoint(x: 42, y: 78))
            c.strokePath()
        }
    }
}
