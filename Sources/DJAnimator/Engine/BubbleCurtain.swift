import DJAnimatorCore
import SpriteKit

/// The Tiefsee act's scene change: a mass of bubbles wells up from below until it covers the whole picture,
/// the set changes behind it (`onCovered`), and the bubbles keep rising out through the top.
/// The mass is one big picture (cheap to move); only a few dozen bubbles in front of it move by themselves,
/// rising at their own speed and swaying from left to right.
/// Runs on its own clock (`step`), so a slow frame can't make the bubbles jump.
final class BubbleCurtain: SKNode {
    private struct Bubble {
        let node: SKSpriteNode
        let home: CGPoint
        /// How far it climbs past the mass during the whole ride.
        let climb: CGFloat
        let sway: CGFloat, pace: CGFloat, phase: CGFloat, size: CGFloat
    }

    private let mass: SKSpriteNode
    private var bubbles: [Bubble] = []
    private let duration: CGFloat
    private var time: CGFloat = 0
    private var onCovered: (() -> Void)?
    /// How far the middle of the mass starts below (and ends above) the middle of the screen.
    private let reach: CGFloat
    private(set) var frames = 0, worst: CGFloat = 0

    /// 1: bubbles rising (Tiefsee); -1: a snowstorm falling from the top (Ski).
    private let way: CGFloat
    private let snow: Bool

    init(size: CGSize, duration: TimeInterval, snow: Bool = false, onCovered: @escaping () -> Void) {
        self.duration = CGFloat(duration)
        self.onCovered = onCovered
        self.snow = snow
        way = snow ? -1 : 1
        let picture = ComicArt.bubbleMassSize
        mass = SKSpriteNode(texture: snow ? ComicArt.snowMass() : ComicArt.bubbleMass(), size: picture)
        reach = (size.height + picture.height) / 2
        super.init()
        addChild(mass)
        for i in 0..<42 {
            let d = CGFloat.random(in: 50...210), clear = i % 4 == 0
            let tex = snow ? (clear ? ComicArt.curtainFlake(i) : ComicArt.curtainSnowball(i)) : (clear ? ComicArt.airBubble() : ComicArt.curtainBubble(i))
            let s = SKSpriteNode(texture: tex, size: CGSize(width: d, height: d))
            s.zPosition = 1 + CGFloat(i) * 0.01
            addChild(s)
            bubbles.append(Bubble(node: s, home: CGPoint(x: .random(in: -size.width / 2...size.width / 2), y: .random(in: -0.42...0.42) * picture.height),
                                  climb: .random(in: 150...650), sway: .random(in: 35...110), pace: .random(in: 1.6...3.2), phase: .random(in: 0...6.28), size: d))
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

    private func place() {
        // Rises evenly, a little slower while it covers everything.
        let k = 2 * min(1, time / duration) - 1
        let y = way * reach * (0.8 * k + 0.2 * k * k * k)
        mass.position = CGPoint(x: 16 * sin(time * 2.2), y: y)
        for b in bubbles {
            let a = time * b.pace + b.phase
            b.node.position = CGPoint(x: b.home.x + b.sway * sin(a), y: y + b.home.y + way * b.climb * k)
            if snow { b.node.zRotation = a * 0.4 }
            let squash = 0.05 * sin(a * 2)
            b.node.size = CGSize(width: b.size * (1 + squash), height: b.size * (1 - squash))
        }
    }
}

extension ComicArt {
    static let bubbleMassSize = CGSize(width: 2080, height: 3100)
    /// The whole bubble mass in one picture: closed in the middle (taller than the screen), loosening into
    /// single bubbles toward the top and bottom.
    static func bubbleMass() -> SKTexture { curtainMass(snow: false) }
    /// The Ski act's snowstorm: the same kind of mass, made of snowballs and big flakes.
    static func snowMass() -> SKTexture { curtainMass(snow: true) }

    private static func curtainMass(snow: Bool) -> SKTexture {
        texture(snow ? "ski-snow-mass" : "sea-bubble-mass", bubbleMassSize, scale: 1.25) { c in
            var rng = SplitMix64(seed: 5)
            func rnd(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * CGFloat(rng.nextDouble()) }
            let solid = (0..<4).map { (snow ? curtainSnowball($0) : curtainBubble($0)).cgImage() }
            let flakes = (0..<3).map { (snow ? curtainFlake($0) : airBubble()).cgImage() }
            func draw(_ x: CGFloat, _ y: CGFloat, _ d: CGFloat, _ image: CGImage) {
                c.draw(image, in: CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d))
            }
            let w = bubbleMassSize.width, mid = bubbleMassSize.height / 2, half: CGFloat = 830, fringe = mid - half - 110
            func loose(_ side: CGFloat) {
                for i in 0..<80 {
                    let u = pow(rnd(0, 1), 1.5), d = (235 - 185 * u) * rnd(0.6, 1.1)
                    draw(rnd(0, w), mid + side * (half - 40 + u * fringe), d, u > 0.45 && i % 2 == 0 ? flakes[i % 3] : solid[i % 4])
                }
            }
            loose(1)
            // Behind the closed part, so there can't be a gap.
            c.setFillColor(snow ? Sea.rgb(0xDDEBF7).cgColor : Sea.rgb(0x2C9FD0).cgColor)
            c.fill(CGRect(x: 0, y: mid - half + 95, width: w, height: 2 * half - 190))
            // A honeycomb of overlapping bubbles, lower rows in front.
            let gap: CGFloat = 148
            for r in 0...Int(2 * half / (gap * 0.8)) {
                for k in 0...Int(w / gap) + 1 {
                    draw((CGFloat(k) + (r % 2 == 0 ? 0 : 0.5)) * gap + rnd(-22, 22), mid + half - CGFloat(r) * gap * 0.8 + rnd(-22, 22), rnd(205, 300),
                         solid[Int(rnd(0, 3.99))])
                }
            }
            loose(-1)
        }
    }

    /// Hands every finished texture to the graphics card, so its first appearance doesn't cost a frame.
    static func uploadAll() { SKTexture.preload(allTextures) {} }
}
