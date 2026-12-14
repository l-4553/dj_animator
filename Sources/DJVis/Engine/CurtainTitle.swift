import AppKit
import SpriteKit

/// The DJ's name in big 3D comic letters in front of the closed curtain (screen space, centered).
///
/// - When the curtain closes it floats down from above into the middle, typing itself out letter by
///   letter on the way, then keeps drifting and slowly turning in 3D as one solid piece.
/// - When the curtain opens it falls down out of the frame.
///
/// The 3D look: each letter is a face sprite plus a stack of darker extrusion copies behind it; turning
/// (yaw/pitch) squeezes and scales the letters by their depth and shifts the extrusion, like a solid block.
final class CurtainTitle: SKNode {
    var text: String = "" {
        didSet {
            guard text != oldValue else { return }
            rebuild()
            if phase != .hidden { typed = 0 }
        }
    }

    private struct Letter {
        let node: SKNode
        let face: SKSpriteNode
        let depth: [SKSpriteNode]
        /// Center x along the line (unscaled).
        let x: CGFloat
    }

    private enum Phase { case hidden, entering, shown, leaving }
    private var phase = Phase.hidden
    private var letters: [Letter] = []
    private let tilt = SKNode()
    /// How many letters are typed out (fractional while the next one pops in).
    private var typed: CGFloat = 0
    /// Height of the whole title above (+) / below (−) its resting place, and its fall speed when leaving.
    private var lift: CGFloat = 900
    private var fall: CGFloat = 0
    private var phaseTime: CGFloat = 0
    private var time: CGFloat = 0
    /// Fitted to the screen width.
    private var fit: CGFloat = 1

    static let fontSize: CGFloat = 170
    private static let layers = 7
    private static let typeSpeed: CGFloat = 11 // letters per second

