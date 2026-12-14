import AppKit
import SpriteKit

/// Debug: `DJANIMATOR_EXPORT=/dir` (with `DJANIMATOR_ACT`, `DJANIMATOR_SCENE` and `DJANIMATOR_DEMO=1`) exports the
/// running scene for the web landing page (`docs/`), then quits. Once the set has settled it freezes on the wide
/// shot and writes:
/// - `bg.png`: the set without the crew,
/// - `crew-N.png`: each crew member cut out,
/// - `scene.json`: where each one stands, as fractions of the frame (top-left origin), back to front,
/// - `char-<kind>-N.png`: the side characters (witch, troll, …) cut out on their own,
/// - `full.png` and `check.png`: the real frame and the set recomposed from the parts, to compare,
/// - `curtain.png` and `valance.png`: the stage curtain's drape and pelmet.
/// Everything is rendered at `resolution`× the 1920×1080 canvas, sharp on Retina screens and phones.
@MainActor
enum WebExport {
    static let resolution: CGFloat = 2

    struct Actor: Encodable {
        let src: String
        let x: Double, y: Double, w: Double, h: Double
        /// Mirrored on screen (the cut-out is drawn facing its own way).
        let flip: Bool
    }

    struct Layout: Encodable {
        let bg: String
        let crew: [Actor]
    }

