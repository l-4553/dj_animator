import DJAnimatorCore
import SpriteKit

/// A comic pirate: procedural body with a big face on top. The node's origin is at the feet.
/// Body-local animation is driven by the beat position every frame (`animate`), so dancing
/// stays locked to the music; scenes move the node itself around.
final class PirateNode: SKNode {
    enum Move: CaseIterable {
        case hop, sway, armsUp, headbang, twist, salto, hiphop, handstand, drink
        // Only for sea costumes (the Tiefsee act).
        case raiseRoof, wave, robot, worm, moonwalk, swim, noodleArms, conga

        /// What every act's crew dances.
        static let classic: [Move] = [.hop, .sway, .armsUp, .headbang, .twist, .salto, .hiphop, .handstand, .drink]
        static let sea: [Move] = [.raiseRoof, .wave, .robot, .worm, .moonwalk, .swim, .noodleArms, .conga]
    }
    /// `dig`, `fish`, `duel`, `push`, `ride` and `aim` are for antics (see `Antics`).
    enum Pose { case dance, walk, climb, air, dig, fish, duel, push, ride, aim }
    /// What a pirate carries around by default (pistols, machetes, shovels and grave candles are Halloween props).
    enum Item: CaseIterable { case none, sword, swordShield, bottle, instrument, pistol, machete, shovel, candle }
    /// What the figure is dressed as (the Pirates act dresses everyone as a pirate, Halloween mixes them).
    enum Costume: String, CaseIterable {
        case pirate, knight, witch, skeleton, farmGirl, farmBoy, vampire
        case diver, sailor, merfolk, lobster, snorkel
        /// Sea costumes know the extra moves.
        var moves: [Move] {
            switch self {
            case .diver, .sailor, .merfolk, .lobster, .snorkel: Move.classic + Move.sea
            default: Move.classic
            }
        }
        /// What this costume carries around (a bottle is a potion for witches). Pirates in the Pirates act keep
        /// their classic five; in the Halloween act (`spooky`) everyone may also carry Halloween props.
        func items(spooky: Bool) -> [Item] {
            let props: [Item] = spooky ? [.pistol, .machete, .shovel, .candle] : []
            switch self {
            case .pirate: return [.none, .sword, .swordShield, .bottle, .instrument] + props
            case .knight: return [.sword, .swordShield, .swordShield] + props
            case .witch: return [.none, .bottle, .instrument] + props
            case .skeleton: return [.none, .instrument, .sword] + props
            case .farmGirl, .farmBoy: return [.none, .bottle, .instrument] + props
            case .vampire: return [.none, .bottle, .instrument] + props
            case .diver, .merfolk, .lobster: return [.none, .none, .instrument]
            case .sailor, .snorkel: return [.none, .bottle, .instrument]
            }
        }
    }
    let costume: Costume
    /// Musicians (`item == .instrument`) play one of these while dancing and switch every few bars.
    enum Instrument: String, CaseIterable {
        case accordion, guitar, cello, violin, piano
        /// Small enough to keep in hand while walking.
        var portable: Bool { self != .cello && self != .piano }
        var bowed: Bool { self == .cello || self == .violin }
    }
    /// A musician switches instruments every this many beats.
    static let instrumentBeats = 32.0
    /// …then puts it away and dances (and is free for jumps and antics) this many beats before the next one.
    static let restBeats = 16.0
    /// A dance move runs at least this many beats before the next one starts, so it gets finished.
    static let moveBeats = 8.0

    let profile: PirateRoster.Profile
    var move: Move {
        didSet {
            guard move != oldValue else { return }
            moveSince = beatNow
            if move == .handstand {
                handstandFrom = nil
            } else if oldValue == .handstand, handstandLevel > 0 {
                handstandOut = (nil, handstandLevel) // rolls back onto the feet first
            }
        }
    }
    /// Handstand state: beat it started, the roll back onto the feet (start beat, from level), and how far
    /// upside down the pirate is right now (0 = standing, 1 = on the hands).
    private var handstandFrom: Double?
    private var handstandOut: (from: Double?, level: CGFloat)?
    private var handstandLevel: CGFloat = 0
    /// Pose blending between states (see `animate`).
    private static let blendTime = 0.35
    private var lastStateKey = ""
    private var shownPose: [CGFloat] = []
    private var blendFrom: [CGFloat]?
    private var blendStart: TimeInterval = 0
    private var blendDuration = blendTime
    var pose: Pose = .dance
    let item: Item
    /// 1 = facing right, -1 = facing left.
    var facing: CGFloat = 1
    /// Per-pirate beat offset so the crew doesn't move like clones (in beats, small).
    let groove: Double

    var walkTarget: CGPoint?
    var walkSpeed: CGFloat = 160
    var onArrive: (() -> Void)?

    /// When this pirate last came on or went off stage (bench rotation).
    var swappedAt: TimeInterval = 0

    /// Free-form state for scene logic (e.g. climb progress).
    var task = 0
    var taskValue: CGFloat = 0

    /// Busy with an antic (chasing, digging, …): scenes leave this pirate alone meanwhile.
    var antic: AnyObject?
    /// Sitting on another pirate's shoulders; the stage keeps the rider on top.
    weak var mount: PirateNode?
    /// Holding something over the head (a chest or another pirate): arms go up.
    var holdsOverhead = false
    /// Shows the small treasure chest over the head.
    var carriesChest = false { didSet { chest.isHidden = !carriesChest; holdsOverhead = carriesChest } }
    /// Fishing line length below the feet in local points (set by the scene for `.fish`).
    var fishDepth: CGFloat = 200

    /// Walking in a conga line: hands on the one in front, a kick on every fourth beat.
    var inConga = false

    /// Up a tree or similar: scenes must not snap this pirate to the ground.
    var aloft = false

    /// Debug recording: dances only this move, and scenes leave the pirate alone (see `Recorder`).
    var lockedMove: Move? { didSet { if let m = lockedMove { move = m } } }

    var isBusy: Bool { antic != nil || mount != nil || lockedMove != nil }

    /// The beat the current move started (or the pirate landed from a jump), the latest beat animated,
    /// and the move waiting for the current one to finish (see `want`).
    private var moveSince = -Double.infinity
    private var beatNow = 0.0
    private var nextMove: Move?
    /// In the middle of something: playing a set, or a move that hasn't had its `moveBeats` yet. Scenes
    /// don't start jumps or antics then, so each pirate does one thing at a time.
    var isMidAction: Bool {
        pose == .dance && (musicSet(beat: beatNow).playing || beatNow - moveSince < Self.moveBeats)
    }

