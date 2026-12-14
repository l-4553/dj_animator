import DJAnimatorCore
import SpriteKit

/// Something that hides the set while it changes and runs on its own clock (the bubble/snow mass, the psy iris).
protocol SetCurtain: SKNode {
    func step(dt: CGFloat)
    var frames: Int { get }
    var worst: CGFloat { get }
}

extension BubbleCurtain: SetCurtain {}

/// The Goa act's scene change: a kaleidoscope of a fractal bursts open from the middle until it fills the whole
/// picture, with mushrooms and string-art mandalas whirling around in it. The set changes behind it
/// (`onCovered`), then a hole opens in the middle and the whole trip rushes out past the edges like a tunnel.
final class PsyCurtain: SKNode, SetCurtain {
    private struct Thing {
        let node: SKSpriteNode
        let angle: CGFloat, orbit: CGFloat, spin: CGFloat, reach: CGFloat, size: CGFloat, phase: CGFloat
    }

    private let trip: SKSpriteNode
    private let shader: SKShader
    private var things: [Thing] = []
    private let duration: CGFloat
    private let height: CGFloat
    private var time: CGFloat = 0
    private var onCovered: (() -> Void)?
    private(set) var frames = 0, worst: CGFloat = 0
    /// How far (in screen heights from the middle) the iris has to open to clear the corners, wobble included.
    private static let full: CGFloat = 1.2

