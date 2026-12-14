import AppKit
import Metal
import SpriteKit

/// Debug: `DJANIMATOR_RECORD=/dir` (with `DJANIMATOR_ACT`, `DJANIMATOR_SCENE` and `DJANIMATOR_DEMO=1`) records the
/// running scene for the landing page, then quits. After `DJANIMATOR_RECORD_AFTER` seconds it captures
/// `DJANIMATOR_RECORD_SECONDS` (default: `DJANIMATOR_RECORD_BEATS`, 16, a seamless loop) at `DJANIMATOR_RECORD_FPS`,
/// rendered offscreen in real time (see `Stage.RecordClock`):
/// - `scene.raw`: the whole output frame, raw 1920×1080 BGRA frames one after another,
/// - `dancer-K/NNNN.png`: the `DJANIMATOR_RECORD_DANCERS` biggest crew members (or one per move in
///   `DJANIMATOR_RECORD_MOVES`, e.g. `salto,robot`, each locked into that move; `DJANIMATOR_RECORD_SCENE=0` skips the frame), each cut out on its own at `DJANIMATOR_RECORD_ZOOM`× (2) on
///   a transparent canvas that stays put (they dance on the spot, feet on the same line in every frame).
/// `scripts/record-web.sh` turns these into the page's videos and animated WebPs.
@MainActor
enum Recorder {
    private struct Shot { let image: CGImage; let x: CGFloat; let y: CGFloat }

    static func run(stage: Stage, view: SKView, to dir: URL, after: TimeInterval, seconds: TimeInterval, fps: Double,
                    dancers: Int, moves: [PirateNode.Move] = [], scene: Bool = true, beats: Double = 16, zoom: CGFloat = 2) {
        DispatchQueue.main.asyncAfter(deadline: .now() + after) {
            let fm = FileManager.default
            try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
            // The biggest crew members on screen (the ones in front), left to right.
            let chosen = stage.pirates
                .filter { $0.parent != nil && !$0.isHidden && $0.alpha > 0.5 && (moves.isEmpty || ($0.item != .instrument && !$0.isBusy && $0.pose == .dance)) }
                .sorted { screenHeight($0, in: stage) > screenHeight($1, in: stage) }
                .prefix(moves.isEmpty ? dancers : moves.count)
            let crew = Array(chosen)
            // Each one dances the move it was given, on the spot.
            for (p, m) in zip(crew, moves) {
                p.walkTarget = nil
                p.pose = .dance
                p.lockedMove = m
            }
            var shots = Array(repeating: [Shot](), count: crew.count)
            let io = DispatchQueue(label: "recorder.io")
            // From here on the recorder runs the show itself with SpriteKit's offscreen renderer, one driver for
            // everything (the window lets go of the stage). Frames are stepped exactly 1/fps apart, starting on a
            // bar, and never ahead of real time: the whole frame is written raw, fast enough to keep up, so the
            // show runs just as it does live. (Cutting out dancers is slower: they fall behind real time, which
            // only stretches the recording, not the steps.) The music stays as it was, a kick on every beat.
            let music = stage.music
            let now = CACurrentMediaTime()
            let pos = music.beatPosition(at: now)
            let startBeat = (pos / 4).rounded(.up) * 4
            let start = now + (startBeat - pos) * 60 / music.bpm
            let clock = Stage.RecordClock(music: music, time: now)
            stage.recordClock = clock
            view.presentScene(nil)
            view.window?.orderOut(nil)
            stage.isPaused = false
            guard let frames = FrameRenderer(scene: stage, size: CGSize(width: 1920, height: 1080)) else { NSApp.terminate(nil); return }
            let raw = dir.appendingPathComponent("scene.raw")
            FileManager.default.createFile(atPath: raw.path, contents: nil)
            guard let out = try? FileHandle(forWritingTo: raw) else { NSApp.terminate(nil); return }
            let step = 1 / fps
            let total = seconds > 0 ? Int((seconds * fps).rounded()) : Int((beats * 60 / music.bpm * fps).rounded())
            var n = 0
            var maxLag = 0.0
            Timer.scheduledTimer(withTimeInterval: 1 / 240, repeats: true) { timer in
                MainActor.assumeIsolated {
                    let real = CACurrentMediaTime()
                    guard n < total else {
                        timer.invalidate()
                        io.sync { try? out.close() }
                        finish(shots: shots, dir: dir, io: io, bpm: music.bpm, fps: fps, lag: maxLag)
                        return
                    }
                    if n == 0 && real < start {
                        // Before the first bar: run along live until it starts.
                        clock.time = real
                        frames.update(at: real)
                        return
                    }
                    let t = start + Double(n) * step
                    guard t <= real else { return }
                    maxLag = max(maxLag, real - t)
                    clock.time = t
                    frames.update(at: t)
                    if scene, let bytes = frames.renderBytes() {
                        io.async { try? out.write(contentsOf: bytes) }
                    }
                    for (k, p) in crew.enumerated() {
                        if let shot = shoot(p, in: view, stage: stage, zoom: zoom) { shots[k].append(shot) }
                    }
                    n += 1
                }
            }
        }
    }