    override init() {
        super.init()
        addChild(tilt)
        isHidden = true
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Letters

    private static var font: NSFont {
        NSFont(name: "Impact", size: fontSize) ?? NSFont.systemFont(ofSize: fontSize, weight: .black)
    }

    private static func advance(_ ch: Character) -> CGFloat {
        NSAttributedString(string: String(ch), attributes: [.font: font]).size().width
    }

    /// One glyph, filled and inked, in a texture with room for the outline.
    private static func glyph(_ ch: Character, fill: NSColor, highlight: NSColor?) -> (SKTexture, CGSize) {
        let s = NSAttributedString(string: String(ch), attributes: [.font: font]).size()
        let size = CGSize(width: ceil(s.width) + 40, height: ceil(s.height) + 30)
        let key = "title-\(ch)-\(fill.description)-\(highlight != nil)"
        let tex = ComicArt.texture(key, size) { c in
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(cgContext: c, flipped: false)
            let at = CGPoint(x: 20, y: 15)
            NSAttributedString(string: String(ch), attributes: [
                .font: font, .foregroundColor: NSColor.black, .strokeColor: NSColor.black, .strokeWidth: -14,
            ]).draw(at: at)
            NSAttributedString(string: String(ch), attributes: [.font: font, .foregroundColor: fill]).draw(at: at)
            if let highlight {
                // Comic shine: the top part of the letter lighter, with a hard edge.
                c.saveGState()
                c.clip(to: CGRect(x: 0, y: size.height * 0.55, width: size.width, height: size.height))
                NSAttributedString(string: String(ch), attributes: [.font: font, .foregroundColor: highlight]).draw(at: at)
                c.restoreGState()
            }
            NSGraphicsContext.restoreGraphicsState()
        }
        return (tex, size)
    }

    /// Ink box of a glyph (x range within its advance).
    private static func ink(_ ch: Character) -> (minX: CGFloat, maxX: CGFloat) {
        let f = font as CTFont
        var u = Array(String(ch).utf16), g = [CGGlyph](repeating: 0, count: u.count)
        guard CTFontGetGlyphsForCharacters(f, &u, &g, u.count) else { return (0, advance(ch)) }
        let r = CTFontGetBoundingRectsForGlyphs(f, .default, g, nil, 1)
        return (r.minX, r.maxX)
    }

    /// Gap between the ink of two neighbours: tight between small letters, more next to capitals (bigger
    /// letters look cramped at the same spacing).
    private static func gap(_ a: Character, _ b: Character) -> CGFloat {
        switch (a.isUppercase || a.isNumber, b.isUppercase || b.isNumber) {
        case (true, true): 16
        case (false, false): 5
        default: 10
        }
    }

    private func rebuild() {
        letters.forEach { $0.node.removeFromParent() }
        letters = []
        // Lay the letters out by their ink: where each one's ink starts, then the sprite center from that.
        let chars = Array(text)
        let inks = chars.map(Self.ink)
        var starts: [CGFloat] = [], x: CGFloat = 0, prev: Character?
        for (ch, ink) in zip(chars, inks) {
            if ch == " " {
                x += Self.advance(ch) * 1.2 + 16
                prev = nil
                starts.append(x)
                continue
            }
            if let prev { x += Self.gap(prev, ch) }
            starts.append(x)
            x += ink.maxX - ink.minX
            prev = ch
        }
        let total = x
        fit = min(1, 1650 / max(1, total))
        for (i, ch) in chars.enumerated() {
            guard ch != " " else { continue }
            // The sprite's center is the middle of the advance (the glyph is drawn centered in its texture).
            let inkLeft = starts[i] - total / 2
            let center = inkLeft - inks[i].minX + ceil(Self.advance(ch)) / 2
            let node = SKNode()
            let (faceTex, size) = Self.glyph(ch, fill: NSColor(srgbRed: 1, green: 0.78, blue: 0.1, alpha: 1),
                                             highlight: NSColor(srgbRed: 1, green: 0.93, blue: 0.45, alpha: 1))
            let (depthTex, _) = Self.glyph(ch, fill: NSColor(srgbRed: 0.75, green: 0.18, blue: 0.1, alpha: 1), highlight: nil)
            let depth = (0..<Self.layers).map { i -> SKSpriteNode in
                let d = SKSpriteNode(texture: depthTex, size: size)
                d.zPosition = -CGFloat(Self.layers - i) * 0.01 - 0.1
                d.colorBlendFactor = 0.5 * CGFloat(Self.layers - i) / CGFloat(Self.layers) // darker further back
                d.color = .black
                node.addChild(d)
                return d
            }
            let face = SKSpriteNode(texture: faceTex, size: size)
            node.addChild(face)
            node.alpha = 0
            tilt.addChild(node)
            letters.append(Letter(node: node, face: face, depth: depth, x: center))
        }
    }

    // MARK: - Running

    /// `show`: whether the title should be on screen (the curtain is closed or closing).
    func update(dt: CGFloat, show: Bool, beat: Double, energy: CGFloat) {
        time += dt
        phaseTime += dt
        switch (phase, show) {
        case (.hidden, true), (.leaving, true):
            // Always comes in from above (also when it was just falling out at the bottom).
            phase = .entering
            phaseTime = 0
            typed = 0
            lift = 900
            fall = 0
            isHidden = false
        case (.entering, false), (.shown, false):
            phase = .leaving
            phaseTime = 0
            fall = 0
        default:
            break
        }

        switch phase {
        case .hidden:
            return
        case .entering:
            // Softly down into the middle (ease out); typing as it comes.
            lift += (0 - lift) * min(1, dt * 1.6)
            if lift < 2 { lift = 0; phase = .shown }
        case .shown:
            break
        case .leaving:
            // Drops out of the frame, faster and faster.
            fall += dt * 2600
            lift -= fall * dt
            if lift < -1100 { phase = .hidden; isHidden = true; return }
        }
        typed = min(CGFloat(letters.count), typed + dt * Self.typeSpeed)

        // Slow 3D drift; a bigger swing while it's coming in.
        let settle = phase == .entering ? max(0, 1 - phaseTime / 2.5) : 0
        let yaw = 0.32 * sin(time * 0.37) + 0.35 * settle * sin(phaseTime * 2.2)
        let pitch = 0.16 * sin(time * 0.29 + 1.3) + 0.2 * settle
        let roll = 0.05 * sin(time * 0.23 + 2) + (phase == .leaving ? -0.25 * min(1, phaseTime * 1.5) : 0.12 * settle)
        tilt.zRotation = roll
        tilt.position = CGPoint(x: 30 * sin(time * 0.19), y: lift + 22 * sin(time * 0.8))
        tilt.setScale(fit)
        alpha = 1

        let extrude = CGPoint(x: 5 - 34 * sin(yaw), y: -9 + 30 * sin(pitch))
        for (i, l) in letters.enumerated() {
            // Typing: each letter pops in big and settles.
            let shown = min(1, max(0, typed - CGFloat(i)))
            l.node.alpha = shown > 0 ? 1 : 0
            let pop = shown > 0 && shown < 1 ? 1 + 0.6 * (1 - shown) : 1
            // Perspective: depth along the line from the yaw; nearer letters bigger.
            let z = l.x * sin(yaw)
            let persp = 1500 / (1500 + z)
            l.node.position = CGPoint(x: l.x * cos(yaw) * persp, y: 0)
            l.node.xScale = pop * persp * (0.75 + 0.25 * cos(yaw))
            l.node.yScale = pop * persp * cos(pitch)
            l.node.zRotation = 0.04 * sin(time * 1.1 + CGFloat(i))
            for (k, d) in l.depth.enumerated() {
                let f = CGFloat(Self.layers - k) / CGFloat(Self.layers)
                d.position = CGPoint(x: extrude.x * f * 1.6, y: extrude.y * f * 1.6)
            }
        }
    }
}