    init(size: CGSize, duration: TimeInterval, onCovered: @escaping () -> Void) {
        self.duration = CGFloat(duration)
        self.onCovered = onCovered
        height = size.height
        shader = Shaders.psyTrip(aspect: Float(size.width / size.height))
        trip = SKSpriteNode(color: .white, size: size)
        trip.shader = shader
        super.init()
        addChild(trip)
        for i in 0..<26 {
            let mandala = i % 3 == 2
            let d = mandala ? CGFloat.random(in: 150...260) : CGFloat.random(in: 110...230)
            let tex = mandala ? ComicArt.goaMandala(i) : ComicArt.psyMushroom(i + i / 3)
            let s = SKSpriteNode(texture: tex, size: mandala ? CGSize(width: d, height: d) : CGSize(width: d, height: d * ComicArt.psyMushroomSize.height / ComicArt.psyMushroomSize.width))
            if mandala { s.blendMode = .add }
            s.zPosition = 1 + CGFloat(i) * 0.01
            addChild(s)
            things.append(Thing(node: s, angle: CGFloat(i) / 26 * 2 * .pi + .random(in: -0.15...0.15), orbit: .random(in: 0.5...1.3) * (i % 2 == 0 ? 1 : -1),
                                spin: .random(in: 1.5...4) * (i % 2 == 0 ? -1 : 1), reach: .random(in: 0.2...1), size: d, phase: .random(in: 0...6.28)))
        }
        place()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func step(dt: CGFloat) {
        frames += 1
        worst = max(worst, dt)
        time += min(dt, 1 / 30)
        place()
        if time >= duration * 0.5, let swap = onCovered {
            onCovered = nil
            swap()
        }
        if time >= duration { removeFromParent() }
    }

    private static func ease(_ u: CGFloat) -> CGFloat {
        let v = min(1, max(0, u))
        return v * v * (3 - 2 * v)
    }

    private func place() {
        let t = time / duration
        // Bursts open in the first part, holds a breath while the set changes, then the tunnel opens.
        let radius = Self.full * Self.ease(t / 0.44)
        let hole = Self.full * Self.ease((t - 0.56) / 0.44)
        shader.uniformNamed("u_clock")?.floatValue = Float(time)
        shader.uniformNamed("u_radius")?.floatValue = Float(radius)
        shader.uniformNamed("u_hole")?.floatValue = Float(hole)
        for th in things {
            let r = (hole + th.reach * (radius - hole)) * height * 0.92
            let a = th.angle + th.orbit * time
            th.node.position = CGPoint(x: cos(a) * r, y: sin(a) * r)
            th.node.zRotation = th.spin * time * 0.5 + th.phase
            // Small in the middle, full size further out; a little throb.
            let grow = min(1, r / (height * 0.35)) * (1 + 0.08 * sin(time * 9 + th.phase))
            th.node.setScale(max(0.05, grow))
            th.node.alpha = radius > 0.02 ? 1 : 0
        }
    }
}

extension Shaders {
    /// A turning ten-fold kaleidoscope of a folding fractal in rainbow neon with dark bands, shown only between
    /// `u_hole` and `u_radius` (in screen heights from the middle), both edges wobbly and inked.
    static func psyTrip(aspect: Float) -> SKShader {
        let s = SKShader(source: """
        vec3 pal(float t) { return 0.5 + 0.5 * cos(6.28318 * (t + vec3(0.0, 0.33, 0.67))); }
        void main() {
            vec2 uv = (v_tex_coord - 0.5) * vec2(u_aspect, 1.0);
            float r = length(uv);
            float a0 = atan(uv.y, uv.x);
            float wob = 0.035 * sin(a0 * 7.0 + u_clock * 6.0) + 0.02 * sin(a0 * 13.0 - u_clock * 4.0);
            float outer = u_radius + wob;
            float inner = u_hole + wob;
            float cover = smoothstep(outer + 0.004, outer - 0.004, r) * smoothstep(inner - 0.004, inner + 0.004, r);
            float rim = max((1.0 - smoothstep(0.008, 0.02, abs(r - outer))) * step(0.001, u_radius),
                            (1.0 - smoothstep(0.008, 0.02, abs(r - inner))) * step(0.001, u_hole));
            float alpha = max(cover, rim);
            float seg = 6.28318 / 10.0;
            float a = mod(a0 + u_clock * 0.5, seg);
            a = abs(a - seg * 0.5);
            vec2 p = vec2(cos(a), sin(a)) * r * (1.7 + 0.35 * sin(u_clock * 0.8));
            p.x += 0.12 * sin(u_clock * 0.35);
            float acc = 0.0;
            float glow = 0.0;
            for (int i = 0; i < 7; i++) {
                p = abs(p) / max(dot(p, p), 0.001) - vec2(0.8 + 0.07 * sin(u_clock * 0.45), 0.5);
                float l = length(p);
                acc += exp(-l * 2.5);
                glow = max(glow, 1.0 / (1.0 + 6.0 * l * l));
            }
            vec3 col = pal(acc * 0.4 + r * 0.9 - u_clock * 0.4);
            float band = smoothstep(0.3, 0.45, fract(acc * 1.3 - u_clock * 0.6));
            col *= 0.3 + 0.8 * band;
            col = mix(col, vec3(1.0), smoothstep(0.7, 1.0, glow) * 0.45);
            col = mix(col, vec3(0.06, 0.0, 0.1), rim);
            gl_FragColor = alpha < 0.002 ? vec4(0.0) : vec4(col * alpha, alpha);
        }
        """)
        s.uniforms = [
            SKUniform(name: "u_aspect", float: aspect),
            SKUniform(name: "u_clock", float: 0),
            SKUniform(name: "u_radius", float: 0),
            SKUniform(name: "u_hole", float: 0),
        ]
        return s
    }
}

extension ComicArt {
    static let psyMushroomSize = CGSize(width: 260, height: 300)

