import AVFoundation
import AppKit
import DJAnimatorCore
import SpriteKit
import SwiftUI

/// Wires audio → analysis → director → output, and backs the control panel.
@MainActor
final class AppModel: ObservableObject {
    enum SourceKind: String, CaseIterable, Identifiable {
        case system = "System Audio"
        case microphone = "Microphone"
        case demo = "Demo Track"
        var id: String { rawValue }
        /// What the control panel offers (the demo track is for testing only: DJANIMATOR_DEMO=1).
        static let selectable: [SourceKind] = [.system, .microphone]
    }

    /// Remembered between launches (not while the demo is forced for debugging).
    @Published var sourceKind: SourceKind = UserDefaults.standard.string(forKey: "sourceKind").flatMap(SourceKind.init(rawValue:)).flatMap { $0 == .demo ? nil : $0 } ?? .system {
        didSet {
            if ProcessInfo.processInfo.environment["DJANIMATOR_DEMO"] == nil { UserDefaults.standard.set(sourceKind.rawValue, forKey: "sourceKind") }
            if sourceKind != oldValue { startAudio() }
        }
    }
    @Published private(set) var sourceError: String?
    /// The live analysis for the meters. Kept apart from the model so its 20 updates a second only redraw
    /// the meters, not the whole control window.
    let live = LiveMusic()
    @Published private(set) var currentScene = ""
    @Published private(set) var lastReason = ""
    @Published private(set) var sceneIDs: [String] = []
    @Published private(set) var actName = ""
    @Published private(set) var crewCount = 0
    @Published private(set) var faceCount = 0
    @Published private(set) var manifestError: String?
    @Published var autoSwitch = true { didSet { director?.locked = !autoSwitch } }
    /// Seconds per scene for auto-switching; 0 = follow the act.json rules. Converted to bars at the current tempo.
    @Published var sceneSeconds: Double = UserDefaults.standard.double(forKey: "sceneSeconds") {
        didSet { UserDefaults.standard.set(sceneSeconds, forKey: "sceneSeconds"); applySceneLength() }
    }
    @Published var showsStats = false { didSet { output.showsStats = showsStats } }
    /// Lower left of the control window: a live copy of the output.
    @Published var showsPreview = UserDefaults.standard.object(forKey: "showsPreview") as? Bool ?? true {
        didSet { UserDefaults.standard.set(showsPreview, forKey: "showsPreview"); applyBottomBar() }
    }
    /// Lower right of the control window: what Spotify / Music is playing, with transport buttons.
    @Published var showsNowPlaying = UserDefaults.standard.object(forKey: "showsNowPlaying") as? Bool ?? true {
        didSet { UserDefaults.standard.set(showsNowPlaying, forKey: "showsNowPlaying"); applyBottomBar() }
    }
    /// The preview's eye: mirroring stopped (the box stays, without the video).
    /// Mirroring starts off on every launch: macOS asks for the Screen Recording permission only once the eye is clicked.
    @Published var previewPaused = true {
        didSet { applyBottomBar() }
    }
    let preview = OutputPreview()
    let nowPlaying = NowPlaying()
    /// Motion blur on the drop-mode bass punch. Off by default (heavy on laptops).
    /// Off-beat (<): every beat-driven effect runs half a beat later.
    @Published var offBeat = UserDefaults.standard.object(forKey: "offBeat") as? Bool ?? true {
        didSet { UserDefaults.standard.set(offBeat, forKey: "offBeat"); stage.offBeat = offBeat }
    }
    /// Darkens the picture between the beats (bright on every beat); off by default.
    @Published var cornerFade = ProcessInfo.processInfo.environment["DJANIMATOR_CORNER_FADE"] != nil || UserDefaults.standard.object(forKey: "cornerFade") as? Bool ?? false {
        didSet { UserDefaults.standard.set(cornerFade, forKey: "cornerFade"); stage.cornerFade = cornerFade }
    }
    @Published var beatDim = UserDefaults.standard.object(forKey: "beatDim") as? Bool ?? false {
        didSet { UserDefaults.standard.set(beatDim, forKey: "beatDim"); stage.beatDim = beatDim }
    }
    @Published var dropBlur = UserDefaults.standard.object(forKey: "dropBlur") as? Bool ?? false {
        didSet { UserDefaults.standard.set(dropBlur, forKey: "dropBlur"); stage.zoomBlurOn = dropBlur }
    }
    /// The two halves of the control window.
    @Published var showsSoundboard = UserDefaults.standard.object(forKey: "showsSoundboard") as? Bool ?? true {
        didSet { UserDefaults.standard.set(showsSoundboard, forKey: "showsSoundboard") }
    }
    @Published var showsFaces = UserDefaults.standard.object(forKey: "showsFaces") as? Bool ?? true {
        didSet { UserDefaults.standard.set(showsFaces, forKey: "showsFaces") }
    }
    @Published var showsSettings = UserDefaults.standard.object(forKey: "showsSettings") as? Bool ?? true {
        didSet { UserDefaults.standard.set(showsSettings, forKey: "showsSettings") }
    }
    /// Drop mode (⏎): stronger bass punch, beat-switching color wash.
    @Published var dropMode = false {
        didSet {
            guard dropMode != oldValue else { return }
            dropSince = dropMode ? Date() : nil
            stage.setDropMode(dropMode, announce: announceDrop)
        }
    }
    /// When drop mode went on (for the stopwatch on the DROP key).
    @Published private(set) var dropSince: Date?
    /// Ä held (key or mouse): the strobe repeats on every beat.
    @Published private(set) var strobeOn = false
    func setStrobe(_ on: Bool) {
        guard on != strobeOn else { return }
        strobeOn = on
        stage.show.strobeHeld = on
    }
    /// Siren (Ö, toggled): red alarm light with a spinning beacon, on the beat.
    @Published var sirenOn = false {
        didSet {
            guard sirenOn != oldValue else { return }
            sirenSince = sirenOn ? Date() : nil
            stage.show.sirenOn = sirenOn
        }
    }
    /// When the siren went on (for the stopwatch on its key).
    @Published private(set) var sirenSince: Date?
    /// Off while a detected drop switches drop mode on (the stage already reacted to that drop).
    private var announceDrop = true
    /// Bars since drop mode was switched on by a detected drop (nil = off, or switched by hand).
    private var autoDropBars: Int?
    @Published var curtainMode = StageShow.CurtainMode.auto { didSet { stage.show.curtainMode = curtainMode } }
    /// The DJ's name, typed out in front of the closed curtain (edited next to the act picker; set on Return or after 2 s without typing).
    @Published var curtainTitle: String = UserDefaults.standard.string(forKey: "curtainTitleText") ?? "DJ Animator" {
        didSet { UserDefaults.standard.set(curtainTitle, forKey: "curtainTitleText"); applyCurtainTitle() }
    }
    /// Key code of a held Ä (the strobe), so its key-up stops it.
    private var strobeKey: UInt16?
    @Published private(set) var musicDetected = false
    /// Every photo in the faces folder, visible and hidden.
    @Published private(set) var faces: [PirateRoster.Entry] = []
    @Published var outputScreenIndex = 0 { didSet { applyOutput() } }
    @Published var fullscreen = false { didSet { applyOutput() } }
    /// Live FX on the music (hold Y X C V B N M). While on, the original playback is muted and DJ Animator plays
    /// the music itself through the effects. Always starts off.
    @Published var liveFXOn = false { didSet { if liveFXOn != oldValue { applyLiveFX() } } }
    @Published private(set) var liveFXError: String?
    /// Effects held right now (key or mouse), so their keys light up.
    @Published private(set) var heldFX: Set<LiveFX.Effect> = []
    @Published var contentRoot: URL {
        didSet {
            UserDefaults.standard.set(contentRoot.path, forKey: "contentRoot")
            loadAct()
        }
    }

