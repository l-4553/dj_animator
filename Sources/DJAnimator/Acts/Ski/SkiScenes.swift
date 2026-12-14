import DJAnimatorCore
import SpriteKit

/// What every Axamer Lizum set shares: skiers and snowboarders (all with crew faces) riding through and
/// throwing tricks off every bump, folk in beanies and helmets, snow falling, snowflakes on the drop.
class SkiScene: ForestScene {
    override var gloom: CGFloat { 0.04 }
    override var butterflies: Bool { false }
    override var folkHat: Int? { [6, 7, 14, 22].randomElement() }
    override var dropRain: [(SKTexture, CGSize)] { [(ComicArt.snowflake(), ComicArt.snowflakeSize)] }
    override var burstWords: [String] { ["PULVERSCHNEE!", "SALTO!", "AUF DIE BRETTER!", "APRÈS-SKI!", "LIZUM LIEBE!"] }
    /// How many riders are on the run at once, at most.
    var riders: Int { 6 }
    private var onRun = 0

    static let tricks = ["SALTO!", "BACKFLIP!", "360!", "DOPPELSALTO!", "GRAB!", "YEEHAA!", "1080!"]

    func snowfall(_ count: Int = 14) { snow(count, z: 290) }

    /// Packed snow instead of the forest meadow.
    func snowGround(_ kind: Int) {
        prop("ski-floor-\(kind)", ComicArt.snowFloor(kind), size: ComicArt.snowFloorSize, at: CGPoint(x: 960, y: -80), scale: 1, grounded: false, z: groundZ)
    }

    /// A skier or snowboarder rides `path`; at the points in `jumps` they take off and throw a trick, landing
    /// on the next point. `size` scales them (smaller further up the mountain).
    func ride(_ path: [CGPoint], jumps: Set<Int> = [], size: ClosedRange<CGFloat>, z: CGFloat, speed: CGFloat = 620) {
        guard onRun < riders, path.count > 1 else { return }
        onRun += 1
        let board = Bool.random()
        let r = Critters.treeFolk(scale: size.lowerBound, hat: folkHat)
        r.mode = 9
        r.depth = .none
        let gear = SKSpriteNode(texture: ComicArt.skis(board: board, .random(in: 0..<4)), size: ComicArt.skisSize)
        gear.position = CGPoint(x: 0, y: -10)
        gear.zPosition = 1.5
        r.addChild(gear)
        r.position = path[0]
        r.zPosition = z
        fx.addChild(r)
        var steps: [SKAction] = []
        for i in 0..<(path.count - 1) {
            let a = path[i], b = path[i + 1], dir: CGFloat = b.x >= a.x ? 1 : -1
            let u0 = CGFloat(i) / CGFloat(path.count - 1), u1 = CGFloat(i + 1) / CGFloat(path.count - 1)
            let s0 = size.lowerBound + (size.upperBound - size.lowerBound) * u0, s1 = size.lowerBound + (size.upperBound - size.lowerBound) * u1
            let dist = hypot(b.x - a.x, b.y - a.y), t = TimeInterval(dist / speed)
            let tilt = atan2(b.y - a.y, abs(b.x - a.x)) * 0.8
            if jumps.contains(i) {
                let trick = Self.tricks.randomElement()!, h = 220 + dist * 0.25, jt = max(0.9, t * 1.4)
                let spins: CGFloat = trick == "DOPPELSALTO!" ? 2 : (trick == "SALTO!" || trick == "BACKFLIP!" ? 1 : 0)
                let back: CGFloat = trick == "BACKFLIP!" ? 1 : -1
                let turn = trick == "360!" || trick == "1080!" ? (trick == "1080!" ? 3 : 1) : 0
                steps.append(SKAction.run { [weak self, weak r] in
                    guard let self, let r else { return }
                    // Stays in the crouch so the skis stay under the feet; the word pops below the banners.
                    self.pop(trick, at: CGPoint(x: (a.x + b.x) / 2, y: min(620, max(a.y, b.y) + h + 90)), in: self.fx, scale: 0.5, color: .systemYellow)
                })
                steps.append(SKAction.customAction(withDuration: jt) { n, e in
                    let u = e / CGFloat(jt), s = s0 + (s1 - s0) * u
                    n.position = CGPoint(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u + h * sin(u * .pi))
                    n.zRotation = back * dir * spins * 2 * .pi * u
                    let face = turn > 0 ? cos(u * CGFloat(turn) * 2 * .pi) : 1
                    n.xScale = s * dir * (abs(face) < 0.15 ? 0.15 * (face < 0 ? -1 : 1) : face)
                    n.yScale = s
                })
                steps.append(SKAction.run { [weak self, weak r] in
                    guard let self, let r else { return }
                    r.mode = 9
                    r.zRotation = 0
                    self.puff(at: b, in: self.fx, scale: 0.6)
                })
            } else {
                steps.append(SKAction.run { [weak r] in r?.zRotation = (b.y < a.y ? -abs(tilt) : abs(tilt)) * dir })
                steps.append(SKAction.customAction(withDuration: t) { n, e in
                    let u = e / CGFloat(t), s = s0 + (s1 - s0) * u
                    n.position = CGPoint(x: a.x + (b.x - a.x) * u, y: a.y + (b.y - a.y) * u)
                    n.xScale = s * dir
                    n.yScale = s
                })
            }
        }
        steps.append(SKAction.run { [weak self] in self?.onRun -= 1 })
        steps.append(SKAction.removeFromParent())
        r.run(SKAction.sequence(steps))
    }
}

