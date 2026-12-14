import DJAnimatorCore
import SpriteKit

/// Screen-space show effects on top of every set (a child of the stage camera):
/// - the red stage curtain: closed at launch, opens when music starts, starts closing the moment the
///   audio goes fully silent (or after 2 s of near-silence), and
///   closes for a while between acts (`intermission`);
/// - drop mode (toggled by hand): stronger bass punch, a color wash switching on every beat, and
///   lightning when it's switched on. Switching it off fades it out.
final class StageShow: SKNode {
    enum CurtainMode: String, CaseIterable, Identifiable {
        case auto = "Auto", open = "Open", closed = "Closed"
        var id: String { rawValue }
    }

    var curtainMode = CurtainMode.auto

    /// 0 = closed, 1 = open.
    private(set) var curtain: CGFloat = 0
    private var curtainTarget: CGFloat = 0
    /// Music detection with hysteresis: seconds the level has been above/below the thresholds.
    private(set) var musicPlaying = false
    private var loudFor: CGFloat = 0, quietFor: CGFloat = 0
    /// While > 0 the curtain stays closed (between acts).
    private var intermissionLeft: CGFloat = 0
    private var silentFor: CGFloat = 0
    private var onClosed: (() -> Void)?
    /// Held by the Fade FX: the curtain closes in time with the fade and opens again on release, at the
    /// fade's pace (`beatSeconds`); a hold doesn't restart the warm-up.
    private var curtainHold = false
    private var holdPace = false
    private var holdSeconds: CGFloat = 1
    func holdCurtain(_ on: Bool, seconds: CGFloat) {
        curtainHold = on
        holdPace = true
        holdSeconds = max(0.3, seconds)
    }
    /// Called each time the curtain has just shut completely (not for an intermission with its own change).
    var onFullyClosed: (() -> Void)?

    /// 0 right after the curtain opens, glides to 1 over `warmupSeconds`: the show starts gently
    /// (music detection often kicks in at a loud spot, and the levels aren't calibrated yet).
    private(set) var warmup: CGFloat = 0
    static let warmupSeconds: CGFloat = 20
    /// How strongly the set reacts to the music right now (0.25 → 1 during the warm-up).
    var intensity: CGFloat {
        let w = warmup * warmup * (3 - 2 * warmup)
        return 0.25 + 0.75 * w
    }
    var warmingUp: Bool { warmup < 1 }

    private(set) var dropMode = false
    /// 0…1, glides toward `dropMode` (in fast, out slowly).
    private(set) var dropLevel: CGFloat = 0
    /// Bass punch for the camera this frame (0…1): locked to the beat grid (in on the beat, out before the next).
    var punch: CGFloat { dropLevel * pow(1 - beatPhase, 3) }
    private var beatPhase: CGFloat = 1

    private let size: CGSize
    private let leftDrape = SKSpriteNode(texture: ComicArt.curtain(), size: ComicArt.curtainSize)
    private let rightDrape = SKSpriteNode(texture: ComicArt.curtain(), size: ComicArt.curtainSize)
    private let valance = SKSpriteNode(texture: ComicArt.valance(), size: ComicArt.valanceSize)
    private let wash = SKSpriteNode(color: .white, size: .zero)
    /// The DJ's name in front of the closed curtain.
    let title = CurtainTitle()
    /// Ä: a colored flash that drops into darkness (light/dark punch); held, it repeats on every beat.
    private let strobeFlash = SKSpriteNode(color: .white, size: .zero)
    private let strobeDark = SKSpriteNode(color: .black, size: .zero)
    /// The more strobe and lightning hits come in a short time, the darker it gets between them (more contrast).
    private let heatDark = SKSpriteNode(color: .black, size: .zero)
    private var heat: CGFloat = 0

    private func heatUp() { heat = min(1.6, heat + 0.3) }