    static func run(stage: Stage, view: SKView, to dir: URL, after delay: TimeInterval) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            export(stage: stage, view: view, to: dir)
            NSApp.terminate(nil)
        }
    }

    private static func export(stage: Stage, view: SKView, to dir: URL) {
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let canvas = Stage.canvas
        // Freeze on the wide shot.
        stage.isPaused = true
        stage.cam.position = CGPoint(x: canvas.width / 2, y: canvas.height / 2)
        stage.cam.zRotation = 0
        // A scene twice the size seeing the same part of the set: the camera zooms in by as much, and its own
        // children (screen-space overlays) grow to match.
        stage.size = CGSize(width: canvas.width * resolution, height: canvas.height * resolution)
        stage.cam.setScale(1 / (1.035 * resolution))
        for node in stage.cam.children {
            node.position = CGPoint(x: node.position.x * resolution, y: node.position.y * resolution)
            node.xScale *= resolution; node.yScale *= resolution
        }
        // Only the set itself: no drop-mode sunburst, zoom blur or pad tint, no comic burst words (screen bursts
        // sit on the camera at z ≥ 450, word pops in the set at 450).
        stage.content.shouldEnableEffects = false
        for node in stage.cam.children where node !== stage.show && (node.zPosition >= 450 || (-100 < node.zPosition && node.zPosition <= -99)) {
            node.isHidden = true
        }
        stage.content.enumerateChildNodes(withName: "//*") { node, _ in if node.zPosition == 450 { node.isHidden = true } }
        let visible = CGSize(width: canvas.width / 1.035, height: canvas.height / 1.035)
        let origin = CGPoint(x: stage.cam.position.x - visible.width / 2, y: stage.cam.position.y - visible.height / 2)

        guard let full = render(stage, in: view) else { return }
        write(full, to: dir.appendingPathComponent("full.png"))

        // Crew on screen, back to front (SpriteKit draws by accumulated z).
        let crew = stage.pirates.filter { $0.parent != nil && !$0.isHidden && $0.alpha > 0.05 }
            .sorted { globalZ($0) < globalZ($1) }
        crew.forEach { $0.isHidden = true }
        guard let bg = render(stage, in: view) else { return }
        write(bg, to: dir.appendingPathComponent("bg.png"))
        crew.forEach { $0.isHidden = false }

        var actors: [Actor] = []
        var parts: [(CGImage, CGRect, Bool)] = []
        for p in crew {
            guard let parent = p.parent, let image = renderLarge(p, in: view) else { continue }
            // The cut-out covers the pirate's accumulated frame; map its corners to the frozen frame.
            let f = p.calculateAccumulatedFrame()
            let corners = [CGPoint(x: f.minX, y: f.minY), CGPoint(x: f.maxX, y: f.maxY)].map { stage.convert($0, from: parent) }
            let minX = min(corners[0].x, corners[1].x), maxX = max(corners[0].x, corners[1].x)
            let minY = min(corners[0].y, corners[1].y), maxY = max(corners[0].y, corners[1].y)
            let x = (minX - origin.x) / visible.width, w = (maxX - minX) / visible.width
            let top = 1 - (maxY - origin.y) / visible.height, h = (maxY - minY) / visible.height
            guard x + w > 0, x < 1, top + h > 0, top < 1, w > 0.005 else { continue }
            // Facing: whether the pirate (with all its parents) ends up mirrored on screen.
            let flip = stage.convert(CGPoint(x: 1, y: 0), from: p).x < stage.convert(.zero, from: p).x
            let name = "crew-\(actors.count).png"
            write(image, to: dir.appendingPathComponent(name))
            actors.append(Actor(src: name, x: round4(x), y: round4(top), w: round4(w), h: round4(h), flip: flip))
            parts.append((image, CGRect(x: x, y: top, width: w, height: h), flip))
        }

        // Side characters (critters with a kind: the witch, the troll, the Bremen musicians, …) cut out on their own,
        // for the README's cast picture; facing as on screen.
        var count: [String: Int] = [:]
        stage.content.enumerateChildNodes(withName: "//*") { node, _ in
            guard let critter = node as? Critter, !critter.kind.isEmpty, !critter.isHidden, critter.alpha > 0.05,
                  critter.parent != nil, let image = renderLarge(critter, in: view) else { return }
            let n = count[critter.kind, default: 0]
            count[critter.kind] = n + 1
            let flip = stage.convert(CGPoint(x: 1, y: 0), from: critter).x < stage.convert(.zero, from: critter).x
            write(flip ? mirrored(image) : image, to: dir.appendingPathComponent("char-\(critter.kind)-\(n).png"))
        }

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try? encoder.encode(Layout(bg: "bg.jpg", crew: actors)).write(to: dir.appendingPathComponent("scene.json"))
        if let check = recompose(bg, parts) { write(check, to: dir.appendingPathComponent("check.png")) }
        write(ComicArt.image(ComicArt.curtainSize, scale: resolution, ComicArt.drawCurtain), to: dir.appendingPathComponent("curtain.png"))
        write(ComicArt.image(ComicArt.valanceSize, scale: resolution, ComicArt.drawValance), to: dir.appendingPathComponent("valance.png"))
        NSLog("DJ Animator export: %d crew to %@", actors.count, dir.path)
    }

    private static func render(_ node: SKNode, in view: SKView) -> CGImage? {
        view.texture(from: node)?.cgImage()
    }

    /// A node on its own at `resolution`× its size on screen (scaled up for the render, so its shapes stay sharp).
    private static func renderLarge(_ node: SKNode, in view: SKView) -> CGImage? {
        let (sx, sy) = (node.xScale, node.yScale)
        node.xScale = sx * resolution; node.yScale = sy * resolution
        defer { node.xScale = sx; node.yScale = sy }
        return render(node, in: view)
    }

    private static func globalZ(_ node: SKNode) -> CGFloat {
        var z: CGFloat = 0
        var n: SKNode? = node
        while let current = n { z += current.zPosition; n = current.parent }
        return z
    }

    private static func round4(_ v: CGFloat) -> Double { (Double(v) * 10000).rounded() / 10000 }

    /// The set with every cut-out drawn back in at its spot (to check the layout against `full.png`).
    private static func recompose(_ bg: CGImage, _ parts: [(CGImage, CGRect, Bool)]) -> CGImage? {
        let w = bg.width, h = bg.height
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        ctx.draw(bg, in: CGRect(x: 0, y: 0, width: w, height: h))
        for (image, r, flip) in parts {
            let rect = CGRect(x: r.minX * CGFloat(w), y: (1 - r.maxY) * CGFloat(h), width: r.width * CGFloat(w), height: r.height * CGFloat(h))
            ctx.saveGState()
            if flip { ctx.translateBy(x: rect.midX * 2, y: 0); ctx.scaleBy(x: -1, y: 1) }
            ctx.draw(image, in: rect)
            ctx.restoreGState()
        }
        return ctx.makeImage()
    }

    private static func mirrored(_ image: CGImage) -> CGImage {
        guard let ctx = CGContext(data: nil, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return image }
        ctx.translateBy(x: CGFloat(image.width), y: 0)
        ctx.scaleBy(x: -1, y: 1)
        ctx.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        return ctx.makeImage() ?? image
    }

    private static func write(_ image: CGImage, to url: URL) {
        try? NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])?.write(to: url)
    }
}