    let bus = EventBus()
    let liveFX = LiveFX()
    private var systemTap: SystemAudioTap?
    /// Which effect each held key code started, so key-up releases it even if modifiers changed meanwhile.
    private var fxKeys: [UInt16: LiveFX.Effect] = [:]
    private var keyUpMonitor: Any?
    let roster = PirateRoster()
    let output = OutputController()
    private(set) lazy var soundboard = Soundboard(bus: bus)
    private(set) lazy var pipeline = AnalysisPipeline(bus: bus)
    /// All acts, in dropdown order.
    static let acts: [VisualAct] = [PiratesAct(), HalloweenAct(), FairyAct(), DeepSeaAct(), ForestAct(), SkiAct(), GoaAct()]
    /// The act on stage (picked in the soundboard's dropdown; DJANIMATOR_ACT=id overrides it for debugging).
    @Published private(set) var actID: String = ProcessInfo.processInfo.environment["DJANIMATOR_ACT"]
        ?? UserDefaults.standard.string(forKey: "actID") ?? "pirates"
    private var act: VisualAct { Self.acts.first { $0.id == actID } ?? Self.acts[0] }
    var actChoices: [(id: String, name: String)] { Self.acts.map { ($0.id, $0.defaultManifest.name) } }
    private var director: Director?
    private lazy var stage = Stage(context: SceneContext(music: { [pipeline] in pipeline.state }, roster: roster))
    private var uiTimer: Timer?
    private var taps: [CFTimeInterval] = []
    private var keyMonitor: Any?