    private let body = SKNode()
    private let legL: SKSpriteNode, legR: SKSpriteNode
    private let armL: SKSpriteNode, armR: SKSpriteNode
    private let torso: SKSpriteNode
    /// A long cape behind the body (vampires), hung from the shoulders.
    private let cape: SKSpriteNode?
    private let head = SKNode()
    private let face: SKSpriteNode
    private let rightHand = SKSpriteNode()
    /// The instrument being played, held against the body.
    private let instrument = SKSpriteNode()
    private var lastNoteTick = Int.min
    private let shield: SKSpriteNode
    private let chest = SKSpriteNode(texture: ComicArt.smallChest(), size: ComicArt.smallChestSize)
    private let line = SKShapeNode()
    private let hooked = SKSpriteNode(texture: ComicArt.fish(0), size: ComicArt.fishSize)
    private var shownTool: String?
    /// Head top above the feet when standing (for handstands, riders, chests).
    let headTop: CGFloat

    static let generatedFaceSide: CGFloat = 140
    static let photoFaceSide: CGFloat = 215
    /// Photo faces are drawn at this fraction of `photoFaceSide` (height, and width with it).
    static let photoFaceScale: CGFloat = 0.8

    /// Height of the whole figure at scale 1, feet to hat.
    static let height: CGFloat = 260
    /// Shoulder height (where a rider sits).
    static let shoulderY: CGFloat = 150

    private static let handY: CGFloat = -49
    /// Hat size on photo faces, relative to the face height.
    private static let photoHatScale: CGFloat = 0.82

    init(profile: PirateRoster.Profile, costume: Costume = .pirate, spooky: Bool = false) {
        self.profile = profile
        self.costume = costume
        var rng = SplitMix64(seed: profile.seed)
        let shirt = Int(rng.next() % 6), skin = Int(rng.next() % 4), pants = Int(rng.next() % 3)
        let striped = rng.next() % 2 == 0
        let hatKind = Int(rng.next() % 2)
        move = Move.allCases[Int(rng.next() % 5)]
        groove = Double(rng.next() % 100) / 100 * 0.08
        let classic: [Item] = [.none, .sword, .swordShield, .bottle, .instrument]
        var picked = classic[Int(rng.next() % UInt64(classic.count))]
        let shieldKind = Int(rng.next() % 3)
        if costume != .pirate || spooky {
            let items = costume.items(spooky: spooky)
            picked = items[Int(rng.next() % UInt64(items.count))]
        }
        item = picked
        let look = ComicArt.look(costume, shirt: shirt, skin: skin, pants: pants, striped: striped, hatKind: hatKind)

        legL = SKSpriteNode(texture: look.leg, size: ComicArt.legSize)
        legR = SKSpriteNode(texture: look.leg, size: ComicArt.legSize)
        torso = SKSpriteNode(texture: look.torso, size: look.torsoSize)
        armL = SKSpriteNode(texture: look.arm, size: ComicArt.armSize)
        armR = SKSpriteNode(texture: look.arm, size: ComicArt.armSize)
        cape = look.cape.map { SKSpriteNode(texture: $0, size: ComicArt.capeSize) }
        // Real (PNG) faces get a bigger head than the generated ones, raised so it still sits on the shoulders.
        // The size follows the face's height; its width follows the photo's proportions (never squashed).
        // Photo faces are drawn at `photoFaceScale` of their full size so they don't tower over the body.
        let faceSide = profile.isPlaceholder ? Self.generatedFaceSide : Self.photoFaceSide
        let faceH = profile.isPlaceholder ? faceSide : faceSide * Self.photoFaceScale
        let texSize = profile.face.size()
        let aspect = texSize.height > 0 ? texSize.width / texSize.height : 1
        let raise = max(0, faceH - Self.generatedFaceSide) / 2
        face = SKSpriteNode(texture: profile.face, size: CGSize(width: faceH * aspect, height: faceH))
        face.position = CGPoint(x: 0, y: raise * 0.8)
        headTop = 186 + raise * 0.8 + faceH * 0.47
        shield = SKSpriteNode(texture: ComicArt.shield(shieldKind), size: ComicArt.shieldSize)
        super.init()

        // All parts share the pirate's z: their layering comes only from the child order (see `arrangeLayers`),
        // so SpriteKit draws each pirate in one piece and parts of different figures can never interleave.
        addChild(body)
        if let cape {
            cape.anchorPoint = CGPoint(x: 0.5, y: 0.97)
            cape.position = CGPoint(x: 0, y: 132)
            body.addChild(cape)
        }
        for (leg, x) in [(legL, -15.0), (legR, 15.0)] {
            leg.anchorPoint = CGPoint(x: 0.5, y: 0.95)
            leg.position = CGPoint(x: x, y: 54)
            body.addChild(leg)
        }
        // Long costumes (dresses) reach down over the legs; the waist stays where a shirt's is.
        torso.anchorPoint = CGPoint(x: 0.5, y: 0.04)
        torso.position = CGPoint(x: 0, y: 40 - (look.torsoSize.height - ComicArt.torsoSize.height) * 0.96)
        body.addChild(torso)
        for (arm, x) in [(armL, -38.0), (armR, 38.0)] {
            arm.anchorPoint = CGPoint(x: 0.5, y: 0.9)
            arm.position = CGPoint(x: x, y: 122)
            body.addChild(arm)
        }
        head.position = CGPoint(x: 0, y: 186)
        body.addChild(head)
        head.addChild(face)
        // Every pirate wears a hat. On PNG faces it's scaled to the bigger head and sits on top of the cut-out
        // (the face image fills the sprite's height, so its top is just under the sprite's top edge).
        let hat = SKSpriteNode(texture: look.hat, size: look.hatSize)
        if let brim = look.hatBrim {
            // Costume hats: the brim line (a fraction of the texture height) sits a little below the head's top.
            let hatScale = profile.isPlaceholder ? 1 : faceH / Self.generatedFaceSide * Self.photoHatScale * min(1.25, max(0.85, aspect))
            hat.setScale(hatScale)
            hat.anchorPoint = CGPoint(x: 0.5, y: brim)
            let faceTop = face.position.y + faceH * (profile.isPlaceholder ? 0.4 : 0.47)
            hat.position = CGPoint(x: 0, y: faceTop - faceH * 0.16)
        } else if profile.isPlaceholder {
            hat.position = CGPoint(x: 0, y: 58)
        } else {
            let hatScale = faceH / Self.generatedFaceSide * Self.photoHatScale * min(1.25, max(0.85, aspect))
            hat.setScale(hatScale)
            let faceTop = face.position.y + faceH * 0.47
            hat.position = CGPoint(x: 0, y: faceTop - ComicArt.hatSize.height * hatScale * 0.2)
        }
        head.addChild(hat)

        // Props: something in the right hand, maybe a shield on the left arm, a chest to carry, a fishing line.
        rightHand.position = CGPoint(x: 0, y: Self.handY)
        armR.addChild(rightHand)
        instrument.isHidden = true
        body.addChild(instrument)
        shield.position = CGPoint(x: 0, y: Self.handY + 8)
        shield.setScale(1.1)
        shield.isHidden = item != .swordShield
        armL.addChild(shield)
        chest.anchorPoint = CGPoint(x: 0.5, y: 0)
        chest.position = CGPoint(x: 0, y: headTop - 10)
        chest.setScale(1.3)
        chest.isHidden = true
        body.addChild(chest)
        line.strokeColor = NSColor(white: 0.15, alpha: 1)
        line.lineWidth = 2.5
        line.isHidden = true
        addChild(line)
        hooked.isHidden = true
        hooked.zRotation = .pi / 2
        addChild(hooked)
        arrangeLayers()
    }