    /// A magic mushroom for the psy curtain: an inked dome cap (0 red with white spots, 1 magenta with neon rings,
    /// 2 cyan with a yellow spiral) on a pale stem with a grinning face.
    static func psyMushroom(_ kind: Int) -> SKTexture {
        texture("psy-mushroom-\(kind % 3)", psyMushroomSize, scale: 1) { c in
            let k = kind % 3
            let stem = CGPath(roundedRect: CGRect(x: 86, y: 12, width: 88, height: 150), cornerWidth: 34, cornerHeight: 34, transform: nil)
            inked(c, stem, NSColor(srgbRed: 0.98, green: 0.93, blue: 0.8, alpha: 1), line: 6)
            // Face: big happy eyes and a grin.
            for x in [112.0, 148.0] as [CGFloat] {
                c.setFillColor(NSColor.black.cgColor); c.fillEllipse(in: CGRect(x: x - 9, y: 88, width: 18, height: 24))
                c.setFillColor(NSColor.white.cgColor); c.fillEllipse(in: CGRect(x: x - 4, y: 100, width: 7, height: 8))
            }
            c.move(to: CGPoint(x: 110, y: 66)); c.addQuadCurve(to: CGPoint(x: 150, y: 66), control: CGPoint(x: 130, y: 40))
            c.setStrokeColor(NSColor.black.cgColor); c.setLineWidth(5); c.setLineCap(.round); c.strokePath()
            let cap = CGMutablePath()
            cap.move(to: CGPoint(x: 12, y: 150))
            cap.addCurve(to: CGPoint(x: 130, y: 292), control1: CGPoint(x: 10, y: 250), control2: CGPoint(x: 60, y: 292))
            cap.addCurve(to: CGPoint(x: 248, y: 150), control1: CGPoint(x: 200, y: 292), control2: CGPoint(x: 250, y: 250))
            cap.addQuadCurve(to: CGPoint(x: 12, y: 150), control: CGPoint(x: 130, y: 118))
            let base = [Goa.rgb(0xE02424), Goa.rgb(0xFF3CF0), Goa.rgb(0x00C8F0)][k]
            inked(c, cap, base, line: 7)
            c.saveGState(); c.addPath(cap); c.clip()
            switch k {
            case 0:
                for (x, y, r) in [(60.0, 200.0, 20.0), (120, 250, 24), (185, 215, 22), (100, 170, 14), (215, 170, 13), (160, 160, 12)] as [(CGFloat, CGFloat, CGFloat)] {
                    inked(c, ellipse(x, y, r, r * 0.85), .white, line: 3)
                }
            case 1:
                for (i, r) in stride(from: CGFloat(150), to: 10, by: -26).enumerated() {
                    c.setStrokeColor(Goa.neon[(i + 1) % 6].cgColor); c.setLineWidth(11)
                    c.strokeEllipse(in: CGRect(x: 130 - r, y: 130 - r * 0.9, width: 2 * r, height: 1.8 * r))
                }
            default:
                let sp = CGMutablePath()
                for i in 0...120 {
                    let a = CGFloat(i) / 120 * 4.5 * .pi, r = 6 + CGFloat(i) * 1.15
                    let p = CGPoint(x: 130 + cos(a) * r, y: 200 + sin(a) * r * 0.7)
                    if i == 0 { sp.move(to: p) } else { sp.addLine(to: p) }
                }
                c.addPath(sp); c.setStrokeColor(Goa.rgb(0xFFF01F).cgColor); c.setLineWidth(12); c.setLineCap(.round); c.strokePath()
            }
            // A shine across the top.
            c.setFillColor(NSColor(white: 1, alpha: 0.35).cgColor)
            c.addPath(ellipse(85, 255, 34, 14)); c.fillPath()
            c.restoreGState()
            c.addPath(cap); c.setStrokeColor(NSColor.black.cgColor); c.setLineWidth(7); c.strokePath()
        }
    }

    /// Draws the psy curtain's pictures ahead of the show.
    static func psyWarmUp() {
        for i in 0..<3 { _ = psyMushroom(i) }
        for i in 0..<4 { _ = goaMandala(i) }
    }
}

extension ComicArt {
    /// A short fade to solid black at all four edges of the picture, like the rim of a fisheye lens without the warp:
    /// clear over almost the whole picture, then a narrow smooth falloff to 100 % black right at the border, a bit
    /// wider and rounder in the corners (a rounded rectangle). Computed per pixel, so it stays crisp at any size.
    /// `u_size` is the sprite's size and `u_view` the visible picture's size (both in points, the sprite a little
    /// larger so it covers the frame without a gap); `u_band` is the fade's width and `u_radius` the corner radius.
    static func edgeFade() -> SKShader {
        let s = SKShader(source: """
        void main() {
            vec2 p = (v_tex_coord - 0.5) * u_size;
            vec2 q = abs(p) - (u_view * 0.5 - vec2(u_radius));
            float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - u_radius;
            float a = smoothstep(-u_band, 0.0, d);
            a = a * a * (3.0 - 2.0 * a);
            gl_FragColor = vec4(0.0, 0.0, 0.0, a * v_color_mix.a);
        }
        """)
        s.uniforms = [
            SKUniform(name: "u_size", vectorFloat2: SIMD2(1920, 1080)),
            SKUniform(name: "u_view", vectorFloat2: SIMD2(1920, 1080)),
            SKUniform(name: "u_band", float: 54),
            SKUniform(name: "u_radius", float: 162),
        ]
        return s
    }
}