    var actFolder: URL { contentRoot.appendingPathComponent("acts/\(act.id)", isDirectory: true) }
    /// One faces folder for every act.
    var facesFolder: URL { contentRoot.appendingPathComponent("faces", isDirectory: true) }
    var soundboardRoot: URL { contentRoot.appendingPathComponent("soundboard", isDirectory: true) }
    /// Each act has its own pads: soundboard/<Act name>/ (e.g. soundboard/Pirates, soundboard/Halloween).
    var soundboardFolder: URL { soundboardRoot.appendingPathComponent(act.defaultManifest.name, isDirectory: true) }

    init() {
        // DJANIMATOR_CONTENT=/dir (debug) uses another content folder for this run, e.g. an empty one for the web export.
        let saved = ProcessInfo.processInfo.environment["DJANIMATOR_CONTENT"] ?? UserDefaults.standard.string(forKey: "contentRoot")
        contentRoot = saved.map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("DJ Animator", isDirectory: true)
        let env = ProcessInfo.processInfo.environment
        if env["DJANIMATOR_DEMO"] != nil { sourceKind = .demo }
        if let n = env["DJANIMATOR_MIN_CREW"].flatMap(Int.init) { roster.minCrew = n }
    }

    func start() {
        bus.subscribe { [weak self] in self?.handle($0) }
        soundboard.onStop = { [weak self] pad in self?.stage.soundboardStopped(pad.title) }
        soundboard.onPlay = { [weak self] pad, color, duration in
            self?.stage.soundboardPlayed(pad.title, color: color, duration: duration)
        }
        roster.onLibraryChange = { [weak self] in self?.faces = $0 }
        roster.observe { [weak self] profiles in
            self?.crewCount = profiles.count
            self?.faceCount = profiles.filter { !$0.isPlaceholder }.count
        }
        let screens = NSScreen.screens
        // DJANIMATOR_OUTPUT_SCREEN=n (debug) puts the output on that display, e.g. 0 to leave the second screen alone.
        outputScreenIndex = ProcessInfo.processInfo.environment["DJANIMATOR_OUTPUT_SCREEN"].flatMap(Int.init).map { min($0, screens.count - 1) }
            ?? (screens.count > 1 ? 1 : 0)
        output.show(on: screens[outputScreenIndex], fullscreen: false)
        output.onEscape = { [weak self] in self?.fullscreen = false }
        // DJANIMATOR_FULLSCREEN=1: start with the output fullscreen (on the second screen when there is one).
        if ProcessInfo.processInfo.environment["DJANIMATOR_FULLSCREEN"] != nil {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { [weak self] in self?.fullscreen = true }
        }
        output.onFullscreenChange = { [weak self] on in
            guard let self, self.fullscreen != on else { return }
            self.fullscreen = on
        }
        output.present(stage)
        applyBottomBar()
        // Behind the closed curtain the set changes, so it opens on a new scene.
        stage.show.onFullyClosed = { [weak self] in
            guard let self, self.pendingScene == nil, let change = self.director?.onCurtainClosed(vibe: self.pipeline.state.vibe) else { return }
            self.present(change.sceneID, reason: change.reason)
        }
        applyCurtainTitle()
        loadAct()
        startAudio()
        uiTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 20, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                self.live.state = self.pipeline.state
                self.liveFX.bpm = self.live.state.bpm
                if self.musicDetected != self.stage.show.musicPlaying { self.musicDetected = self.stage.show.musicPlaying }
            }
        }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            nonisolated(unsafe) let event = event // local monitors run on the main thread
            let handled = MainActor.assumeIsolated { self?.handleKey(event) == true }
            return handled ? nil : event
        }
        keyUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { [weak self] event in
            nonisolated(unsafe) let event = event
            let handled = MainActor.assumeIsolated { self?.handleKeyUp(event) == true }
            return handled ? nil : event
        }
        // Key-ups never arrive while another app is in front, so let go of everything then.
        NotificationCenter.default.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.releaseAllFX()
                self?.strobeKey = nil
                self?.setStrobe(false)
            }
        }
        startSnapshotsIfRequested()
        if ProcessInfo.processInfo.environment["DJANIMATOR_FX_SELFTEST"] != nil { FXSelfTest.run(model: self) }
    }

    // MARK: - Keys

    /// Plain keys work in every DJ Animator window. They are physical keys (see `KeyLayout`); on a German keyboard:
    /// 1–9 pick a scene, Ä strobe while held, Ü everybody jumps, Ö toggles the siren, < toggles off-beat, Q–L play
    /// soundboard pads, Y–M hold live FX, ⏎ toggles drop mode, tab taps the tempo, + fires fireworks, # strikes
    /// lightning, 0 toggles auto-switching, Esc leaves fullscreen output (or stops all sounds).
    /// Keys with ⌘/⌃/⌥ and typing in text fields are left alone.
    private func handleKey(_ event: NSEvent) -> Bool {
        guard event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return false }
        if let text = NSApp.keyWindow?.firstResponder as? NSTextView, text.isEditable { return false }
        let repeated = event.isARepeat
        switch event.keyCode {
        case 36, 76: // return, keypad enter
            if !repeated { toggleDropMode() }
            return true
        case 53: // escape
            if !repeated {
                if fullscreen && NSApp.keyWindow === output.window { fullscreen = false } else { soundboard.stopAll() }
            }
            return true
        case 48: // tab: tap tempo
            if !repeated { tapTempo() }
            return true
        default:
            break
        }
        let code = event.keyCode
        let keys = KeyLayout.self
        if code == keys.fireworks || code == keys.keypadPlus {
            // One per press; held down, the key repeat keeps them coming (at most ~12 a second).
            let now = CACurrentMediaTime()
            if !repeated || now - lastFirework > 1.0 / 12 {
                lastFirework = now
                fireworks()
            }
            return true
        }
        if code == keys.jump {
            if !repeated { everybodyJump() }
            return true
        }
        if code == keys.strobe {
            if !repeated {
                strobeKey = code
                setStrobe(true)
            }
            return true
        }
        if code == KeyLayout.shared.offBeat {
            if !repeated { offBeat.toggle() }
            return true
        }
        if code == keys.siren {
            if !repeated { sirenOn.toggle() }
            return true
        }
        if code == keys.lightning {
            if !repeated { lightning() }
            return true
        }
        if code == keys.zero || code == keys.keypadZero {
            if !repeated { autoSwitch.toggle() }
            return true
        }
        if let d = keys.digits.firstIndex(of: code) ?? keys.keypadDigits.firstIndex(of: code), d < sceneIDs.count {
            if !repeated { selectScene(sceneIDs[d]) }
            return true
        }
        if let k = keys.fx.firstIndex(of: code) {
            let effect = LiveFX.Effect.allCases[k]
            if !repeated {
                fxKeys[code] = effect
                pressFX(effect)
            }
            return true
        }
        if let i = keys.pads.firstIndex(of: code) {
            if !repeated { soundboard.play(index: i) }
            return true
        }
        return false
    }

    private func handleKeyUp(_ event: NSEvent) -> Bool {
        if event.keyCode == strobeKey {
            strobeKey = nil
            setStrobe(false)
            return true
        }
        guard let effect = fxKeys.removeValue(forKey: event.keyCode) else { return false }
        releaseFX(effect)
        return true
    }

    // MARK: - Audio

    func startAudio() {
        sourceError = nil
        releaseAllFX()
        let tap = sourceKind == .system ? SystemAudioTap(fx: liveFX) : nil
        systemTap = tap
        if sourceKind == .microphone, !microphoneAllowed() {
            pipeline.stop()
            applyLiveFX()
            return
        }
        do {
            switch sourceKind {
            case .system: try pipeline.start(source: tap!)
            case .microphone: try pipeline.start(source: microphone())
            case .demo: try pipeline.start(source: DemoAudioSource())
            }
        } catch {
            sourceError = tr("\(error)")
        }
        applyLiveFX()
    }

    /// Name of the input the microphone source is listening to.
    @Published private(set) var microphoneName: String?

    private func microphone() -> MicrophoneSource {
        let mic = MicrophoneSource()
        microphoneName = MicrophoneSource.deviceName
        // Another input was plugged in or picked: start again with that one.
        mic.onDeviceChange = { [weak self] in
            Task { @MainActor in
                guard let self, self.sourceKind == .microphone else { return }
                self.startAudio()
            }
        }
        return mic
    }

    /// Whether DJ Animator may listen; asks the first time and starts the audio once the user has allowed it.
    private func microphoneAllowed() -> Bool {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: return true
        case .notDetermined:
            Task { [weak self] in
                _ = await AVCaptureDevice.requestAccess(for: .audio)
                guard let self, self.sourceKind == .microphone else { return }
                self.startAudio()
            }
        default: sourceError = tr("DJ Animator isn't allowed to use the microphone.")
        }
        return false
    }

    // MARK: - Live FX

    /// Starts or stops DJ Animator playing the music through the effects (system audio only).
    private func applyLiveFX() {
        liveFXError = nil
        if !liveFXOn { releaseAllFX() }
        guard let tap = systemTap, sourceError == nil else {
            if liveFXOn {
                liveFXError = tr("Live FX need System Audio as the source.")
                liveFXOn = false
            }
            return
        }
        do {
            try tap.setPlayThrough(liveFXOn)
        } catch {
            liveFXError = "\(error)"
            liveFXOn = false
        }
    }

    /// Effects only play while live FX are on; otherwise the key does nothing.
    func pressFX(_ effect: LiveFX.Effect) {
        guard liveFXOn else { return }
        liveFX.press(effect)
        heldFX.insert(effect)
        if effect == .fade { stage.show.holdCurtain(true, seconds: fadeSeconds) } // the curtain closes with the music
    }

    func releaseFX(_ effect: LiveFX.Effect) {
        liveFX.release(effect)
        heldFX.remove(effect)
        if effect == .fade { stage.show.holdCurtain(false, seconds: fadeSeconds) }
    }

    /// The Fade FX's length (2 beats).
    private var fadeSeconds: CGFloat {
        let bpm = pipeline.state.bpm > 0 ? pipeline.state.bpm : 120
        return CGFloat(2 * 60 / bpm)
    }

    private func releaseAllFX() {
        if heldFX.contains(.fade) { stage.show.holdCurtain(false, seconds: fadeSeconds) }
        liveFX.releaseAll()
        fxKeys = [:]
        if !heldFX.isEmpty { heldFX = [] }
    }

    /// For the self-test: the running tap, if any.
    var systemAudioTap: SystemAudioTap? { systemTap }

    func tapTempo() {
        let now = CACurrentMediaTime()
        if let last = taps.last, now - last > 2 { taps.removeAll() }
        taps.append(now)
        taps = Array(taps.suffix(5))
        guard taps.count >= 2 else { return }
        let intervals = zip(taps.dropFirst(), taps).map { $0 - $1 }
        let bpm = 60 / (intervals.reduce(0, +) / Double(intervals.count))
        pipeline.setManualTempo(bpm, resetPhase: true)
    }

    func scaleTempo(_ factor: Double) {
        pipeline.setManualTempo(pipeline.state.bpm * factor, resetPhase: false)
    }

    // MARK: - Act / scenes

    func loadAct() {
        let fm = FileManager.default
        try? fm.createDirectory(at: actFolder, withIntermediateDirectories: true)
        let manifestURL = actFolder.appendingPathComponent("act.json")
        if !fm.fileExists(atPath: manifestURL.path) {
            try? act.defaultManifest.write(to: manifestURL)
        }
        var manifest = act.defaultManifest
        manifestError = nil
        do {
            let loaded = try ActManifest.load(from: manifestURL)
            // Only keep scenes this build knows how to render.
            let known = Set(act.defaultManifest.scenes.map(\.id))
            let scenes = loaded.scenes.filter { known.contains($0.id) }
            if scenes.isEmpty { throw CocoaError(.fileReadCorruptFile) }
            manifest = loaded
            manifest.scenes = scenes
        } catch {
            manifestError = tr("act.json invalid, using defaults (%@)", error.localizedDescription)
        }
        actName = manifest.name
        sceneIDs = manifest.scenes.map(\.id)
        var d = Director(manifest: manifest)
        d.locked = !autoSwitch
        director = d
        applySceneLength()
        prepareActFolders()
        let act = self.act
        stage.wardrobe = { act.costume(for: $0) }
        stage.transition = act.transition
        stage.zoomBlurOn = dropBlur
        stage.offBeat = offBeat
        stage.beatDim = beatDim
        stage.cornerAct = act.id
        stage.cornerFade = cornerFade
        stage.transitionFlyer = { act.transitionFlyer(leftToRight: $0) }
        stage.show.strobeIcons = act.strobeIcons
        roster.watch(folder: facesFolder)
        stage.redress()
        soundboard.watch(folder: soundboardFolder, shared: soundboardRoot)
        if act.transition.isCurtain { stage.warmUp(sceneIDs.compactMap { act.makeScene(id: $0) }) }
        present(d.current, reason: .start)
    }

    /// Switches acts behind the closed curtain (it closes, the new act is built, it opens again).
    func selectAct(_ id: String) {
        guard id != actID, Self.acts.contains(where: { $0.id == id }) else { return }
        intermission { [weak self] in
            guard let self else { return }
            self.actID = id
            UserDefaults.standard.set(id, forKey: "actID")
            self.currentScene = ""
            self.loadAct()
        }
    }

    /// Sets up the per-act folders:
    /// - soundboard: every act gets its own soundboard/<Act>/ folder; sounds lying directly in soundboard/
    ///   are shared by all acts.
    /// - faces: one shared faces/ folder (see `gatherActFaces`).
    private func prepareActFolders() {
        let fm = FileManager.default
        for a in Self.acts {
            try? fm.createDirectory(at: soundboardRoot.appendingPathComponent(a.defaultManifest.name, isDirectory: true),
                                    withIntermediateDirectories: true)
        }
        if !fm.fileExists(atPath: facesFolder.path) { gatherActFaces() }
        try? fm.createDirectory(at: facesFolder, withIntermediateDirectories: true)
    }

    /// Faces used to live per act (acts/<act>/faces). The first time the shared folder is missing, it's filled
    /// with copies of all of them: a face is visible if it was visible in any act, hidden only if hidden in all.
    /// The old folders are left as they are.
    private func gatherActFaces() {
        let fm = FileManager.default
        let actsDir = contentRoot.appendingPathComponent("acts", isDirectory: true)
        let old = ((try? fm.contentsOfDirectory(at: actsDir, includingPropertiesForKeys: nil)) ?? [])
            .map { $0.appendingPathComponent("faces", isDirectory: true) }
            .filter { fm.fileExists(atPath: $0.path) }
            .sorted { $0.path < $1.path }
        guard !old.isEmpty else { return }
        let hiddenFolder = facesFolder.appendingPathComponent("hidden", isDirectory: true)
        try? fm.createDirectory(at: hiddenFolder, withIntermediateDirectories: true)
        func files(in folder: URL) -> [URL] {
            ((try? fm.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: .skipsHiddenFiles)) ?? [])
                .filter { (try? $0.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) != true }
        }
        var taken = Set<String>()
        for folder in old {
            for f in files(in: folder) where taken.insert(f.lastPathComponent).inserted {
                try? fm.copyItem(at: f, to: facesFolder.appendingPathComponent(f.lastPathComponent))
            }
        }
        for folder in old {
            for f in files(in: folder.appendingPathComponent("hidden", isDirectory: true)) where taken.insert(f.lastPathComponent).inserted {
                try? fm.copyItem(at: f, to: hiddenFolder.appendingPathComponent(f.lastPathComponent))
            }
        }
    }

    /// + : one firework over the visible sky (only ever by hand).
    func fireworks() { stage.firework(); keyHits["+", default: 0] += 1 }
    private var lastFirework: CFTimeInterval = 0
    /// # : lightning (only ever by hand).
    func lightning() { stage.lightning(); keyHits["#", default: 0] += 1 }
    /// Presses per one-shot effect key (+, #, Ü), so the soundboard key flashes on every hit.
    @Published private(set) var keyHits: [String: Int] = [:]

    /// Scene keys pressed while a switch is still running wait for it to finish (only the last one counts),
    /// so hammering the number keys can't break a scene.
    private var pendingScene: String?

    func selectScene(_ id: String) {
        let wait = stage.switchingFor
        if wait > 0 {
            let scheduled = pendingScene != nil
            pendingScene = id
            if !scheduled {
                DispatchQueue.main.asyncAfter(deadline: .now() + wait + 0.05) { [weak self] in
                    guard let self, let id = self.pendingScene else { return }
                    self.pendingScene = nil
                    self.selectScene(id)
                }
            }
            return
        }
        // Also restarts the switch timer (when it's the scene that's already on, too).
        guard let change = director?.select(id) else { return }
        present(change.sceneID, reason: change.reason)
    }

    /// Ü: all pirates jump.
    func everybodyJump() { stage.everybodyJump(); keyHits["Ü", default: 0] += 1 }

    private func present(_ id: String, reason: Director.Reason) {
        guard let next = act.makeScene(id: id) else { return }
        let style: Stage.Style = switch reason {
        case .start, .curtain: .instant
        case .drop: .drop
        default: .smooth
        }
        stage.show(next, style: style)
        // The set's name for four seconds, once the change is through (not behind the closed curtain)
        if style != .instant, stage.curtainOpen {
            let delay: TimeInterval = act.transition.isCurtain ? (style == .drop ? 0.85 : 1.4) : 0.6
            stage.announce(SceneTitles.title(id), after: delay)
        }
        currentScene = id
        lastReason = reason.rawValue
    }

    /// Drop mode by hand (⏎ or the soundboard button). Detected drops are ignored for `dropCooldown`
    /// seconds afterwards, so the music can't fire another drop right on top of it.
    func toggleDropMode() {
        autoDropBars = nil
        dropMode.toggle()
        manualDropAt = Date()
    }
    private var manualDropAt: Date?
    private let dropCooldown: TimeInterval = 30

    private func handle(_ event: VisEvent) {
        if case .drop = event, let t = manualDropAt, Date().timeIntervalSince(t) < dropCooldown { return }
        stage.handle(event)
        switch event {
        case .bar(let index):
            applySceneLength()
            // Drop mode that a detected drop switched on ends with the drop: once the vibe has left
            // .drop (after at least 8 bars), or after 16 bars at most.
            if let bars = autoDropBars {
                autoDropBars = bars + 1
                if (bars >= 8 && pipeline.state.vibe != .drop) || bars >= 16 || !stage.show.musicPlaying {
                    autoDropBars = nil
                    dropMode = false
                }
            }
            if stage.switchingFor == 0, pendingScene == nil, !stage.show.warmingUp, let change = director?.onBar(index: index, vibe: pipeline.state.vibe) {
                present(change.sceneID, reason: change.reason)
            }
        case .drop where !stage.show.warmingUp || dropMode:
            if !dropMode, stage.show.musicPlaying {
                autoDropBars = 0
                announceDrop = false
                dropMode = true
                announceDrop = true
            }
            if let change = director?.onDrop() {
                present(change.sceneID, reason: change.reason)
            }
        default:
            break
        }
    }

    private func applySceneLength() {
        guard sceneSeconds > 0 else { director?.fixedBars = nil; return }
        let bpm = pipeline.state.bpm > 0 ? pipeline.state.bpm : 120
        director?.fixedBars = max(1, Int((sceneSeconds * bpm / 240).rounded()))
    }

    // MARK: - Output

    var screenNames: [String] {
        NSScreen.screens.enumerated().map { i, s in "\(i + 1): \(s.localizedName)" }
    }

    private func applyBottomBar() {
        if showsPreview && !previewPaused { preview.start(window: output.window) } else { preview.stop() }
        if showsNowPlaying { nowPlaying.start() } else { nowPlaying.stop() }
    }

    /// Click on the preview: brings the output window back (also after it was closed) and restarts the mirroring.
    func bringOutputToFront() {
        output.window.makeKeyAndOrderFront(nil)
        preview.stop()
        applyBottomBar()
    }

    private func applyOutput() {
        let screens = NSScreen.screens
        guard !screens.isEmpty else { return }
        output.show(on: screens[min(outputScreenIndex, screens.count - 1)], fullscreen: fullscreen)
    }

    func revealFaces() {
        NSWorkspace.shared.activateFileViewerSelecting([facesFolder])
    }

    /// Opens the faces folder in Finder (to drop photos in).
    func openFacesFolder() {
        try? FileManager.default.createDirectory(at: facesFolder, withIntermediateDirectories: true)
        NSWorkspace.shared.open(facesFolder)
    }

    func setHidden(_ face: PirateRoster.Entry, _ hidden: Bool) {
        roster.setHidden(face, hidden)
    }

    func unhideAllFaces() {
        faces.filter(\.hidden).forEach { roster.setHidden($0, false) }
    }

    private func applyCurtainTitle() {
        stage.show.title.text = curtainTitle
        stage.djName = curtainTitle
    }

    /// For switching acts: the curtain closes, `change` runs once it's shut, then it opens again.
    func intermission(_ change: @escaping () -> Void) {
        stage.show.intermission(closed: 3.5, whenClosed: change)
    }

    func chooseContentRoot() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.prompt = tr("Use Folder")
        if panel.runModal() == .OK, let url = panel.url { contentRoot = url }
    }

    /// Debug: DJANIMATOR_SNAPSHOT_DIR=/path saves a frame every 4 s; DJANIMATOR_CYCLE=1 also steps through all scenes
    /// (plus a mid-transition frame). DJANIMATOR_SNAPSHOT_EVERY=sec changes the interval, DJANIMATOR_SCENE=id pins a scene,
    /// DJANIMATOR_MIN_CREW=n overrides the minimum crew size, DJANIMATOR_DROPMODE=sec tries drop mode, DJANIMATOR_SOUNDS=1 plays a random soundboard pad every 1.5 s (=mute: silently), DJANIMATOR_SOUND=name a given one.
    private func startSnapshotsIfRequested() {
        let env = ProcessInfo.processInfo.environment
        if let dir = env["DJANIMATOR_EXPORT"] {
            // Web landing page export (see `WebExport`): the scene pinned, the signs billing the app.
            autoSwitch = false
            if let scene = env["DJANIMATOR_SCENE"] { selectScene(scene) }
            stage.djName = "DJ Animator"
            WebExport.run(stage: stage, view: output.skView, to: URL(fileURLWithPath: dir, isDirectory: true),
                          after: env["DJANIMATOR_EXPORT_AFTER"].flatMap(Double.init) ?? 12)
            return
        }
        if let dir = env["DJANIMATOR_RECORD"] {
            // Landing page recording (see `Recorder`).
            autoSwitch = false
            if let scene = env["DJANIMATOR_SCENE"] { selectScene(scene) }
            stage.djName = "DJ Animator"
            if let t = env["DJANIMATOR_DROPMODE"].flatMap(Double.init) {
                DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in self?.dropMode = true }
            }
            Recorder.run(stage: stage, view: output.skView, to: URL(fileURLWithPath: dir, isDirectory: true),
                         after: env["DJANIMATOR_RECORD_AFTER"].flatMap(Double.init) ?? 25,
                         seconds: env["DJANIMATOR_RECORD_SECONDS"].flatMap(Double.init) ?? 0,
                         fps: env["DJANIMATOR_RECORD_FPS"].flatMap(Double.init) ?? 30,
                         dancers: env["DJANIMATOR_RECORD_DANCERS"].flatMap(Int.init) ?? 3,
                         moves: (env["DJANIMATOR_RECORD_MOVES"] ?? "").split(separator: ",").compactMap { name in
                             PirateNode.Move.allCases.first { "\($0)" == name }
                         },
                         scene: env["DJANIMATOR_RECORD_SCENE"] != "0",
                         beats: env["DJANIMATOR_RECORD_BEATS"].flatMap(Double.init) ?? 16,
                         zoom: env["DJANIMATOR_RECORD_ZOOM"].flatMap(Double.init).map { CGFloat($0) } ?? 2)
            return
        }
        guard let dir = env["DJANIMATOR_SNAPSHOT_DIR"] else { return }
        let url = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let cycle = env["DJANIMATOR_CYCLE"] != nil
        if let sounds = env["DJANIMATOR_SOUNDS"], env["DJANIMATOR_SOUND"] == nil {
            if sounds == "mute" { soundboard.volume = 0 }
            Timer.scheduledTimer(withTimeInterval: 1.5, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let board = self?.soundboard, !board.pads.isEmpty else { return }
                    board.play(index: Int.random(in: 0..<board.pads.count))
                }
            }
        }
        // DJANIMATOR_SOUND=name plays the pad whose title contains `name` after 5 s, then every 6 s (silently with DJANIMATOR_SOUNDS=mute).
        if let name = env["DJANIMATOR_SOUND"]?.lowercased() {
            if env["DJANIMATOR_SOUNDS"] == "mute" { soundboard.volume = 0 }
            Timer.scheduledTimer(withTimeInterval: 6, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let board = self?.soundboard, let pad = board.pads.first(where: { $0.title.lowercased().contains(name) }) else { return }
                    board.play(pad)
                }
            }.fireDate = Date().addingTimeInterval(5)
        }
        // DJANIMATOR_DROPMODE=sec switches drop mode on after that many seconds (and off again twice as late).
        if let t = env["DJANIMATOR_DROPMODE"].flatMap(Double.init) {
            DispatchQueue.main.asyncAfter(deadline: .now() + t) { [weak self] in self?.dropMode = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 2 * t) { [weak self] in self?.dropMode = false }
        }
        var n = 0
        let every = env["DJANIMATOR_SNAPSHOT_EVERY"].flatMap(Double.init) ?? 4
        if let scene = env["DJANIMATOR_SCENE"] {
            autoSwitch = false
            selectScene(scene)
        }
        Timer.scheduledTimer(withTimeInterval: every, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let s = self.live.state
                let name = String(format: "%03d-%@-%@-%.1fbpm.png", n, self.currentScene, s.vibe.rawValue, s.bpm)
                self.output.snapshot(to: url.appendingPathComponent(name))
                n += 1
                if cycle, !self.sceneIDs.isEmpty {
                    self.selectScene(self.sceneIDs[n % self.sceneIDs.count])
                    // Also capture the switch mid-flight.
                    for ms in self.act.transition.isCurtain ? [600, 1100, 1700, 2200] : [700] {
                        let mid = url.appendingPathComponent(String(format: "%03d-mid-to-%@%@.png", n, self.currentScene, ms == 700 ? "" : "-\(ms)"))
                        DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(ms)) { self.output.snapshot(to: mid) }
                    }
                }
            }
        }
    }
}

/// Live analysis snapshot for the control panel's tempo and vibe meters.
@MainActor
final class LiveMusic: ObservableObject {
    @Published var state = MusicState()
}
