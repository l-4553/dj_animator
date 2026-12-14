import AppKit
import SpriteKit

/// The DJ's name on the sets: boards, banners and marquees in the comic style, drawn for whatever name the
/// curtain shows (long names shrink to fit).
extension ComicArt {
    private static func rgb(_ hex: Int) -> NSColor {
        NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255, blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }

    /// How a DJ sign looks.
    enum SignStyle: String {
        /// Planks with yellow letters (tree decks, ski bars, Fairy signposts).
        case wood
        /// A dark board with a glowing tube border (Goa booths and stages).
        case neon
        /// A red cloth banner with a gold hem (castle halls, ships).
        case cloth
        /// A theatre marquee ringed with light bulbs.
        case marquee
        /// Scorched iron with ember letters (hell).
        case iron
        /// No board: letters painted straight onto what it's fixed to (a ship's hull).
        case painted
        /// A pale wet board with sea-glass letters (the deep sea).
        case sea
    }

    /// What holds the sign: nothing, two posts underneath (`length` long), or two ropes above it.
    enum SignMount: Equatable {
        case none
        case posts(CGFloat)
        case ropes(CGFloat)

        var length: CGFloat {
            switch self {
            case .none: 0
            case .posts(let l), .ropes(let l): l
            }
        }
    }

    /// The sign's texture size for a board of `board` size with its mount.
    static func djSignSize(board: CGSize, mount: SignMount) -> CGSize {
        CGSize(width: board.width, height: board.height + mount.length)
    }