    /// Back to front: legs, torso, instrument (when held against the body), arms without anything, the head
    /// (face, then the hat in front of it), a carried chest, an instrument under the chin, and arms holding
    /// something (or stretched alongside the head in a handstand) in front of everything.
    private var layerKey = -1
    private func arrangeLayers(handstand: Bool = false, violin: Bool = false) {
        let leftFront = handstand || !shield.isHidden
        let rightFront = handstand || !rightHand.isHidden
        let key = (leftFront ? 1 : 0) | (rightFront ? 2 : 0) | (violin ? 4 : 0)
        guard key != layerKey else { return }
        layerKey = key
        var order: [SKNode] = (cape.map { [$0] } ?? []) + [legL, legR, torso]
        if !violin { order.append(instrument) }
        if !leftFront { order.append(armL) }
        if !rightFront { order.append(armR) }
        order += [head, chest]
        if violin { order.append(instrument) }
        if leftFront { order.append(armL) }
        if rightFront { order.append(armR) }
        for part in order {
            part.removeFromParent()
            body.addChild(part)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Picks a different dance move (drinking only for pirates who carry a bottle, or sometimes anyway).
    func randomizeMove() {
        guard lockedMove == nil else { return }
        var options = costume.moves.filter { $0 != move && ($0 != .drink || item == .bottle || Int.random(in: 0..<4) == 0) }
        options.shuffle()
        want(options[0])
    }

    /// Switches to `next` once the current move has run its course.
    func want(_ next: Move) {
        guard lockedMove == nil else { return }
        if beatNow - moveSince < Self.moveBeats { nextMove = next } else { move = next }
    }

    /// Drops whatever antic state the pirate had (used when the stage takes the pirate elsewhere).
    func clearAntics() {
        antic = nil
        mount = nil
        aloft = false
        inConga = false
        holdsOverhead = false
        carriesChest = false
        hooked.isHidden = true
        if pose != .walk && pose != .climb { pose = .dance }
    }

    /// Pulls a fish out of the water on the fishing line (shows it on the hook and reels it in).
    func catchFish() {
        guard pose == .fish else { return }
        hooked.texture = ComicArt.fish(Int.random(in: 0..<4))
        hooked.isHidden = false
        let start = fishDepth
        run(SKAction.sequence([
            SKAction.customAction(withDuration: 0.8) { node, t in
                (node as? PirateNode)?.fishDepth = start * (1 - CGFloat(t) / 0.8 * 0.85)
            },
            SKAction.wait(forDuration: 0.6),
            SKAction.run { [weak self] in
                self?.hooked.isHidden = true
                self?.fishDepth = start
            },
        ]), withKey: "reel")
    }

    /// Advances walking toward `walkTarget`. Returns true while moving.
    @discardableResult
    func step(dt: CGFloat) -> Bool {
        guard let target = walkTarget else { return false }
        let dx = target.x - position.x, dy = target.y - position.y
        let dist = hypot(dx, dy)
        let stepLen = walkSpeed * dt
        if dist <= stepLen {
            position = target
            walkTarget = nil
            if pose == .walk { pose = .dance }
            let done = onArrive
            onArrive = nil
            done?()
            return false
        }
        position.x += dx / dist * stepLen
        position.y += dy / dist * stepLen
        if abs(dx) > 1 { facing = dx > 0 ? 1 : -1 }
        if pose == .dance { pose = .walk }
        return true
    }

    /// Beat-synced body animation. `beat` is the continuous beat position.
    func animate(beat rawBeat: Double, energy: Float, kick: Float) {
        let b = rawBeat + groove
        let p = b - floor(b)
        beatNow = b
        if let next = nextMove, b - moveSince >= Self.moveBeats {
            nextMove = nil
            move = next
        }
        let playing = musicSet(beat: b).playing
        let e = CGFloat(0.35 + 0.65 * min(1, max(0, energy)))
        var bodyY: CGFloat = 0, bodyX: CGFloat = 0, bodyRot: CGFloat = 0
        var sx: CGFloat = 1, sy: CGFloat = 1
        var armLR: CGFloat = 0.2, armRR: CGFloat = -0.2
        var legLR: CGFloat = 0, legRR: CGFloat = 0
        var headRot: CGFloat = 0, headY: CGFloat = 186
        var tool: String? = switch item {
        case .none: nil
        case .sword, .swordShield: "sword"
        case .bottle: "bottle"
        case .pistol: "pistol"
        case .machete: "machete"
        case .shovel: "shovel"
        case .candle: "candle"
        case .instrument: playing && currentInstrument(beat: b).portable ? currentInstrument(beat: b).rawValue : nil
        }
        var toolRot: CGFloat? // world-ish angle for the tool (nil = follows the arm)
        let twoPi = CGFloat.pi * 2
        let cb = CGFloat(b), cp = CGFloat(p)

        /// Rotate the body by `angle` around a pivot (in pirate coordinates) instead of around the feet.
        func pivot(_ angle: CGFloat, around c: CGPoint) {
            bodyRot = angle
            bodyX += c.x - (c.x * cos(angle) - c.y * sin(angle))
            bodyY += c.y - (c.x * sin(angle) + c.y * cos(angle))
        }

        // How far upside down: a handstand rolls over in one beat, holds for six and rolls back, every eight
        // beats; switching to another move rolls back first.
        var stand: CGFloat = 0
        if pose == .dance, !holdsOverhead, !playing {
            if move == .handstand {
                let from = handstandFrom ?? b
                handstandFrom = from
                let u = (b - from).truncatingRemainder(dividingBy: 8)
                stand = CGFloat(u < 1 ? u : (u < 7 ? 1 : 8 - u))
            } else if var out = handstandOut {
                let from = out.from ?? b
                out.from = from
                handstandOut = out
                let t = CGFloat(b - from)
                stand = t < 1 ? out.level * (1 - t) : 0
                if t >= 1 { handstandOut = nil }
            }
        } else {
            handstandOut = nil
        }
        stand = stand * stand * (3 - 2 * stand)
        handstandLevel = stand
        var armStretch: CGFloat = 1

        switch pose {
        case .dance where (move == .handstand && !playing) || stand > 0:
            // Roll forward onto straight, stretched arms (the head tucked in between), legs together and
            // still in the air. Whatever is lowest rests on the ground, so it rolls over smoothly.
            let tuck: CGFloat = 0 // the head stays well away from the body; the arms stretch instead
            headY = 186 - tuck
            let topY = headTop - tuck
            let shoulderY: CGFloat = 122, armLen: CGFloat = 63
            armStretch = 1 + (min(3.4, max(1, (topY + 4 - shoulderY) / armLen)) - 1) * stand
            let armUp = 0.2 + (.pi - 0.5) * stand // straight, a little apart, so they show beside the head
            armLR = armUp; armRR = -armUp
            legLR = 0.06 * stand; legRR = -0.06 * stand
            let angle = -.pi * stand
            bodyRot = angle
            let reach = armLen * armStretch
            let points = [CGPoint(x: -15, y: 0), CGPoint(x: 15, y: 0), CGPoint(x: 0, y: topY),
                          CGPoint(x: -38 + reach * sin(armUp), y: shoulderY - reach * cos(armUp)),
                          CGPoint(x: 38 - reach * sin(armUp), y: shoulderY - reach * cos(armUp))]
            let lowest = points.map { $0.x * sin(angle) + $0.y * cos(angle) }.min() ?? 0
            let hold = stand > 0.99 ? 4 * abs(sin(.pi * cb)) * e : 0
            bodyY = -lowest + hold
            tool = nil
        case .walk where inConga:
            congaStep(b, e, &armLR, &armRR, &legLR, &legRR, &bodyRot, &bodyY, &headRot)
            tool = nil
        case .walk:
            let s = sin(twoPi * cb)
            legLR = 0.5 * s; legRR = -0.5 * s
            armLR = -0.6 * s; armRR = 0.6 * s
            bodyY = abs(s) * 8
            headRot = 0.05 * s
        case .climb:
            let s = sin(.pi * cb)
            armLR = .pi - 0.4 + 0.4 * s; armRR = -.pi + 0.4 + 0.4 * s
            legLR = 0.4 * s; legRR = -0.4 * s
            bodyY = abs(s) * 6
            tool = nil
        case .air:
            armLR = 2.4; armRR = -2.4
            legLR = -0.5; legRR = 0.5
            sy = 1.06; sx = 0.95
        case .ride:
            // Sitting on someone's shoulders, waving.
            legLR = -1.1; legRR = 1.1
            let s = sin(twoPi * cb)
            armLR = 2.6 + 0.3 * s; armRR = -2.6 + 0.3 * s
            headRot = 0.1 * s
        case .dig:
            // Shovel in, lean, throw the sand over the shoulder: one dig per beat.
            tool = "shovel"
            let push = cp < 0.5 ? cp * 2 : 1 - (cp - 0.5) * 2
            bodyRot = -0.25 - 0.25 * push
            armRR = -0.9 - 0.7 * (1 - push); armLR = -1.0 - 0.6 * (1 - push)
            legLR = 0.25; legRR = -0.15
            bodyY = -6 * push
            toolRot = -0.2 + 0.6 * (1 - push)
        case .fish:
            tool = "rod"
            armRR = -1.3 + 0.08 * sin(.pi * cb); armLR = -1.1
            bodyRot = 0.05 * sin(.pi * cb)
            bodyY = abs(sin(.pi * cb)) * 4
            toolRot = 0.55 + (action(forKey: "reel") != nil ? 0.5 : 0)
        case .duel:
            // Slash on every beat, guard in between.
            tool = item == .sword || item == .swordShield || item == .machete ? tool : "sword"
            let slash = pow(1 - cp, 3)
            armRR = -0.6 - 2.0 * slash; armLR = 0.8
            bodyRot = -0.12 * slash
            legLR = 0.35; legRR = -0.35
            bodyY = 6 * slash
        case .push:
            armLR = -1.5; armRR = -1.5
            bodyRot = -0.25
            legLR = 0.4; legRR = -0.3
            tool = nil
        case .aim:
            // Pistol held out straight, the other hand on the hip; a little recoil on every beat.
            tool = "pistol"
            let kick = pow(1 - cp, 4)
            armRR = -1.45 - 0.35 * kick; armLR = 0.5
            bodyRot = 0.06 * kick
            legLR = 0.3; legRR = -0.25
        case .dance where playing && !holdsOverhead:
            let inst = currentInstrument(beat: b)
            tool = inst.rawValue
            let s = sin(.pi * cb), half = CGFloat((b * 2) - floor(b * 2))
            bodyY = abs(s) * 8 * e
            headRot = 0.1 * s
            legLR = 0.12 * s; legRR = -0.12 * s
            switch inst {
            case .accordion:
                // Squeeze on the beat, pull open in between.
                let open = 0.5 + 0.5 * cos(twoPi * cp)
                armLR = 0.55 + 0.5 * open; armRR = -armLR
                if !instrument.isHidden { instrument.xScale = 0.75 + 0.35 * open }
                bodyRot = 0.06 * s
            case .guitar:
                armLR = 1.1 + 0.05 * s
                armRR = 0.35 + 0.3 * pow(1 - half, 2)
                bodyRot = -0.05 + 0.05 * s
            case .violin:
                armLR = -2.0
                armRR = -1.25 + 0.45 * sin(.pi * cb)
                toolRot = 1.4 - 0.15 * sin(.pi * cb)
                headRot = -0.2
            case .cello:
                armLR = -1.8
                armRR = -0.25 + 0.35 * sin(.pi * cb)
                toolRot = 1.55
                bodyRot = -0.08 + 0.04 * s
            case .piano:
                let hit = pow(1 - half, 3)
                let left = Int(floor(b * 2)) % 2 == 0
                armLR = -1.25 + 0.2 * hit * (left ? 1 : 0)
                armRR = -0.95 + 0.2 * hit * (left ? 0 : 1)
                headRot = 0.15 * s
                bodyRot = 0.06 * s
            }
            playNotes(beat: b, energy: energy)
        case .dance:
            switch move {
            case .hop:
                bodyY = 46 * e * sin(.pi * cp)
                let land = max(0, 1 - cp * 5)
                sy = 1 - 0.18 * e * land; sx = 1 + 0.14 * e * land
                armLR = 0.4 + 1.6 * e * sin(.pi * cp); armRR = -armLR
                legLR = -0.2 * sin(.pi * cp); legRR = -legLR
            case .sway:
                let s = sin(.pi * cb)
                bodyRot = 0.16 * e * s
                bodyY = abs(s) * 10 * e
                armLR = 0.6 - 0.8 * s * e; armRR = -0.6 - 0.8 * s * e
                headRot = -0.1 * s
            case .armsUp:
                let s = sin(twoPi * cb)
                armLR = .pi * 0.85 + 0.35 * s; armRR = -.pi * 0.85 + 0.35 * s
                bodyY = abs(sin(.pi * cp)) * 18 * e
                bodyRot = 0.06 * s
            case .headbang:
                let nod = pow(1 - cp, 2)
                headRot = -0.35 * e * nod * facing
                headY = 186 - 12 * nod * e
                bodyRot = -0.1 * e * nod
                sy = 1 - 0.06 * nod
                armLR = 0.3 + 0.6 * nod * e; armRR = -armLR
            case .twist:
                let s = sin(.pi * cb)
                bodyRot = 0.12 * s * e
                legLR = 0.35 * s; legRR = 0.35 * s
                armLR = 1.2 + 0.6 * s; armRR = -1.2 + 0.6 * s
                bodyY = abs(s) * 8
                sx = 1 - 0.08 * abs(s)
            case .salto:
                // A backflip every two beats: crouch, jump, flip, land.
                let u = CGFloat((b / 2) - floor(b / 2))
                if u < 0.15 {
                    let k = u / 0.15
                    sy = 1 - 0.15 * sin(.pi * k); sx = 1 + 0.1 * sin(.pi * k)
                    armLR = -0.5; armRR = 0.5
                } else if u < 0.8 {
                    let k = (u - 0.15) / 0.65
                    let ease = k * k * (3 - 2 * k)
                    bodyY = 150 * e * sin(.pi * k)
                    pivot(twoPi * ease, around: CGPoint(x: 0, y: 120))
                    armLR = 2.2; armRR = -2.2
                    legLR = -0.9 * sin(.pi * k); legRR = legLR
                } else {
                    let k = (u - 0.8) / 0.2
                    sy = 1 - 0.12 * (1 - k); sx = 1 + 0.08 * (1 - k)
                    armLR = 2.6 * (1 - k) + 0.4 * k; armRR = -armLR
                }
            case .hiphop:
                // Bounce on the half beats, running-man legs, pumping arms.
                let half = CGFloat((b * 2) - floor(b * 2))
                bodyY = -14 * e * pow(1 - half, 2) + 8
                let s = sin(.pi * cb)
                legLR = 0.6 * s; legRR = -0.6 * s
                armLR = 1.4 + 0.7 * s; armRR = -1.4 + 0.7 * s
                headRot = 0.12 * sin(twoPi * cb) * facing
                headY = 186 - 8 * pow(1 - half, 2)
                bodyRot = -0.08 * s
            case .handstand:
                break // handled above
            case .drink:
                // Swig on beats 1–2 of every four, sway otherwise.
                tool = "bottle"
                let u = CGFloat((b / 4) - floor(b / 4))
                let s = sin(.pi * cb)
                if u < 0.5 {
                    let k = sin(.pi * u * 2)
                    armRR = -0.4 - 2.3 * k
                    headRot = 0.18 * k
                    toolRot = 0.2 + 1.9 * k
                    bodyRot = 0.06 * k
                } else {
                    bodyRot = 0.12 * s * e
                    armRR = -0.5 + 0.2 * s
                    toolRot = 0
                }
                armLR = 0.5 - 0.5 * s * e
                bodyY = abs(s) * 6 * e
            case .raiseRoof:
                // Flat palms push the ceiling up twice per beat pair, knees bending in between.
                let push = pow(sin(.pi * cp), 0.6)
                armLR = 2.05 + 0.75 * push; armRR = -armLR
                armStretch = 1 + 0.18 * push
                sy = 0.93 + 0.1 * push; sx = 1.05 - 0.06 * push
                legLR = -0.22 * (1 - push); legRR = 0.22 * (1 - push)
                bodyRot = 0.07 * sin(.pi * cb / 2)
                headRot = -0.08 * sin(.pi * cb / 2)
                tool = nil
            case .wave:
                // One wave running through the whole crew from left to right: everyone throws up their arms as
                // it passes (a pirate's place in the picture sets when).
                let u = b / 4 - Double(position.x) / 1920
                let w = CGFloat(u - floor(u))
                let up = w < 0.4 ? sin(.pi * w / 0.4) : 0
                armLR = 0.3 + 2.6 * up; armRR = -armLR
                bodyY = 60 * e * up * up + 4 * abs(sin(.pi * cb)) * (1 - up)
                sy = 1 + 0.1 * up - (w < 0.1 ? 0.1 * (1 - w / 0.1) : 0); sx = 2 - sy
                headRot = 0.08 * sin(.pi * cb) * (1 - up)
                tool = nil
            case .robot:
                // Snaps from one stiff pose to the next on every half beat and holds it.
                let poses: [(CGFloat, CGFloat, CGFloat, CGFloat)] = [
                    (1.57, -0.2, 0.2, 0), (1.57, -1.57, 0, 0.06), (3.0, -1.57, -0.2, 0), (0.2, -1.57, -0.2, -0.06),
                    (0.2, -3.0, 0.2, 0), (1.57, -3.0, 0, 0.06), (2.6, -0.5, 0.25, 0), (0.5, -2.6, -0.25, -0.06),
                ]
                let step = Int(floor(b * 2)), half = CGFloat(b * 2 - floor(b * 2))
                let from = poses[((step - 1) % 8 + 8) % 8], to = poses[(step % 8 + 8) % 8]
                let k = min(1, half / 0.22)
                armLR = from.0 + (to.0 - from.0) * k; armRR = from.1 + (to.1 - from.1) * k
                headRot = from.2 + (to.2 - from.2) * k; bodyRot = from.3 + (to.3 - from.3) * k
                bodyY = 5 * max(0, 1 - half * 5)
                legLR = step % 2 == 0 ? 0.15 : 0; legRR = step % 2 == 0 ? 0 : -0.15
                tool = nil
            case .worm:
                // Flat on the floor, a wave rolling through: chest up, then feet up, creeping along and back.
                let s = sin(twoPi * cb / 2)
                let lie: CGFloat = -.pi / 2
                bodyRot = lie + 0.3 * s * e
                let creep = 45 * sin(CGFloat(b / 8) * twoPi)
                bodyX = -headTop / 2 + creep
                // Keeps the lower end (head or feet) on the ground.
                bodyY = 46 + headTop * 0.5 * (1 - cos(0.3 * s * e)) + max(0, -sin(bodyRot - lie)) * headTop
                armLR = 2.4 - 0.5 * s; armRR = -2.4 - 0.5 * s
                legLR = 0.5 * s; legRR = 0.5 * s
                headRot = 0.5 - 0.3 * s
                tool = nil
            case .moonwalk:
                // Glides backwards for four beats, spins round, glides back.
                let u = CGFloat(b / 4 - floor(b / 4))
                let back = Int(floor(b / 4)) % 2 != 0
                let glide = 75 - 150 * u
                bodyX = back ? -glide : glide
                sx = back ? -1 : 1
                let s = sin(.pi * cb)
                bodyRot = (back ? -1 : 1) * 0.1
                legLR = 0.45 * s; legRR = -0.45 * s
                armLR = 0.5 + 0.35 * s; armRR = -0.5 + 0.35 * s
                headRot = -0.06 - 0.06 * abs(s)
                bodyY = 3 * abs(s)
                tool = nil
            case .swim:
                // Floats off the ground doing the front crawl, feet paddling.
                bodyY = 34 + 16 * sin(.pi * cb / 2)
                bodyRot = -0.55 + 0.12 * sin(.pi * cb)
                let turn = (cb / 2 - floor(cb / 2)) * twoPi
                armLR = turn; armRR = turn + .pi
                let kick = sin(twoPi * cb * 1.5)
                legLR = 0.4 * kick; legRR = -0.4 * kick
                headRot = 0.4 + 0.15 * sin(.pi * cb)
                tool = nil
            case .noodleArms:
                // Rubber arms: long and floppy, waving one after the other.
                armLR = 1.6 + 1.0 * sin(.pi * cb); armRR = -1.6 + 1.0 * sin(.pi * cb - 1.1)
                armStretch = 1.35 + 0.3 * sin(.pi * cb * 2)
                bodyRot = 0.14 * sin(.pi * cb / 2)
                bodyX = 16 * sin(.pi * cb / 2)
                sy = 1 + 0.06 * sin(twoPi * cb); sx = 2 - sy
                headRot = -0.2 * sin(.pi * cb / 2)
                legLR = 0.15 * sin(.pi * cb); legRR = 0.15 * sin(.pi * cb)
                tool = nil
            case .conga:
                congaStep(b, e, &armLR, &armRR, &legLR, &legRR, &bodyRot, &bodyY, &headRot)
                tool = nil
            }
            // Kick punch: tiny squash on every detected kick.
            let k = CGFloat(kick)
            sy *= 1 - 0.05 * k; sx *= 1 + 0.04 * k
        }

        // Holding something over the head: arms straight up (walking or not).
        if holdsOverhead && (pose == .dance || pose == .walk) {
            armLR = .pi - 0.25; armRR = -.pi + 0.25
            if pose == .dance { bodyRot = 0; bodyX = 0; bodyY = min(bodyY, 10) }
            tool = nil
        }

        // Moving between states (another move, starting to walk, landing, …): glide from the pose shown
        // last frame into the new one instead of snapping.
        var target = [bodyX, bodyY, bodyRot, sx, sy, armLR, armRR, legLR, legRR, headRot, headY, armStretch]
        let stateKey = "\(pose) \(move) \(holdsOverhead) \(tool ?? "-")"
        let now = CACurrentMediaTime()
        if stateKey != lastStateKey {
            if !lastStateKey.isEmpty, shownPose.count == target.count { blendFrom = shownPose; blendStart = now }
            // Jumps are fast: snap into and out of the air pose almost at once.
            blendDuration = pose == .air || lastStateKey.hasPrefix("air") ? 0.08 : Self.blendTime
            lastStateKey = stateKey
        }
        if var from = blendFrom {
            let t = CGFloat((now - blendStart) / blendDuration)
            if t >= 1 {
                blendFrom = nil
            } else {
                // Rotations take the short way round (a finished salto is a full turn, not a turn back).
                for i in [2, 5, 6, 7, 8, 9] {
                    from[i] = target[i] + remainder(from[i] - target[i], 2 * .pi)
                }
                let k = t * t * (3 - 2 * t)
                target = zip(from, target).map { $0 + ($1 - $0) * k }
            }
        }
        shownPose = target
        bodyX = target[0]; bodyY = target[1]; bodyRot = target[2]; sx = target[3]; sy = target[4]
        armLR = target[5]; armRR = target[6]; legLR = target[7]; legRR = target[8]
        headRot = target[9]; headY = target[10]; armStretch = target[11]

        body.position = CGPoint(x: bodyX * facing, y: bodyY)
        body.zRotation = bodyRot * facing
        body.xScale = sx * facing
        body.yScale = sy
        armL.zRotation = -armLR
        armR.zRotation = -armRR
        armL.yScale = armStretch
        armR.yScale = armStretch
        legL.zRotation = legLR
        legR.zRotation = legRR
        head.zRotation = headRot
        head.position.y = headY

        showTool(tool)
        if let toolRot {
            // In body space: undo the arm's rotation.
            rightHand.zRotation = toolRot - armR.zRotation
        } else if tool == "bottle" {
            rightHand.zRotation = -armR.zRotation - body.zRotation * facing // stays upright
        }
        shield.zRotation = -armL.zRotation
        shield.isHidden = item != .swordShield || pose == .climb || holdsOverhead || pose == .dig || pose == .fish || stand > 0
        // Upside down the arms run along the (big) head, so they go in front of it.
        arrangeLayers(handstand: stand > 0.3, violin: !instrument.isHidden && shownTool == Instrument.violin.rawValue)
        updateLine()
    }

    /// Step, step, step, kick: hands forward on the next one's shoulders, the kick changing sides every bar.
    private func congaStep(_ b: Double, _ e: CGFloat, _ armL: inout CGFloat, _ armR: inout CGFloat, _ legL: inout CGFloat,
                           _ legR: inout CGFloat, _ rot: inout CGFloat, _ y: inout CGFloat, _ head: inout CGFloat) {
        let inBar = Int(floor(b)) % 4, p = CGFloat(b - floor(b)), left = Int(floor(b / 4)) % 2 == 0
        armL = -1.35; armR = -1.6
        let s = sin(.pi * CGFloat(b))
        rot = 0.09 * s
        head = -0.1 * s
        if inBar == 3 {
            let k = sin(.pi * p)
            if left { legL = -1.2 * k } else { legR = 1.2 * k }
            rot = (left ? -0.16 : 0.16) * k
            y = 26 * e * k
        } else {
            legL = 0.35 * s; legR = -0.35 * s
            y = 8 * abs(s)
        }
    }

    private func showTool(_ tool: String?) {
        guard tool != shownTool else { return }
        // Swapping one item for another: the old one is tossed over the shoulder.
        if let old = shownTool, tool != nil, old != tool { throwAway(instrument.isHidden ? rightHand : instrument) }
        shownTool = tool
        rightHand.isHidden = tool == nil
        rightHand.zRotation = 0
        let inst = tool.flatMap(Instrument.init(rawValue:))
        instrument.isHidden = inst == nil
        if let inst {
            showInstrument(inst)
            pullOut(into: instrument)
            return
        }
        switch tool {
        case "sword":
            rightHand.texture = ComicArt.sword()
            rightHand.size = ComicArt.swordSize
            rightHand.anchorPoint = CGPoint(x: 0.5, y: 0.12)
            rightHand.zRotation = -1.3
        case "bottle":
            rightHand.texture = ComicArt.bottle()
            rightHand.size = ComicArt.bottleSize
            rightHand.anchorPoint = CGPoint(x: 0.5, y: 0.35)
        case "shovel":
            rightHand.texture = ComicArt.shovel()
            rightHand.size = ComicArt.shovelSize
            rightHand.anchorPoint = CGPoint(x: 0.5, y: 0.85)
        case "pistol":
            rightHand.texture = ComicArt.pistol()
            rightHand.size = ComicArt.pistolSize
            rightHand.anchorPoint = CGPoint(x: 0.5, y: 0.15)
            rightHand.zRotation = -1.3
        case "machete":
            rightHand.texture = ComicArt.machete()
            rightHand.size = ComicArt.macheteSize
            rightHand.anchorPoint = CGPoint(x: 0.5, y: 0.1)
            rightHand.zRotation = -1.3
        case "candle":
            rightHand.texture = ComicArt.graveCandle()
            rightHand.size = ComicArt.graveCandleSize
            rightHand.anchorPoint = CGPoint(x: 0.5, y: 0.6)
        case "rod":
            rightHand.texture = ComicArt.fishingRod()
            rightHand.size = ComicArt.rodSize
            rightHand.anchorPoint = CGPoint(x: 0.03, y: 0.27)
        default:
            break
        }
        if tool != nil { pullOut(into: rightHand) }
    }

    /// Puts `inst` against the body (in body space, facing right) and the bow, if any, in the right hand.
    private func showInstrument(_ inst: Instrument) {
        instrument.setScale(1)
        switch inst {
        case .accordion:
            instrument.texture = ComicArt.accordion(); instrument.size = ComicArt.accordionSize
            instrument.anchorPoint = CGPoint(x: 0.5, y: 0.5)
            instrument.position = CGPoint(x: 0, y: 96); instrument.zRotation = 0
        case .guitar:
            instrument.texture = ComicArt.guitar(); instrument.size = ComicArt.guitarSize
            instrument.anchorPoint = CGPoint(x: 0.5, y: 0.25)
            instrument.position = CGPoint(x: 0, y: 82); instrument.zRotation = 1.05 // neck back, toward the fretting hand
        case .violin:
            instrument.texture = ComicArt.violin(); instrument.size = ComicArt.violinSize
            instrument.anchorPoint = CGPoint(x: 0.5, y: 0.2)
            instrument.position = CGPoint(x: -10, y: 128); instrument.zRotation = -1.25
        case .cello:
            instrument.texture = ComicArt.violin(cello: true); instrument.size = ComicArt.celloSize
            instrument.anchorPoint = CGPoint(x: 0.5, y: 0)
            instrument.position = CGPoint(x: 48, y: -4); instrument.zRotation = 0.2
        case .piano:
            instrument.texture = ComicArt.piano(); instrument.size = ComicArt.pianoSize
            instrument.anchorPoint = CGPoint(x: 0.05, y: 0)
            instrument.position = CGPoint(x: 40, y: 0); instrument.zRotation = 0
            instrument.setScale(1.25)
        }
        rightHand.isHidden = !inst.bowed
        if inst.bowed {
            rightHand.texture = ComicArt.bow()
            rightHand.size = ComicArt.bowSize
            rightHand.anchorPoint = CGPoint(x: 0.5, y: 0.08)
        }
    }

    /// A musician's sets: which one it is, and whether it's being played (rather than the break after it).
    /// Musicians are offset by whole bars, so they don't all put their instruments away together.
    private func musicSet(beat: Double) -> (index: Int, playing: Bool) {
        guard item == .instrument else { return (0, false) }
        let cycle = Self.instrumentBeats + Self.restBeats
        let shifted = beat + Double(profile.seed % 12) * 4
        let n = floor(shifted / cycle)
        return (Int(n), shifted - n * cycle < Self.instrumentBeats)
    }

    /// Which instrument a musician plays right now: a different one each set.
    private func currentInstrument(beat: Double) -> Instrument {
        let all = Instrument.allCases
        let n = musicSet(beat: beat).index
        let step = 1 + Int(profile.seed % UInt64(all.count - 1)) // never a multiple of 5, so it always changes
        let i = (Int(profile.seed / 7 % UInt64(all.count)) + n * step) % all.count
        return all[(i + all.count) % all.count]
    }

    /// While playing, music notes rise from the instrument (more of them when the music is loud).
    private func playNotes(beat: Double, energy: Float) {
        let tick = Int(floor(beat * 2))
        guard tick != lastNoteTick else { return }
        let first = lastNoteTick == Int.min
        lastNoteTick = tick
        guard !first, let parent, !instrument.isHidden, instrument.alpha > 0.5 else { return }
        let count = energy > 0.65 ? 2 : (Double.random(in: 0...1) < 0.75 ? 1 : 0)
        let s = abs(xScale)
        let from = parent.convert(CGPoint(x: 0, y: instrument.size.height * 0.4), from: instrument)
        for i in 0..<count {
            let note = SKSpriteNode(texture: ComicArt.note(Int.random(in: 0..<4)), size: ComicArt.noteSize)
            note.color = ComicArt.noteColors.randomElement()!
            note.colorBlendFactor = 1
            note.position = from + CGPoint(x: .random(in: -20...20) * s, y: 0)
            note.zPosition = zPosition + 0.9
            note.setScale(0.3 * s)
            note.zRotation = .random(in: -0.3...0.3)
            parent.addChild(note)
            let drift = CGFloat.random(in: -90...90) * s, rise = CGFloat.random(in: 150...240) * s
            let wobble = SKAction.customAction(withDuration: 1.6) { n, t in
                let u = CGFloat(t) / 1.6
                n.position = from + CGPoint(x: drift * u + 18 * s * sin(u * 9), y: rise * u)
            }
            note.run(SKAction.sequence([
                SKAction.wait(forDuration: Double(i) * 0.12),
                SKAction.group([
                    wobble,
                    SKAction.scale(to: CGFloat.random(in: 0.7...1.0) * s, duration: 0.3),
                    SKAction.sequence([SKAction.wait(forDuration: 1.0), SKAction.fadeOut(withDuration: 0.6)]),
                ]),
                SKAction.removeFromParent(),
            ]))
        }
    }

    /// A copy of the held item flies off backwards, spinning, and fades away.
    private func throwAway(_ held: SKSpriteNode) {
        guard let parent, !held.isHidden, let texture = held.texture else { return }
        let s = abs(xScale)
        let junk = SKSpriteNode(texture: texture, size: held.size)
        junk.anchorPoint = CGPoint(x: 0.5, y: 0.5)
        junk.position = parent.convert(CGPoint(x: held.size.width * (0.5 - held.anchorPoint.x), y: held.size.height * (0.5 - held.anchorPoint.y)), from: held)
        junk.setScale(s)
        junk.xScale *= facing
        junk.zRotation = held.zRotation * facing
        junk.zPosition = zPosition + 0.5
        parent.addChild(junk)
        let dx = -facing * .random(in: 120...200) * s
        junk.run(SKAction.sequence([
            SKAction.group([
                SKAction.sequence([
                    SKAction.moveBy(x: dx / 2, y: 140 * s, duration: 0.3).withTiming(.easeOut),
                    SKAction.moveBy(x: dx / 2, y: -240 * s, duration: 0.4).withTiming(.easeIn),
                ]),
                SKAction.rotate(byAngle: facing * 3 * .pi, duration: 0.7),
                SKAction.sequence([SKAction.wait(forDuration: 0.4), SKAction.fadeOut(withDuration: 0.3)]),
            ]),
            SKAction.removeFromParent(),
        ]))
    }

    /// The new item is pulled out from behind the back (at the belt) and travels to where it's held.
    private func pullOut(into held: SKSpriteNode) {
        guard parent != nil, let texture = held.texture else { return }
        let ghost = SKSpriteNode(texture: texture, size: held.size)
        ghost.anchorPoint = held.anchorPoint
        ghost.xScale = facing
        ghost.position = CGPoint(x: -facing * 30, y: 70)
        ghost.zRotation = facing * 1.2
        insertChild(ghost, at: 0) // behind the body while it's drawn
        held.alpha = 0
        let to = convert(.zero, from: held)
        let dur = held === instrument ? 0.4 : 0.25
        ghost.run(SKAction.sequence([
            SKAction.group([SKAction.move(to: to, duration: dur).withTiming(.easeOut),
                            SKAction.rotate(toAngle: held.zRotation * facing, duration: dur)]),
            SKAction.removeFromParent(),
        ]))
        held.run(SKAction.sequence([SKAction.wait(forDuration: dur), SKAction.fadeIn(withDuration: 0.01)]), withKey: "pull")
    }

    /// Fishing line from the rod tip straight down `fishDepth` points.
    private func updateLine() {
        guard pose == .fish, !rightHand.isHidden, shownTool == "rod" else {
            line.isHidden = true
            hooked.isHidden = true
            return
        }
        let tipLocal = CGPoint(x: ComicArt.rodSize.width * 0.97, y: ComicArt.rodSize.height * 0.73)
            - CGPoint(x: ComicArt.rodSize.width * 0.03, y: ComicArt.rodSize.height * 0.27)
        let tip = convert(tipLocal, from: rightHand)
        let end = CGPoint(x: tip.x, y: -fishDepth)
        let path = CGMutablePath()
        path.move(to: tip)
        path.addLine(to: end)
        line.path = path
        line.isHidden = false
        hooked.position = CGPoint(x: end.x, y: end.y - 20)
    }

    // MARK: - Actions

    /// Arc jump to `target` (in the parent's coordinates).
    func jump(to target: CGPoint, height: CGFloat, duration: TimeInterval, spin: Bool = false, completion: (() -> Void)? = nil) {
        removeAction(forKey: "jump")
        walkTarget = nil
        let start = position
        // In a handstand they jump on their hands, staying upside down (switching to the air pose would flip
        // them upright for the jump and back over on landing).
        if !(pose == .dance && handstandLevel > 0.01) { pose = .air }
        if abs(target.x - start.x) > 1 { facing = target.x > start.x ? 1 : -1 }
        let arc = SKAction.customAction(withDuration: duration) { node, t in
            let u = CGFloat(t) / CGFloat(duration)
            node.position = CGPoint(x: start.x + (target.x - start.x) * u,
                                    y: start.y + (target.y - start.y) * u + height * 4 * u * (1 - u))
        }
        var actions: [SKAction] = [arc]
        if spin {
            actions = [SKAction.group([arc, SKAction.rotate(byAngle: -.pi * 2 * facing, duration: duration)])]
        }
        actions.append(SKAction.run { [weak self] in
            guard let self else { return }
            self.zRotation = 0
            self.pose = .dance
            self.moveSince = self.beatNow // after landing, dance a while before the next thing
            completion?()
        })
        run(SKAction.sequence(actions), withKey: "jump")
    }

    var isJumping: Bool { action(forKey: "jump") != nil }
}

extension SKAction {
    func withTiming(_ mode: SKActionTimingMode) -> SKAction {
        timingMode = mode
        return self
    }
}