// MARK: - Hoadl summit

/// The top of the Lizum at 2340 m: the Hoadl-Haus with its sun terrace, the summit cross, the Kalkkögel
/// behind, and the Olympia-Express pulling in. Skiers push off from the terrace and race down both sides.
final class HoadlScene: SkiScene {
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 1300, y: 520), zoom: 1.6), Shot(center: CGPoint(x: 420, y: 520), zoom: 1.8), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private var car: SKSpriteNode?
    private let track = (from: CGPoint(x: -300, y: 120), to: CGPoint(x: 760, y: 470))

    override func buildSet() {
        sky("hoadl", top: .rgb(0.2, 0.5, 0.95), bottom: .rgb(0.75, 0.9, 1), dot: .rgb(0.55, 0.78, 1))
        sun(at: CGPoint(x: 1650, y: 940), scale: 0.6, dip: 0)
        clouds(3, minY: 860, maxY: 1000)
        prop("kalk", ComicArt.kalkkoegel(0), size: ComicArt.kalkSize, at: CGPoint(x: 960, y: 230), scale: 1, grounded: false, z: -60)
        snowGround(0)
        let rails = claim("track") { () -> SKShapeNode in
            let p = CGMutablePath()
            p.move(to: track.from); p.addLine(to: track.to)
            let s = SKShapeNode(path: p)
            s.strokeColor = NSColor(white: 0.25, alpha: 1)
            s.lineWidth = 10
            return s
        }
        rails.zPosition = -41
        // Where the track leaves the snow it runs on trestles down into it (their feet hide in the snow),
        // and it ends in a buffer stop, so the car never stands on a line ending in mid-air.
        let trestles = claim("track-trestles") { [track] () -> SKShapeNode in
            let p = CGMutablePath()
            let dy = (track.to.y - track.from.y) / (track.to.x - track.from.x)
            for x in [CGFloat(470), 610, 745] {
                let y = track.from.y + (x - track.from.x) * dy
                p.addRect(CGRect(x: x - 9, y: 250, width: 18, height: y - 250))
                p.move(to: CGPoint(x: x - 9, y: y - 40)); p.addLine(to: CGPoint(x: x + 60, y: 250))
            }
            p.addRect(CGRect(x: track.to.x + 4, y: track.to.y - 30, width: 26, height: 60))
            let s = SKShapeNode(path: p)
            s.fillColor = NSColor(srgbRed: 0.45, green: 0.32, blue: 0.2, alpha: 1)
            s.strokeColor = .black
            s.lineWidth = 4
            return s
        }
        trestles.zPosition = -41.5
        car = claim("funicular") { () -> SKSpriteNode in
            let s = SKSpriteNode(texture: ComicArt.funicular(), size: ComicArt.funicularSize)
            s.anchorPoint = CGPoint(x: 0.5, y: 0.1)
            s.zRotation = 0.32
            return s
        }
        car?.position = track.to
        car?.zPosition = -40
        car?.setScale(0.7)
        prop("hut", ComicArt.hoadlHaus(), size: ComicArt.skiHutSize, at: CGPoint(x: 1320, y: 300), scale: 0.95, grounded: false, z: -38)
        deckFolk("terrace", at: [1110, 1230, 1400, 1520], y: 300 + (ComicArt.hutTerrace - 6) * 0.95, scale: 0.42, z: -37)
        prop("cross", ComicArt.summitCross(), size: ComicArt.crossSize, at: CGPoint(x: 1800, y: 320), scale: 0.9, grounded: false, z: -39)
        prop("snowman", ComicArt.snowman(), size: ComicArt.skiSnowmanSize, at: CGPoint(x: 120, y: 120), scale: 0.9)
        snowfall()
    }

    /// The car climbs up the track and its passengers ski off.
    private func arrive() {
        guard let car else { return }
        car.removeAllActions()
        car.position = track.from
        car.run(SKAction.sequence([SKAction.move(to: track.to, duration: 6), SKAction.run { [weak self] in
            guard let self else { return }
            self.pop("BERGFAHRT!", at: self.track.to + CGPoint(x: 0, y: 200), in: self.fx, scale: 0.55, color: .white)
            for k in 0..<3 {
                self.fx.run(SKAction.sequence([SKAction.wait(forDuration: Double(k) * 0.5), SKAction.run { [weak self] in self?.downLeft() }]))
            }
        }]))
    }

    private func downRight() {
        ride([CGPoint(x: 1550, y: 330), CGPoint(x: 1700, y: 250), CGPoint(x: 1850, y: 160), CGPoint(x: 2100, y: 60)], jumps: [1], size: 0.42...0.7, z: 30)
    }

    private func downLeft() {
        ride([CGPoint(x: 820, y: 360), CGPoint(x: 600, y: 280), CGPoint(x: 380, y: 200), CGPoint(x: 120, y: 120), CGPoint(x: -160, y: 40)], jumps: [1, 2], size: 0.42...0.75, z: 30)
    }

    override func happening(bar index: Int) {
        if index % 8 == 0 { arrive() }
        if Bool.random() { downRight() } else { downLeft() }
        snowfall(8)
    }

    override func onDrop() {
        for _ in 0..<3 { downRight(); downLeft() }
        pop("GIPFELSTURM!", at: CGPoint(x: 960, y: 820), in: fx, scale: 1.2, color: .cyan)
    }

    override func tick(dt: CGFloat) {
        super.tick(dt: dt)
        animateSun(dt: dt)
    }
}