    private static func screenHeight(_ node: SKNode, in stage: Stage) -> CGFloat {
        guard let parent = node.parent else { return 0 }
        let f = node.calculateAccumulatedFrame()
        return abs(stage.convert(CGPoint(x: 0, y: f.maxY), from: parent).y - stage.convert(CGPoint(x: 0, y: f.minY), from: parent).y)
    }

    /// One crew member at `zoom`× its own size, with where its frame sits relative to its feet (its position).
    private static func shoot(_ p: SKNode, in view: SKView, stage: Stage, zoom k: CGFloat) -> Shot? {
        let (sx, sy) = (p.xScale, p.yScale)
        p.xScale = sx * k; p.yScale = sy * k
        defer { p.xScale = sx; p.yScale = sy }
        guard let image = view.texture(from: p)?.cgImage() else { return nil }
        let f = p.calculateAccumulatedFrame()
        var x = f.minX - p.position.x, y = f.minY - p.position.y
        // Pixels per point of the rendered texture.
        let ppp = CGFloat(image.width) / max(1, f.width)
        x *= ppp; y *= ppp
        // Mirrored on screen (by itself or a parent): mirror the cut-out around its feet too.
        if let parent = p.parent {
            let a = stage.convert(.zero, from: parent), b = stage.convert(CGPoint(x: 1, y: 0), from: parent)
            if b.x < a.x { return Shot(image: mirrored(image), x: -x - CGFloat(image.width), y: y) }
        }
        return Shot(image: image, x: x, y: y)
    }

    /// Every dancer's frames on one fixed canvas (the union of all its frames), then quit.
    private static func finish(shots: [[Shot]], dir: URL, io: DispatchQueue, bpm: Double, fps: Double, lag: Double) {
        for (k, frames) in shots.enumerated() where !frames.isEmpty {
            let minX = frames.map(\.x).min()!, minY = frames.map(\.y).min()!
            let maxX = frames.map { $0.x + CGFloat($0.image.width) }.max()!
            let maxY = frames.map { $0.y + CGFloat($0.image.height) }.max()!
            let pad: CGFloat = 4
            let w = Int((maxX - minX + 2 * pad).rounded(.up)), h = Int((maxY - minY + 2 * pad).rounded(.up))
            let folder = dir.appendingPathComponent("dancer-\(k)")
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            for (i, s) in frames.enumerated() {
                guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                          space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { continue }
                ctx.draw(s.image, in: CGRect(x: s.x - minX + pad, y: s.y - minY + pad, width: CGFloat(s.image.width), height: CGFloat(s.image.height)))
                if let out = ctx.makeImage() {
                    let url = folder.appendingPathComponent(String(format: "%04d.png", i))
                    io.async { write(out, to: url) }
                }
            }
        }
        try? String(format: "{\"fps\": %g, \"bpm\": %.2f, \"maxLag\": %.3f}\n", fps, bpm, lag).write(to: dir.appendingPathComponent("info.json"), atomically: true, encoding: .utf8)
        io.async { DispatchQueue.main.async { NSApp.terminate(nil) } }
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

/// Draws a scene offscreen with SpriteKit's renderer, on a clock of our own.
@MainActor
private final class FrameRenderer {
    private let renderer: SKRenderer
    private let queue: MTLCommandQueue
    private let texture: MTLTexture
    private let size: CGSize

    init?(scene: SKScene, size: CGSize) {
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue() else { return nil }
        let desc = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: Int(size.width), height: Int(size.height), mipmapped: false)
        desc.usage = [.renderTarget, .shaderRead]
        desc.storageMode = .shared
        guard let texture = device.makeTexture(descriptor: desc) else { return nil }
        renderer = SKRenderer(device: device)
        renderer.scene = scene
        self.queue = queue
        self.texture = texture
        self.size = size
    }

    func update(at time: TimeInterval) { renderer.update(atTime: time) }

    /// The frame as raw BGRA bytes, top row first.
    func renderBytes() -> Data? {
        guard draw() else { return nil }
        let w = texture.width, h = texture.height, row = w * 4
        var data = Data(count: row * h)
        data.withUnsafeMutableBytes { texture.getBytes($0.baseAddress!, bytesPerRow: row, from: MTLRegionMake2D(0, 0, w, h), mipmapLevel: 0) }
        return data
    }

    private func draw() -> Bool {
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        pass.colorAttachments[0].storeAction = .store
        guard let buffer = queue.makeCommandBuffer() else { return false }
        // The viewport is in points: on a Retina screen SpriteKit draws it at twice that in pixels.
        let scale = NSScreen.main?.backingScaleFactor ?? 1
        renderer.render(withViewport: CGRect(x: 0, y: 0, width: size.width / scale, height: size.height / scale),
                        commandBuffer: buffer, renderPassDescriptor: pass)
        buffer.commit()
        buffer.waitUntilCompleted()
        return true
    }
}