    private func updateHeat(dt: CGFloat) {
        // Cools down over a few seconds; the first hit or two barely darken anything.
        heat = max(0, heat - dt * 0.35)
        heatDark.alpha = min(0.72, max(0, heat - 0.25) * 0.75)
        heatDark.isHidden = heatDark.alpha <= 0.005
    }
    /// Act-typical silhouettes shown only during the flash (set per act).
    var strobeIcons: [(SKTexture, CGSize)] = []
    private let strobeIconLayer = SKNode()
    var strobeHeld = false { didSet { if strobeHeld && !oldValue { strobe() } } }
    private var strobeAge: CGFloat = 99
    private var strobeBeat = Int.min
    /// Ö: red alarm light pulsing on the beat (red on the beat, dark in between) with a spinning beacon
    /// in the middle of the screen, two cones of light turning half a round per beat. Toggled.
    var sirenOn = false
    /// Seconds the siren runs by itself (the "siren" soundboard sound), on top of the switch.
    var sirenFor: CGFloat = 0
    /// 0…1, glides toward `sirenOn` (in fast, out a little slower).
    private var sirenLevel: CGFloat = 0
    private let sirenDark = SKSpriteNode(color: .black, size: .zero)
    private let sirenRed = SKSpriteNode(color: NSColor(red: 1, green: 0.05, blue: 0.02, alpha: 1), size: .zero)
    private let siren = SKNode()
    private let sirenBeams = SKNode()
    private let sirenGlow = SKSpriteNode(texture: ComicArt.glow(), size: CGSize(width: 560, height: 560))
    private let sirenLamp = SKSpriteNode(texture: ComicArt.sirenLamp(), size: ComicArt.sirenLampSize)
    private var lastBeat: Double = 0
    private var beatLength: CGFloat = 0.5
    private var washBeat = Int.min
    private static let washColors: [NSColor] = [.systemPink, .cyan, .systemYellow, .systemPurple, .systemRed, .green, .systemOrange, .systemBlue]