// MARK: - Olympic downhill

/// The Olympic downhill of 1964 and 1976: a steep run across the whole picture, slalom gates, safety nets,
/// spectators cheering on the side and an endless stream of racers jumping the bumps.
final class DownhillScene: SkiScene {
    override var riders: Int { 9 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 500, y: 760), zoom: 1.7), Shot(center: CGPoint(x: 1400, y: 500), zoom: 1.6), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    /// The run's centre line, from the top left to the bottom right.
    private func line(_ u: CGFloat) -> CGPoint { CGPoint(x: -120 + 2160 * u, y: 1010 - 690 * u + 30 * sin(u * 9)) }

    override func buildSet() {
        sky("abfahrt", top: .rgb(0.25, 0.55, 0.95), bottom: .rgb(0.85, 0.93, 1), dot: .rgb(0.6, 0.8, 1))
        prop("kalk", ComicArt.kalkkoegel(0), size: ComicArt.kalkSize, at: CGPoint(x: 960, y: 420), scale: 1, grounded: false, z: -62)
        prop("slope", ComicArt.slope(), size: ComicArt.slopeSize, at: CGPoint(x: 960, y: 230), scale: 1, grounded: false, z: -45)
        snowGround(1)
        prop("start", ComicArt.skiBanner("OLYMPIA-ABFAHRT 1964 · 1976", color: 0xE2412F), size: ComicArt.skiBannerSize, at: CGPoint(x: 1450, y: 930), scale: 0.6, grounded: false, z: -44)
        // Snow under the run all the way down, so no sky shows below it
        let field = claim("abfahrt-field") { [self] () -> SKShapeNode in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -300, y: -300))
            for u in stride(from: CGFloat(-0.1), through: 1.15, by: 0.05) { p.addLine(to: line(u) + CGPoint(x: 0, y: -60)) }
            p.addLine(to: CGPoint(x: 2300, y: -300))
            p.closeSubpath()
            let s = SKShapeNode(path: p)
            s.fillColor = NSColor(srgbRed: 0.93, green: 0.96, blue: 1, alpha: 1)
            s.strokeColor = .clear
            return s
        }
        field.zPosition = -61
        for (i, u) in [CGFloat(0.22), 0.36, 0.5, 0.64, 0.78].enumerated() {
            let p = line(u)
            prop("gate-\(i)", ComicArt.gate(red: i % 2 == 0), size: ComicArt.skiGateSize, at: p + CGPoint(x: i % 2 == 0 ? -60 : 60, y: -20), scale: 0.6 + 0.3 * u, grounded: false, z: -43)
        }
        // Fans along the run, waving
        for (i, u) in [CGFloat(0.12), 0.3, 0.45, 0.58, 0.72, 0.86].enumerated() {
            let p = line(u) + CGPoint(x: 0, y: 150)
            deckFolk("fans-\(i)", at: [p.x - 40, p.x + 40], y: p.y, scale: 0.28 + 0.22 * u, z: -46)
        }
        snowfall()
    }

    private func race() {
        let pts = stride(from: CGFloat(0), through: 1.05, by: 0.15).map(line)
        let jumps: Set<Int> = Set([1, 3, 5].filter { _ in Double.random(in: 0...1) < 0.6 })
        ride(pts, jumps: jumps, size: 0.25...0.8, z: -42, speed: .random(in: 650...900))
    }

    override func happening(bar index: Int) {
        race()
        fx.run(SKAction.sequence([SKAction.wait(forDuration: barSeconds / 2), SKAction.run { [weak self] in self?.race() }]))
        if index % 4 == 2 { pop(["HOPP HOPP HOPP!", "BESTZEIT!", "ZIEL!"].randomElement()!, at: CGPoint(x: 1500, y: 640), in: fx, scale: 0.6, color: .white) }
    }

    override func onDrop() {
        for k in 0..<5 { fx.run(SKAction.sequence([SKAction.wait(forDuration: Double(k) * 0.3), SKAction.run { [weak self] in self?.race() }])) }
        pop("SCHUSS!", at: CGPoint(x: 960, y: 820), in: fx, scale: 1.3, color: .systemRed)
    }
}

