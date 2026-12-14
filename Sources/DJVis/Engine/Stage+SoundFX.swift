import AppKit
import SpriteKit

/// Pictures for soundboard sounds, picked by the sound's name (its file name). Sounds whose name matches
/// get their own effect instead of the comic text; everything else keeps the bubbles, bursts and banners.
/// The effects live in screen space (on the camera) in a box named after the sound, so stopping the
/// sound (`soundboardStopped`) clears them.
extension Stage {
    /// Plays the effect for `title`, if its name has one. Returns false for sounds without an own picture.
    func playSoundEffect(_ title: String, duration: TimeInterval) -> Bool {
        let t = title.lowercased()
        let d = max(1, duration)
        func has(_ words: String...) -> Bool { words.contains(where: t.contains) }
        if has("illuminati") { illuminati(title, d) }
        else if has("cannon") { cannonFire(title) }
        else if has("air horn", "airhorn", "horn") { airHorn(title) }
        else if has("bruh") { bruh(title) }
        else if has("cash", "money", "kaching", "ka-ching") { moneyRain(title) }
        else if has("cricket") { crickets(title, d) }
        else if has("fbi", "police", "polizei") { policeRaid(title) }
        else if has("high scream") { highScream(title) }
        else if has("scream", "schrei") { scream(title, d) }
        else if has("jubel", "cheer", "applause", "applaus") { confetti(title) }
        else if has("jump") { everybodyJump() }
        else if has("laugh", "haha", "lach") { laughter(title, d) }
        else if has("rewind") { rewind(title, d) }
        else if has("siren", "sirene", "alarm") { show.sirenFor = CGFloat(d) }
        else if has("surprise", "suprise", "überrasch") { surprise() }
        else if has("sus") { suspect(title) }
        else if has("wow") { wow(title) }
        else if t.range(of: "ya+y", options: .regularExpression) != nil || has("party", "hooray") { balloons(title) }
        else { return false }
        return true
    }

    /// A long sound was stopped from its pad (or everything was stopped): its picture goes with it.
    func soundboardStopped(_ title: String) {
        let t = title.lowercased()
        if ["siren", "sirene", "alarm"].contains(where: t.contains) { show.sirenFor = 0 }
        for case let box in cam.children where box.name == Self.boxName(title) {
            box.name = nil
            box.removeAllActions()
            box.run(SKAction.sequence([SKAction.fadeOut(withDuration: 0.3), SKAction.removeFromParent()]))
        }
    }

    // MARK: - Helpers

    private static func boxName(_ title: String) -> String { "sfx-" + title }

    /// Half the screen in camera space.
    private var half: CGSize { CGSize(width: size.width / 2, height: size.height / 2) }

    /// A screen-space container for one effect; it removes itself after `lifetime` seconds.
    private func box(_ title: String, z: CGFloat, lifetime: TimeInterval) -> SKNode {
        let b = SKNode()
        b.name = Self.boxName(title)
        b.zPosition = z
        cam.addChild(b)
        b.run(SKAction.sequence([SKAction.wait(forDuration: lifetime), SKAction.fadeOut(withDuration: 0.4), SKAction.removeFromParent()]))
        return b
    }

    /// A full-screen color layer.
    private func layer(_ color: NSColor, blend: SKBlendMode = .alpha) -> SKSpriteNode {
        let s = SKSpriteNode(color: color, size: CGSize(width: size.width + 200, height: size.height + 200))
        s.blendMode = blend
        s.alpha = 0
        return s
    }

    private var onStage: [PirateNode] { pirates.filter { $0.parent != nil } }

    /// Top of a pirate's head, in camera space.
    private func headPoint(_ p: PirateNode) -> CGPoint? {
        guard let parent = p.parent else { return nil }
        let f = p.calculateAccumulatedFrame()
        return cam.convert(CGPoint(x: f.midX, y: f.maxY), from: parent)
    }

    // MARK: - Effects