    /// A board of `board` size with `name` in big letters (and `subtitle`, e.g. the place, small above it).
    static func djSign(_ name: String, style: SignStyle, board: CGSize, subtitle: String? = nil, mount: SignMount = .none) -> SKTexture {
        let total = djSignSize(board: board, mount: mount)
        let key = "djsign-\(style.rawValue)-\(Int(board.width))x\(Int(board.height))-\(mount)-\(subtitle ?? "")-\(name)"
        return texture(key, total) { c in
            // Where the board sits in the texture.
            let by: CGFloat = { if case .posts = mount { return mount.length }; return 0 }()
            let b = CGRect(x: 0, y: by, width: board.width, height: board.height).insetBy(dx: 5, dy: 5)
            // Mount first, so the board covers its ends.
            switch mount {
            case .posts(let l):
                for x in [b.minX + b.width * 0.12, b.maxX - b.width * 0.12] {
                    inked(c, CGPath(rect: CGRect(x: x - 9, y: 2, width: 18, height: l + 20), transform: nil), style == .neon ? rgb(0x3A3550) : rgb(0x6B4423), line: 4)
                }
            case .ropes(let l):
                for x in [b.minX + b.width * 0.15, b.maxX - b.width * 0.15] {
                    c.move(to: CGPoint(x: x, y: b.maxY - 8)); c.addLine(to: CGPoint(x: x, y: b.maxY + l))
                    c.setStrokeColor(ink.cgColor); c.setLineWidth(style == .iron ? 7 : 5); c.strokePath()
                }
            case .none: break
            }
            let radius = min(18, b.height * 0.2)
            var text = NSColor.white
            switch style {
            case .wood:
                inked(c, rounded(b, radius), rgb(0x8B5A2B))
                c.setStrokeColor(rgb(0x5E3A17).cgColor); c.setLineWidth(3)
                for k in 1..<3 { let y = b.minY + b.height * CGFloat(k) / 3; c.move(to: CGPoint(x: b.minX + 8, y: y)); c.addLine(to: CGPoint(x: b.maxX - 8, y: y)); c.strokePath() }
                text = rgb(0xFFD23F)
            case .neon:
                inked(c, rounded(b, radius), rgb(0x1E1030))
                let inner = rounded(b.insetBy(dx: 9, dy: 9), max(4, radius - 6))
                c.addPath(inner); c.setStrokeColor(NSColor.systemPink.withAlphaComponent(0.35).cgColor); c.setLineWidth(12); c.strokePath()
                c.addPath(inner); c.setStrokeColor(NSColor.systemPink.cgColor); c.setLineWidth(4); c.strokePath()
                text = rgb(0x7CF7FF)
            case .cloth:
                let cloth = CGMutablePath()
                cloth.move(to: CGPoint(x: b.minX, y: b.maxY))
                cloth.addLine(to: CGPoint(x: b.maxX, y: b.maxY))
                cloth.addLine(to: CGPoint(x: b.maxX - 6, y: b.minY + 12))
                cloth.addQuadCurve(to: CGPoint(x: b.minX + 6, y: b.minY + 12), control: CGPoint(x: b.midX, y: b.minY - 10))
                cloth.closeSubpath()
                inked(c, cloth, rgb(0xC62828))
                c.setStrokeColor(rgb(0xF2C14E).cgColor); c.setLineWidth(5)
                c.move(to: CGPoint(x: b.minX + 4, y: b.maxY - 10)); c.addLine(to: CGPoint(x: b.maxX - 4, y: b.maxY - 10)); c.strokePath()
                text = rgb(0xFFE27A)
            case .marquee:
                inked(c, rounded(b, radius), rgb(0x9E1B1B))
                let n = max(6, Int(b.width / 34)), m = max(2, Int(b.height / 34))
                var bulbs: [CGPoint] = []
                for i in 0...n { let x = b.minX + 12 + (b.width - 24) * CGFloat(i) / CGFloat(n); bulbs += [CGPoint(x: x, y: b.minY + 11), CGPoint(x: x, y: b.maxY - 11)] }
                for j in 1..<m { let y = b.minY + 11 + (b.height - 22) * CGFloat(j) / CGFloat(m); bulbs += [CGPoint(x: b.minX + 11, y: y), CGPoint(x: b.maxX - 11, y: y)] }
                for p in bulbs { inked(c, ellipse(p.x, p.y, 6, 6), rgb(0xFFE680), line: 2) }
                text = rgb(0xFFE27A)
            case .iron:
                inked(c, rounded(b, 6), rgb(0x2B1414))
                c.setFillColor(rgb(0x8A8A8A).cgColor)
                for p in [CGPoint(x: b.minX + 12, y: b.minY + 12), CGPoint(x: b.maxX - 12, y: b.minY + 12), CGPoint(x: b.minX + 12, y: b.maxY - 12), CGPoint(x: b.maxX - 12, y: b.maxY - 12)] {
                    c.fillEllipse(in: CGRect(x: p.x - 5, y: p.y - 5, width: 10, height: 10))
                }
                text = rgb(0xFF9A2E)
            case .painted:
                text = rgb(0xFFF3C4)
            case .sea:
                inked(c, rounded(b, radius), rgb(0xE8F4F2))
                c.addPath(rounded(b.insetBy(dx: 8, dy: 8), max(4, radius - 5))); c.setStrokeColor(rgb(0x7FC8C0).cgColor); c.setLineWidth(4); c.strokePath()
                text = rgb(0xFF7A59)
            }
            // Letters
            let pad: CGFloat = style == .painted ? 4 : 18 + (style == .marquee ? 12 : 0)
            var area = b.insetBy(dx: pad, dy: style == .painted ? 2 : 10 + (style == .marquee ? 8 : 0))
            if let subtitle, !subtitle.isEmpty {
                let sh = area.height * 0.3
                let sub = CGRect(x: area.minX, y: area.maxY - sh, width: area.width, height: sh)
                drawText(c, subtitle, in: sub, size: fittingSize(subtitle, width: sub.width, size: sh * 0.85, minSize: 6), color: .white, stroke: 2)
                area.size.height -= sh
            }
            let size = fittingSize(name, width: area.width, size: area.height * 0.82, minSize: 6)
            drawText(c, name, in: area, size: size, color: text, stroke: max(2, size / 12))
        }
    }
}