// MARK: - Snowpark

/// The snowpark: riders drop in from the left, boardslide the rail or hit the big kicker and throw saltos,
/// 360s and grabs high over the crew, and three judges hold up their scores.
final class SnowparkScene: SkiScene {
    override var riders: Int { 5 }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 1000, y: 620), zoom: 1.5), Shot(center: CGPoint(x: 1650, y: 520), zoom: 1.9), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private var cards: [SKSpriteNode] = []
    private var judges: [Critter] = []

    override func buildSet() {
        sky("snowpark", top: .rgb(0.3, 0.35, 0.85), bottom: .rgb(0.95, 0.75, 0.95), dot: .rgb(0.75, 0.7, 1))
        prop("kalk", ComicArt.kalkkoegel(0), size: ComicArt.kalkSize, at: CGPoint(x: 960, y: 250), scale: 1, grounded: false, z: -62)
        snowGround(0)
        let banner = prop("banner", ComicArt.skiBanner("SNOWPARK LIZUM", color: 0x8A5BD1), size: ComicArt.skiBannerSize, at: CGPoint(x: 960, y: 760), scale: 0.7, grounded: false, z: -50)
        // Its poles go all the way down into the snow (which hides their feet).
        if banner.childNode(withName: "poles") == nil {
            let p = CGMutablePath()
            for x in [CGFloat(20), 800] { p.addRect(CGRect(x: x - 410 - 8, y: -640, width: 16, height: 650)) }
            let poles = SKShapeNode(path: p)
            poles.name = "poles"
            poles.fillColor = NSColor(srgbRed: 0.33, green: 0.33, blue: 0.37, alpha: 1)
            poles.strokeColor = .black
            poles.lineWidth = 4
            poles.zPosition = -0.1
            banner.addChild(poles)
        }
        prop("kicker", ComicArt.kicker(), size: ComicArt.skiKickerSize, at: CGPoint(x: 700, y: 300), scale: 1, grounded: false, z: -44)
        prop("rail", ComicArt.rail(), size: ComicArt.skiRailSize, at: CGPoint(x: 1450, y: 300), scale: 0.8, grounded: false, z: -44)
        // The judges' table, cards up after every jump
        deckFolk("judges", at: [1700, 1780, 1860], y: 330, scale: 0.36, z: -45)
        // Each judge holds their card up over their head (it bobs along with them).
        judges = (0..<3).compactMap { stage?.element("judges-\($0)") as? Critter }
        cards = judges.map { j in
            let body = j.children.first ?? j
            if let card = body.childNode(withName: "card") as? SKSpriteNode { return card }
            let card = SKSpriteNode(texture: ComicArt.scoreCard("9,5"), size: ComicArt.scoreSize)
            card.name = "card"
            card.position = CGPoint(x: 0, y: 390)
            card.zPosition = 1
            card.setScale(1.9)
            card.alpha = 0
            body.addChild(card)
            return card
        }
        prop("snowman", ComicArt.snowman(), size: ComicArt.skiSnowmanSize, at: CGPoint(x: 80, y: 200), scale: 0.8)
        snowfall()
    }

    private func score() {
        for (c, j) in zip(cards, judges) {
            c.texture = ComicArt.scoreCard(["9,0", "9,5", "9,8", "10", "8,7", "10"].randomElement()!)
            c.removeAllActions()
            c.alpha = 1
            j.mode = 1
            c.run(SKAction.sequence([SKAction.wait(forDuration: 2.5), SKAction.fadeOut(withDuration: 0.3), SKAction.run { [weak j] in j?.mode = 0 }]))
        }
    }

    /// Drop in from the left, up the kicker, a huge trick, land on the right.
    private func send() {
        ride([CGPoint(x: -150, y: 560), CGPoint(x: 200, y: 330), CGPoint(x: 470, y: 205), CGPoint(x: 850, y: 380), CGPoint(x: 1350, y: 300), CGPoint(x: 2100, y: 280)],
             jumps: [3], size: 0.45...0.6, z: 30, speed: 700)
        fx.run(SKAction.sequence([SKAction.wait(forDuration: 2.2), SKAction.run { [weak self] in self?.score() }]))
    }

    /// Down the rail and off to the right.
    private func slide() {
        ride([CGPoint(x: 1000, y: 620), CGPoint(x: 1220, y: 390), CGPoint(x: 1700, y: 390), CGPoint(x: 1850, y: 330), CGPoint(x: 2100, y: 260)],
             jumps: [3], size: 0.4...0.5, z: -43, speed: 520)
    }

    override func happening(bar index: Int) {
        if index % 2 == 0 { send() } else { slide() }
    }

    override func onDrop() {
        send()
        fx.run(SKAction.sequence([SKAction.wait(forDuration: 0.6), SKAction.run { [weak self] in self?.send() }]))
        pop("SEND IT!", at: CGPoint(x: 960, y: 860), in: fx, scale: 1.3, color: .systemPink)
    }
}