    /// The all-seeing eye: the screen dims, golden rays turn behind a pyramid that floats in the middle.
    private func illuminati(_ title: String, _ d: TimeInterval) {
        let b = box(title, z: 505, lifetime: d)
        let dim = layer(.black)
        b.addChild(dim)
        dim.run(SKAction.fadeAlpha(to: 0.5, duration: 0.6))
        let rays = SKSpriteNode(texture: ComicArt.rays(), size: CGSize(width: 1500, height: 1500))
        rays.color = NSColor(srgbRed: 1, green: 0.8, blue: 0.3, alpha: 1)
        rays.colorBlendFactor = 1
        rays.blendMode = .add
        rays.alpha = 0
        rays.position = CGPoint(x: 0, y: 40)
        b.addChild(rays)
        rays.run(SKAction.group([SKAction.fadeAlpha(to: 0.55, duration: 0.8), SKAction.repeatForever(SKAction.rotate(byAngle: -.pi, duration: 12))]))
        let glow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 900, height: 900))
        glow.color = NSColor(srgbRed: 1, green: 0.85, blue: 0.4, alpha: 1)
        glow.colorBlendFactor = 1
        glow.blendMode = .add
        glow.alpha = 0
        glow.position = rays.position
        b.addChild(glow)
        glow.run(SKAction.fadeAlpha(to: 0.6, duration: 0.8))
        let tri = SKSpriteNode(texture: ComicArt.illuminati(), size: ComicArt.illuminatiSize)
        tri.position = CGPoint(x: 0, y: 0)
        tri.setScale(0.05)
        b.addChild(tri)
        let bob = SKAction.sequence([SKAction.moveBy(x: 0, y: 24, duration: 1.4), SKAction.moveBy(x: 0, y: -24, duration: 1.4)])
        bob.timingMode = .easeInEaseOut
        tri.run(SKAction.sequence([
            SKAction.scale(to: 1.15, duration: 0.5),
            SKAction.scale(to: 1, duration: 0.2),
            SKAction.repeatForever(bob),
        ]))
    }

    /// Cannon smoke on both sides, a cannonball flying over the screen and a jolt.
    private func cannonFire(_ title: String) {
        let b = box(title, z: 495, lifetime: 2.4)
        jolt = max(jolt, 1.2)
        let ltr = Bool.random()
        let fromX = (ltr ? -1 : 1) * (half.width - 120)
        for i in 0..<4 {
            puff(at: CGPoint(x: fromX + CGFloat.random(in: -60...60), y: -half.height + 160 + CGFloat(i) * 40), in: b, scale: .random(in: 2.4...3.4))
        }
        let ball = SKShapeNode(circleOfRadius: 26)
        ball.fillColor = NSColor(white: 0.12, alpha: 1)
        ball.strokeColor = .black
        ball.lineWidth = 5
        let shine = SKShapeNode(circleOfRadius: 7)
        shine.fillColor = NSColor(white: 0.6, alpha: 1)
        shine.strokeColor = .clear
        shine.position = CGPoint(x: -8, y: 9)
        ball.addChild(shine)
        ball.position = CGPoint(x: fromX, y: -half.height + 220)
        b.addChild(ball)
        let path = CGMutablePath()
        path.move(to: ball.position)
        path.addQuadCurve(to: CGPoint(x: -fromX * 1.4, y: -half.height + 100), control: CGPoint(x: 0, y: half.height + 200))
        ball.run(SKAction.sequence([SKAction.follow(path, asOffset: false, orientToPath: false, duration: 1.3), SKAction.removeFromParent()]))
        // Smoke trail behind the ball
        b.run(SKAction.repeat(SKAction.sequence([
            SKAction.run { [weak self, weak ball, weak b] in
                guard let self, let ball, let b, ball.parent != nil else { return }
                self.puff(at: ball.position, in: b, scale: 0.9)
            },
            SKAction.wait(forDuration: 0.08),
        ]), count: 16))
    }

    /// Sound waves rolling out of both bottom corners, with a jolt on every blast.
    private func airHorn(_ title: String) {
        let b = box(title, z: 495, lifetime: 2.2)
        for side in [-1.0, 1.0] {
            let origin = CGPoint(x: side * half.width, y: -half.height)
            for i in 0..<7 {
                let ring = SKShapeNode(circleOfRadius: 80)
                ring.strokeColor = i % 2 == 0 ? NSColor(srgbRed: 1, green: 0.95, blue: 0.4, alpha: 1) : .white
                ring.lineWidth = 16
                ring.glowWidth = 4
                ring.fillColor = .clear
                ring.position = origin
                ring.alpha = 0
                ring.setScale(0.3)
                b.addChild(ring)
                ring.run(SKAction.sequence([
                    SKAction.wait(forDuration: Double(i) * 0.18),
                    SKAction.fadeAlpha(to: 0.9, duration: 0.02),
                    SKAction.group([SKAction.scale(to: 13, duration: 0.9), SKAction.fadeOut(withDuration: 0.9)]),
                    SKAction.removeFromParent(),
                ]))
            }
        }
        b.run(SKAction.repeat(SKAction.sequence([SKAction.run { [weak self] in self?.jolt = max(self?.jolt ?? 0, 0.6) },
                                                 SKAction.wait(forDuration: 0.36)]), count: 4))
    }

    /// Everything goes gray for a moment, and someone says it.
    private func bruh(_ title: String) {
        let b = box(title, z: 490, lifetime: 1.8)
        let gray = layer(NSColor(white: 0.5, alpha: 1))
        b.addChild(gray)
        gray.run(SKAction.fadeAlpha(to: 0.6, duration: 0.1))
        if !shout("bruh") { showBurst("BRUH") }
    }

    /// Banknotes and coins rain down, fluttering.
    private func moneyRain(_ title: String) {
        let b = box(title, z: 495, lifetime: 3.2)
        for i in 0..<46 {
            let coin = i % 3 == 0
            let s = SKSpriteNode(texture: coin ? ComicArt.coin() : ComicArt.banknote(), size: coin ? ComicArt.coinSize : ComicArt.banknoteSize)
            s.position = CGPoint(x: .random(in: -half.width...half.width), y: half.height + 80)
            s.zRotation = .random(in: -1...1)
            s.setScale(.random(in: 0.8...1.3))
            b.addChild(s)
            let fall = TimeInterval.random(in: 1.4...2.3)
            let sway = SKAction.sequence([SKAction.moveBy(x: 50, y: 0, duration: 0.3), SKAction.moveBy(x: -50, y: 0, duration: 0.3)])
            s.run(SKAction.sequence([
                SKAction.wait(forDuration: .random(in: 0...0.9)),
                SKAction.group([
                    SKAction.moveTo(y: -half.height - 100, duration: fall),
                    SKAction.rotate(byAngle: coin ? 8 : .random(in: -3...3), duration: fall),
                    SKAction.repeatForever(sway),
                    coin ? SKAction.repeatForever(SKAction.sequence([SKAction.scaleX(to: 0.2, duration: 0.15), SKAction.scaleX(to: 1, duration: 0.15)])) : SKAction.wait(forDuration: 0),
                ]),
            ]))
        }
    }

    /// Awkward silence: night falls a little and a tumbleweed rolls across.
    private func crickets(_ title: String, _ d: TimeInterval) {
        let b = box(title, z: 490, lifetime: d)
        let night = layer(NSColor(srgbRed: 0.05, green: 0.08, blue: 0.25, alpha: 1))
        b.addChild(night)
        night.run(SKAction.fadeAlpha(to: 0.45, duration: 0.8))
        let ltr = Bool.random()
        let weed = SKSpriteNode(texture: ComicArt.tumbleweed(), size: ComicArt.tumbleweedSize)
        let y0 = -half.height + 110
        weed.position = CGPoint(x: (ltr ? -1 : 1) * (half.width + 120), y: y0)
        b.addChild(weed)
        let across = min(d, 8)
        let hop = SKAction.sequence([SKAction.moveBy(x: 0, y: 60, duration: 0.3), SKAction.moveBy(x: 0, y: -60, duration: 0.3)])
        hop.timingMode = .easeInEaseOut
        weed.run(SKAction.group([
            SKAction.moveTo(x: (ltr ? 1 : -1) * (half.width + 120), duration: across),
            SKAction.rotate(byAngle: (ltr ? -1 : 1) * 2 * .pi * CGFloat(across) * 0.7, duration: across),
            SKAction.repeatForever(hop),
        ]))
    }

    /// Red and blue police lights, and the door gets kicked (three jolts).
    private func policeRaid(_ title: String) {
        let b = box(title, z: 490, lifetime: 2.6)
        let red = layer(NSColor(srgbRed: 1, green: 0.05, blue: 0.05, alpha: 1), blend: .add)
        let blue = layer(NSColor(srgbRed: 0.1, green: 0.2, blue: 1, alpha: 1), blend: .add)
        b.addChild(red)
        b.addChild(blue)
        let flash = { (s: SKSpriteNode) in SKAction.sequence([SKAction.run { s.alpha = 0.5 }, SKAction.wait(forDuration: 0.11), SKAction.run { s.alpha = 0 }, SKAction.wait(forDuration: 0.05)]) }
        b.run(SKAction.repeat(SKAction.sequence([flash(red), flash(blue)]), count: 8))
        b.run(SKAction.repeat(SKAction.sequence([SKAction.run { [weak self] in self?.jolt = max(self?.jolt ?? 0, 1) },
                                                 SKAction.wait(forDuration: 0.45)]), count: 3))
    }

    /// A shrill scream: a white flash and everybody jumps in fright.
    private func highScream(_ title: String) {
        let b = box(title, z: 495, lifetime: 0.6)
        let white = layer(.white, blend: .add)
        b.addChild(white)
        white.run(SKAction.sequence([SKAction.fadeAlpha(to: 0.7, duration: 0.04), SKAction.fadeOut(withDuration: 0.4)]))
        jolt = max(jolt, 0.7)
        everybodyJump()
    }

    /// A long scream: the picture shakes hard and pulses red while it lasts.
    private func scream(_ title: String, _ d: TimeInterval) {
        let b = box(title, z: 490, lifetime: d)
        let red = layer(NSColor(srgbRed: 0.9, green: 0, blue: 0, alpha: 1), blend: .add)
        b.addChild(red)
        red.run(SKAction.repeatForever(SKAction.sequence([SKAction.fadeAlpha(to: 0.35, duration: 0.15), SKAction.fadeAlpha(to: 0.08, duration: 0.35)])))
        b.run(SKAction.repeatForever(SKAction.sequence([SKAction.run { [weak self] in self?.jolt = max(self?.jolt ?? 0, 1.1) },
                                                        SKAction.wait(forDuration: 0.12)])))
    }

    /// Confetti cannons in both bottom corners.
    private func confetti(_ title: String) {
        let b = box(title, z: 495, lifetime: 3.5)
        let colors: [NSColor] = [.systemPink, .systemYellow, .cyan, .systemGreen, .systemOrange, .systemPurple, .white]
        for side in [-1.0, 1.0] {
            for color in colors {
                let e = SKEmitterNode()
                e.particleTexture = nil
                e.particleSize = CGSize(width: 26, height: 14)
                e.particleColor = color
                e.particleColorBlendFactor = 1
                e.particleBirthRate = 260
                e.numParticlesToEmit = 26
                e.particleLifetime = 2.8
                e.particleSpeed = 1050
                e.particleSpeedRange = 420
                e.emissionAngle = side < 0 ? .pi * 0.33 : .pi * 0.67
                e.emissionAngleRange = 0.45
                e.yAcceleration = -900
                e.xAcceleration = CGFloat(-side) * 60
                e.particleRotationRange = .pi * 2
                e.particleRotationSpeed = 9
                e.particleAlphaSpeed = -0.25
                e.position = CGPoint(x: side * (half.width - 30), y: -half.height - 10)
                b.addChild(e)
            }
        }
    }

    /// Someone after the other bursts out laughing while the sound runs.
    private func laughter(_ title: String, _ d: TimeInterval) {
        let b = box(title, z: 495, lifetime: d)
        let lines = ["HAHA!", "HAHAHA!", "LOL", "HA!", "HIHI!"]
        b.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.run { [weak self] in
                guard let self else { return }
                if !self.shout(lines.randomElement()!) { self.showBurst("HAHA!") }
            },
            SKAction.wait(forDuration: 1.6, withRange: 0.8),
        ])))
    }

    /// Video-tape rewind: the ◀◀ sign blinks, tape lines run down the screen and the picture jitters.
    private func rewind(_ title: String, _ d: TimeInterval) {
        let b = box(title, z: 495, lifetime: d)
        let tint = layer(NSColor(srgbRed: 0.6, green: 0.7, blue: 0.9, alpha: 1))
        b.addChild(tint)
        tint.run(SKAction.fadeAlpha(to: 0.25, duration: 0.1))
        let sign = SKSpriteNode(texture: ComicArt.rewindSign(), size: ComicArt.rewindSize)
        sign.position = CGPoint(x: -half.width + 230, y: half.height - 150)
        b.addChild(sign)
        sign.run(SKAction.repeatForever(SKAction.sequence([SKAction.fadeAlpha(to: 1, duration: 0), SKAction.wait(forDuration: 0.35),
                                                           SKAction.fadeAlpha(to: 0.15, duration: 0), SKAction.wait(forDuration: 0.25)])))
        b.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.run { [weak self, weak b] in
                guard let self, let b else { return }
                let line = SKSpriteNode(color: .white, size: CGSize(width: self.size.width + 200, height: .random(in: 4...26)))
                line.alpha = .random(in: 0.15...0.4)
                line.position = CGPoint(x: 0, y: self.half.height + 20)
                b.addChild(line)
                line.run(SKAction.sequence([SKAction.moveTo(y: -self.half.height - 20, duration: .random(in: 0.25...0.6)), SKAction.removeFromParent()]))
                self.jolt = max(self.jolt, 0.25)
            },
            SKAction.wait(forDuration: 0.09),
        ])))
    }

    /// A red "!" pops up over every pirate's head.
    private func surprise() {
        for p in onStage {
            let mark = SKSpriteNode(texture: ComicArt.exclaim(), size: ComicArt.exclaimSize)
            mark.anchorPoint = CGPoint(x: 0.5, y: 0)
            mark.position = CGPoint(x: 0, y: 330)
            mark.zPosition = 60
            let target = 0.75 / max(0.2, worldScale(of: p))
            mark.setScale(0.1)
            p.addChild(mark)
            mark.run(SKAction.sequence([
                SKAction.wait(forDuration: .random(in: 0...0.15)),
                SKAction.scale(to: target * 1.3, duration: 0.1),
                SKAction.scale(to: target, duration: 0.08),
                SKAction.wait(forDuration: 1.6),
                SKAction.group([SKAction.fadeOut(withDuration: 0.3), SKAction.moveBy(x: 0, y: 40, duration: 0.3)]),
                SKAction.removeFromParent(),
            ]))
        }
        jolt = max(jolt, 0.4)
    }

    /// Lights out except a spotlight on one suspicious pirate.
    private func suspect(_ title: String) {
        guard let p = onStage.randomElement(), let head = headPoint(p) else { bruh(title); return }
        let b = box(title, z: 490, lifetime: 1.9)
        let spot = SKSpriteNode(texture: ComicArt.spotlight(), size: CGSize(width: 4600, height: 4600))
        spot.position = CGPoint(x: head.x, y: head.y - 110)
        spot.alpha = 0
        b.addChild(spot)
        spot.run(SKAction.fadeAlpha(to: 0.85, duration: 0.15))
        // Keep the spotlight on them while they move.
        b.run(SKAction.repeatForever(SKAction.sequence([
            SKAction.run { [weak self, weak p, weak spot] in
                guard let self, let p, let spot, let h = self.headPoint(p) else { return }
                spot.position = CGPoint(x: h.x, y: h.y - 110)
            },
            SKAction.wait(forDuration: 1.0 / 30),
        ])))
    }

    /// Golden fireworks all over the screen and a sparkle of stars.
    private func wow(_ title: String) {
        let b = box(title, z: 495, lifetime: 2.4)
        let gold: [NSColor] = [.systemYellow, NSColor(srgbRed: 1, green: 0.85, blue: 0.4, alpha: 1), .white]
        b.run(SKAction.repeat(SKAction.sequence([
            SKAction.run { [weak self] in
                guard let self else { return }
                let p = CGPoint(x: .random(in: -0.75...0.75) * self.half.width, y: .random(in: -0.1...0.8) * self.half.height)
                self.fireworks(at: self.convert(p, from: self.cam), color: gold.randomElement()!)
            },
            SKAction.wait(forDuration: 0.2),
        ]), count: 7))
        let white = layer(NSColor(srgbRed: 1, green: 0.9, blue: 0.6, alpha: 1), blend: .add)
        b.addChild(white)
        white.run(SKAction.sequence([SKAction.fadeAlpha(to: 0.4, duration: 0.05), SKAction.fadeOut(withDuration: 0.6)]))
    }

    /// Colorful balloons float up from below.
    private func balloons(_ title: String) {
        let b = box(title, z: 495, lifetime: 5.5)
        let colors: [NSColor] = [.systemRed, .systemYellow, .systemBlue, .systemGreen, .systemPink, .systemOrange, .systemPurple, .cyan]
        for i in 0..<18 {
            let s = SKSpriteNode(texture: ComicArt.balloon(), size: ComicArt.balloonSize)
            s.color = colors[i % colors.count]
            s.colorBlendFactor = 0.85
            s.anchorPoint = CGPoint(x: 0.5, y: 0)
            s.setScale(.random(in: 0.8...1.4))
            s.position = CGPoint(x: .random(in: -half.width...half.width), y: -half.height - 260)
            b.addChild(s)
            let rise = TimeInterval.random(in: 3...4.6)
            let sway = SKAction.sequence([SKAction.rotate(toAngle: 0.12, duration: 0.7), SKAction.rotate(toAngle: -0.12, duration: 0.7)])
            sway.timingMode = .easeInEaseOut
            s.run(SKAction.sequence([
                SKAction.wait(forDuration: .random(in: 0...1)),
                SKAction.group([SKAction.moveTo(y: half.height + 40, duration: rise), SKAction.moveBy(x: .random(in: -120...120), y: 0, duration: rise),
                                SKAction.repeatForever(sway)]),
                SKAction.removeFromParent(),
            ]))
        }
    }
}