    init(size: CGSize) {
        self.size = size
        super.init()
        for d in [leftDrape, rightDrape] {
            d.anchorPoint = CGPoint(x: 0, y: 0.5)
            d.zPosition = 950
            addChild(d)
        }
        valance.anchorPoint = CGPoint(x: 0.5, y: 1)
        valance.zPosition = 951
        addChild(valance)
        wash.size = size
        wash.blendMode = .add
        wash.alpha = 0
        wash.zPosition = 480 // over the set, under bursts and the curtain
        addChild(wash)
        heatDark.size = size
        heatDark.alpha = 0
        heatDark.isHidden = true
        heatDark.zPosition = 481.5 // over the set, under the strobe's own dark and flash (and the lightning)
        addChild(heatDark)
        strobeDark.size = size
        strobeDark.alpha = 0
        strobeDark.zPosition = 482
        addChild(strobeDark)
        strobeFlash.size = size
        strobeFlash.blendMode = .add
        strobeFlash.alpha = 0
        strobeFlash.zPosition = 483
        addChild(strobeFlash)
        strobeIconLayer.zPosition = 484
        addChild(strobeIconLayer)
        sirenDark.size = size
        sirenDark.zPosition = 485
        sirenRed.size = size
        sirenRed.blendMode = .add
        sirenRed.zPosition = 486
        for d in [sirenDark, sirenRed] { d.alpha = 0; addChild(d) }
        for a in [CGFloat(0), .pi] {
            let beam = SKSpriteNode(texture: ComicArt.sirenBeam(), size: ComicArt.sirenBeamSize)
            beam.anchorPoint = CGPoint(x: 0, y: 0.5)
            beam.zRotation = a
            beam.color = NSColor(red: 1, green: 0.12, blue: 0.05, alpha: 1)
            beam.colorBlendFactor = 1
            beam.blendMode = .add
            beam.position = CGPoint(x: 0, y: 40)
            beam.yScale = 1.4
            sirenBeams.addChild(beam)
        }
        sirenGlow.color = .red
        sirenGlow.colorBlendFactor = 1
        sirenGlow.blendMode = .add
        sirenGlow.position = CGPoint(x: 0, y: 40)
        sirenLamp.position = CGPoint(x: 0, y: -50)
        sirenLamp.setScale(2.4)
        sirenLamp.color = .white
        sirenGlow.size = CGSize(width: 900, height: 900)
        siren.addChild(sirenBeams)
        siren.addChild(sirenGlow)
        siren.addChild(sirenLamp)
        siren.zPosition = 487
        // Standing on the bottom edge of the screen: the lamp's base (65 pt below its center, ×2.4) touches it.
        siren.position = CGPoint(x: 0, y: -size.height / 2 + 90 + 65 * 2.4)
        siren.isHidden = true
        addChild(siren)
        title.zPosition = 960 // in front of the drapes and the valance
        addChild(title)
        layoutCurtain()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    // MARK: - Curtain

    /// Closes the curtain for `closed` seconds (e.g. while switching acts) and runs `whenClosed` once it's
    /// shut; then it opens again (if music plays).
    func intermission(closed: TimeInterval = 3, whenClosed: (() -> Void)? = nil) {
        intermissionLeft = CGFloat(closed)
        onClosed = whenClosed
    }

    private func updateCurtain(dt: CGFloat, level: Float, silent: Bool) {
        // Playing: above a low threshold for a moment. Stopped: no audio at all (digital silence, e.g. the
        // player paused) for 0.1 s, or near-silence for a couple of seconds.
        if level > 0.004 { loudFor += dt; quietFor = 0 } else if level < 0.0015 { quietFor += dt; loudFor = 0 }
        silentFor = silent ? silentFor + dt : 0
        if silentFor > 0 { loudFor = 0 }
        if !musicPlaying, loudFor > 0.25 { musicPlaying = true }
        if musicPlaying, quietFor > 2 || silentFor > 0.1 { musicPlaying = false }
        intermissionLeft = max(0, intermissionLeft - dt)

        let open: Bool = switch curtainMode {
        case .auto: musicPlaying && intermissionLeft == 0
        case .open: intermissionLeft == 0
        case .closed: false
        }
        curtainTarget = open && !curtainHold ? 1 : 0
        // Opening and closing both take ~2.5 s (with the Fade FX: as long as the fade).
        if holdPace, !curtainHold, curtain == curtainTarget { holdPace = false }
        let speed: CGFloat = holdPace ? 1 / holdSeconds : 0.4
        let wasOpen = curtain > 0
        if curtain < curtainTarget { curtain = min(curtainTarget, curtain + dt * speed) } else { curtain = max(curtainTarget, curtain - dt * speed) }
        if curtain == 0, !holdPace { warmup = 0 } else if curtain > 0.5 { warmup = min(1, warmup + dt / Self.warmupSeconds) }
        if curtain == 0, let change = onClosed {
            onClosed = nil
            change()
        } else if curtain == 0, wasOpen {
            onFullyClosed?()
        }
        layoutCurtain()
    }

    private func layoutCurtain() {
        let u = curtain * curtain * (3 - 2 * curtain) // smoothstep
        let w = ComicArt.curtainSize.width, halfW = size.width / 2
        let closedOuter = halfW + 80 // outer edge a bit past the screen edge; the drapes overlap in the middle
        let gathered = 1 - 0.7 * u
        let openOuter = halfW + w * 0.3 + 40
        let outer = closedOuter + (openOuter - closedOuter) * u
        let visible = curtain < 0.999
        // A little ripple while moving.
        let ripple = 0.01 * sin(CGFloat(CACurrentMediaTime()) * 3) * (curtain > 0.001 && curtain < 0.999 ? 1 : 0.3)
        leftDrape.position = CGPoint(x: -outer, y: 0)
        leftDrape.xScale = gathered
        leftDrape.zRotation = ripple
        rightDrape.position = CGPoint(x: outer, y: 0)
        rightDrape.xScale = -gathered
        rightDrape.zRotation = -ripple
        let v = max(0, min(1, (u - 0.25) / 0.75))
        valance.position = CGPoint(x: 0, y: size.height / 2 + 20 + 260 * v)
        leftDrape.isHidden = !visible
        rightDrape.isHidden = !visible
        valance.isHidden = !visible
    }

    // MARK: - Drop mode

    /// Turns drop mode on or off (it fades out). Lightning is its own key (#).
    func setDropMode(_ on: Bool) {
        guard on != dropMode else { return }
        dropMode = on
    }

    /// A white flash that flickers, plus a few jagged bolts from the top of the screen.
    func lightning() {
        heatUp()
        let flash = SKSpriteNode(color: .white, size: size)
        flash.zPosition = 940
        flash.alpha = 0
        flash.blendMode = .add
        addChild(flash)
        flash.run(SKAction.sequence([
            SKAction.fadeAlpha(to: 0.95, duration: 0.03), SKAction.fadeAlpha(to: 0.2, duration: 0.07),
            SKAction.fadeAlpha(to: 0.8, duration: 0.03), SKAction.fadeAlpha(to: 0, duration: 0.5),
            SKAction.removeFromParent(),
        ]))
        for i in 0..<3 {
            let bolt = Self.bolt(from: CGPoint(x: .random(in: -size.width * 0.45...size.width * 0.45), y: size.height / 2 + 20),
                                 down: .random(in: size.height * 0.55...size.height * 0.95))
            bolt.zPosition = 941
            bolt.alpha = 0
            addChild(bolt)
            bolt.run(SKAction.sequence([
                SKAction.wait(forDuration: Double(i) * 0.09),
                SKAction.fadeIn(withDuration: 0.02), SKAction.wait(forDuration: 0.06),
                SKAction.fadeAlpha(to: 0.15, duration: 0.04), SKAction.fadeIn(withDuration: 0.02),
                SKAction.wait(forDuration: 0.1), SKAction.fadeOut(withDuration: 0.35),
                SKAction.removeFromParent(),
            ]))
        }
    }

    /// A zigzag bolt with a glow, forking once.
    private static func bolt(from start: CGPoint, down length: CGFloat) -> SKNode {
        func zigzag(from a: CGPoint, length: CGFloat, steps: Int) -> CGMutablePath {
            let p = CGMutablePath()
            p.move(to: a)
            var pt = a
            for _ in 0..<steps {
                pt = CGPoint(x: pt.x + .random(in: -70...70), y: pt.y - length / CGFloat(steps))
                p.addLine(to: pt)
            }
            return p
        }
        let node = SKNode()
        let main = zigzag(from: start, length: length, steps: 9)
        let forkStart = CGPoint(x: start.x + .random(in: -60...60), y: start.y - length * 0.4)
        main.addPath(zigzag(from: forkStart, length: length * 0.35, steps: 4))
        for (width, color, alpha) in [(CGFloat(26), NSColor.cyan, CGFloat(0.35)), (10, .white, 1)] {
            let s = SKShapeNode(path: main)
            s.strokeColor = color
            s.lineWidth = width
            s.alpha = alpha
            s.lineJoin = .round
            s.lineCap = .round
            s.blendMode = .add
            node.addChild(s)
        }
        return node
    }

    private func updateDrop(dt: CGFloat, beat: Double) {
        let target: CGFloat = dropMode ? 1 : 0
        dropLevel += (target - dropLevel) * min(1, dt * (dropMode ? 5 : 0.9))
        if !dropMode, dropLevel < 0.005 { dropLevel = 0 }
        let b = Int(floor(beat))
        if b != washBeat {
            washBeat = b
            wash.color = Self.washColors[((b % Self.washColors.count) + Self.washColors.count) % Self.washColors.count]
        }
        let flash = pow(1 - CGFloat(beat - floor(beat)), 2)
        wash.alpha = dropLevel * (0.1 + 0.22 * flash)
    }

    // MARK: - Strobe (Ä)

    /// One hit: a flash in a wash color, then a short fall into darkness that lifts again within the beat.
    func strobe() {
        heatUp()
        strobeAge = 0
        strobeBeat = Int(floor(lastBeat + 0.3)) // a press just before the beat counts as that beat
        strobeFlash.color = Self.washColors.randomElement()!
        placeStrobeIcons()
    }

    /// Two or three act silhouettes, black, scattered over a loose grid so they don't pile up.
    private func placeStrobeIcons() {
        strobeIconLayer.removeAllChildren()
        guard !strobeIcons.isEmpty else { return }
        let cols = 4, rows = 2
        let cells = (0..<(cols * rows)).shuffled().prefix(Int.random(in: 2...3))
        for cell in cells {
            let (tex, sz) = strobeIcons.randomElement()!
            let icon = SKSpriteNode(texture: tex, size: sz)
            icon.color = .black
            icon.colorBlendFactor = 1
            let h = CGFloat.random(in: 110...170)
            icon.setScale(min(h / sz.height, 260 / sz.width))
            if Bool.random() { icon.xScale = -icon.xScale }
            icon.zRotation = .random(in: -0.3...0.3)
            let cw = size.width / CGFloat(cols), ch = size.height / CGFloat(rows)
            icon.position = CGPoint(x: -size.width / 2 + cw * (CGFloat(cell % cols) + .random(in: 0.3...0.7)),
                                    y: -size.height / 2 + ch * (CGFloat(cell / cols) + .random(in: 0.3...0.7)))
            strobeIconLayer.addChild(icon)
        }
    }

    private func updateStrobe(dt: CGFloat, beat: Double, bpm: Double) {
        lastBeat = beat
        beatLength = CGFloat(60 / max(60, min(200, bpm)))
        let b = Int(floor(beat))
        if strobeHeld, b > strobeBeat { strobe() } // a press just before the beat already counts as that beat
        strobeAge += dt
        let s = strobeAge
        strobeFlash.alpha = s < 0.14 ? 0.8 * (1 - s / 0.14) : 0
        // The silhouettes only live inside the flash: a hard cut in, a quick fade with it.
        strobeIconLayer.alpha = s < 0.06 ? 0.9 : max(0, 0.9 * (1 - (s - 0.06) / 0.1))
        strobeIconLayer.isHidden = strobeIconLayer.alpha <= 0
        // Dark comes in right behind the flash, holds a moment and fades before the next beat.
        let fadeOut = max(0.15, beatLength * 0.75 - 0.12)
        let dark: CGFloat = s < 0.07 ? s / 0.07 : (s < 0.12 ? 1 : max(0, 1 - (s - 0.12) / fadeOut))
        strobeDark.alpha = 0.88 * dark * dark
    }

    // MARK: - Siren (Ö)

    private func updateSiren(dt: CGFloat, beat: Double) {
        sirenFor = max(0, sirenFor - dt)
        let running = sirenOn || sirenFor > 0
        let target: CGFloat = running ? 1 : 0
        sirenLevel += (target - sirenLevel) * min(1, dt * (running ? 14 : 5))
        if !running && sirenLevel < 0.01 { sirenLevel = 0 }
        let on = sirenLevel > 0
        siren.isHidden = !on
        sirenDark.isHidden = !on
        sirenRed.isHidden = !on
        guard on else { return }
        let p = CGFloat(beat - floor(beat))
        // Red hits on the beat and falls off; the second half of the beat goes dark.
        let red = pow(1 - p, 1.6)
        let dark = p < 0.45 ? 0 : min(1, (p - 0.45) / 0.25)
        sirenRed.alpha = sirenLevel * (0.12 + 0.5 * red)
        sirenDark.alpha = sirenLevel * (0.4 + 0.45 * dark)
        // Half a turn per beat: with two cones, one sweeps past every angle on each beat.
        sirenBeams.zRotation = -CGFloat(beat.truncatingRemainder(dividingBy: 2)) * .pi
        sirenBeams.alpha = sirenLevel * 0.85
        sirenGlow.alpha = sirenLevel * (0.45 + 0.4 * red)
        sirenGlow.setScale(1 + 0.15 * red)
        // The lamp is see-through and flares up on every beat: brighter (toward white) and more solid,
        // then fades back to a faint glass shape until the next tick.
        sirenLamp.alpha = sirenLevel * (0.3 + 0.45 * red)
        sirenLamp.colorBlendFactor = 0.55 * red
        sirenLamp.setScale(2.4 * (1 + 0.06 * red))
    }

    // MARK: - Frame

    func update(dt: CGFloat, music: MusicState, beat: Double) {
        beatPhase = CGFloat(beat - floor(beat))
        updateCurtain(dt: dt, level: music.level, silent: music.silent)
        updateDrop(dt: dt, beat: beat)
        updateHeat(dt: dt)
        updateStrobe(dt: dt, beat: beat, bpm: music.bpm)
        updateSiren(dt: dt, beat: beat)
        // The title comes in (and starts typing) only once the curtain is fully shut.
        title.update(dt: dt, show: curtainTarget == 0 && curtain <= 0, beat: beat, energy: CGFloat(music.energy))
    }
}