// MARK: - Après-ski at the valley station

/// Evening at the bottom: the Olympia-Express valley station, the Schirmbar with folk dancing on the counter
/// in their ski boots, a DJ at the bar, skis in the rack, the Kalkkögel glowing pink, skiers swinging in
/// and braking in a cloud of snow.
final class ApresScene: SkiScene {
    override var gloom: CGFloat { 0.12 }
    override var burstWords: [String] { ["APRÈS-SKI!", "PROST!", "SCHIRMBAR!", "HÜTTENGAUDI!", "NOCH EINS!", "LIZUM LIEBE!"] }
    override var shots: [Shot] {
        [Shot(center: CGPoint(x: 1100, y: 560), zoom: 1.6), Shot(center: CGPoint(x: 360, y: 520), zoom: 1.7), Shot(center: CGPoint(x: 960, y: 300), zoom: 1.5)]
    }
    private var strings: [Critter] = []

    override func buildSet() {
        sky("apres", top: .rgb(0.2, 0.18, 0.45), bottom: .rgb(1, 0.62, 0.55), dot: .rgb(1, 0.75, 0.7))
        prop("kalk-glow", ComicArt.kalkkoegel(1), size: ComicArt.kalkSize, at: CGPoint(x: 960, y: 260), scale: 1, grounded: false, z: -62)
        snowGround(0)
        prop("station", ComicArt.valleyStation(), size: ComicArt.skiStationSize, at: CGPoint(x: 330, y: 290), scale: 0.9, grounded: false, z: -42)
        let bar = prop("bar", ComicArt.umbrellaBar(), size: ComicArt.umbrellaBarSize, at: CGPoint(x: 1150, y: 290), scale: 0.95, grounded: false, z: -40)
        // The DJ's name on the counter, over the bar's own plaque
        djSign(on: bar, at: CGPoint(x: 0, y: 14), width: 440, height: 116, style: .wood, subtitle: "SCHIRMBAR")
        deckFolk("counter", at: [930, 1050, 1250, 1370], y: 290 + (ComicArt.barTop - 4) * 0.95, scale: 0.4, z: -39)
        let dj = put("bar-dj", at: CGPoint(x: 1150, y: 300), z: -40.5, scale: 0.55) { Critters.treeFolk(scale: 0.55, hat: 7) }
        dj.mode = 3
        dj.depth = .none
        if !locals.contains(where: { $0 === dj }) { locals.append(dj) }
        // Lanterns from the station's roof to the umbrella's rim, and from the rim off to the slope lifts
        strings = [
            garland("apres-l", from: CGPoint(x: 540, y: 592), to: CGPoint(x: 842, y: 668), sag: 50, z: -39.5, lanternScale: 0.7),
            garland("apres-r", from: CGPoint(x: 1457, y: 668), to: CGPoint(x: 2010, y: 820), sag: 90, z: -39.5, lanternScale: 0.7),
        ]
        prop("rack", ComicArt.skiRack(), size: ComicArt.skiRackSize, at: CGPoint(x: 1680, y: 280), scale: 0.9, grounded: false, z: -41)
        prop("snowman", ComicArt.snowman(), size: ComicArt.skiSnowmanSize, at: CGPoint(x: 1840, y: 160), scale: 0.9)
        light(0, at: CGPoint(x: 1150, y: 560), color: .systemOrange, radius: 520, strength: 0.4)
        snowfall(8)
    }

    /// Someone swings in from the slope on the left and brakes hard by the bar.
    private func arrive() {
        let y = CGFloat.random(in: 120...240)
        ride([CGPoint(x: -150, y: 520), CGPoint(x: 200, y: 360), CGPoint(x: 560, y: y + 40), CGPoint(x: 800, y: y)], jumps: [1], size: 0.5...0.8, z: 30, speed: 600)
        fx.run(SKAction.sequence([SKAction.wait(forDuration: 2.4), SKAction.run { [weak self] in
            guard let self else { return }
            self.puff(at: CGPoint(x: 800, y: y), in: self.fx, scale: 1.2)
            self.pop("BREMSSPUR!", at: CGPoint(x: 800, y: y + 200), in: self.fx, scale: 0.45, color: .white)
        }]))
    }

    override func happening(bar index: Int) {
        if index % 2 == 0 { arrive() }
        if index % 4 == 1 { pop(["PROST!", "ZICKE ZACKE!", "NOCH EINS!"].randomElement()!, at: CGPoint(x: 1150, y: 620), in: fx, scale: 0.55, color: .systemYellow) }
    }

    override func onDrop() {
        for s in strings { s.t = 8 }
        arrive()
        pop("APRÈS-SKI!", at: CGPoint(x: 960, y: 820), in: fx, scale: 1.3, color: .systemPink)
    }
}
