import Accelerate
import AVFoundation
import DJAnimatorCore
import SwiftUI

/// Sounds from `<content root>/soundboard/`: files lying directly in it are shared by every act, files in
/// `soundboard/<Act>/` only show while that act is on. The act's own sounds come first, so they get the
/// keys when there are more sounds than keys. Each file is a pad titled by its file name;
/// playing one publishes `.soundboard(id: title)` so the visualizer can react.
/// Silence at the start and end of a file is trimmed on load, so a pad sounds the instant it's hit.
/// Our own process is excluded from the system tap, so pads never confuse the beat tracker.
@MainActor
final class Soundboard: ObservableObject {
    struct Pad: Identifiable, Equatable {
        let url: URL
        /// Lies in the shared soundboard folder (every act), not in the act's own one.
        var shared = false
        var id: String { url.path }
        var title: String { url.deletingPathExtension().lastPathComponent }
    }

    /// Pad colors, shared by the buttons and the visualizer's sky tint.
    static let palette: [NSColor] = [.systemRed, .systemOrange, .systemYellow, .systemGreen,
                                     .systemTeal, .systemBlue, .systemPurple, .systemPink]

    /// How many pads have a key (see `KeyLayout.pads`); the n-th pad gets the n-th key.
    static let keyCount = KeyLayout.pads.count

    @Published private(set) var pads: [Pad] = []
    /// Playback progress 0…1 of the newest instance per pad id, while any instance plays.
    @Published private(set) var progress: [String: Double] = [:]
    /// How many instances of each pad are playing.
    @Published private(set) var playing: [String: Int] = [:]
    @Published var volume: Float = 0.9 { didSet { players.values.joined().forEach { $0.volume = volume } } }
    @Published private(set) var folder: URL?
    /// Counts presses per pad id, so its key can flash on every hit (play or stop).
    @Published private(set) var hits: [String: Int] = [:]
    /// Pads longer than this stop when hit again while playing (shorter ones layer a new instance).
    static let toggleLength: TimeInterval = 3

    /// Called for every play with the pad, its color and its duration (the visualizer reacts).
    var onPlay: ((Pad, NSColor, TimeInterval) -> Void)?
    /// Called when a playing pad is stopped by hand (hit again, or Stop All), so its picture can go too.
    var onStop: ((Pad) -> Void)?

    private let bus: EventBus
    private var watcher: FolderWatcher?
    private var sharedWatcher: FolderWatcher?
    private var actURLs: [URL] = [], sharedURLs: [URL] = []
    private var audio: [String: Data] = [:]
    /// Every playing instance; hitting a pad again layers a new one instead of restarting.
    private var players: [String: [AVAudioPlayer]] = [:]
    private var timer: Timer?

    init(bus: EventBus) {
        self.bus = bus
    }

    /// `folder`: the act's own sounds; `shared`: sounds for every act (only the files directly in it).
    func watch(folder: URL, shared: URL) {
        self.folder = folder
        watcher?.stop()
        sharedWatcher?.stop()
        actURLs = []
        sharedURLs = []
        watcher = FolderWatcher(url: folder, extensions: FolderWatcher.audioExtensions) { [weak self] urls in
            MainActor.assumeIsolated { self?.actURLs = urls; self?.load() }
        }
        sharedWatcher = FolderWatcher(url: shared, extensions: FolderWatcher.audioExtensions) { [weak self] urls in
            MainActor.assumeIsolated { self?.sharedURLs = urls; self?.load() }
        }
        watcher?.start()
        sharedWatcher?.start()
    }

    private func load() {
        // A shared sound with the same name as one of the act's own is shown once (the act's copy).
        let own = Set(actURLs.map { $0.lastPathComponent.lowercased() })
        pads = actURLs.map { Pad(url: $0) } + sharedURLs.filter { !own.contains($0.lastPathComponent.lowercased()) }.map { Pad(url: $0, shared: true) }
        let ids = Set(pads.map(\.id))
        for id in Array(players.keys) where !ids.contains(id) {
            players[id]?.forEach { $0.stop() }
            players[id] = nil
        }
        audio = audio.filter { ids.contains($0.key) }
        // Re-read files so replaced sounds take effect, in the background (decoding and leveling take a
        // moment); a pad hit before its sound is ready decodes it right then.
        loadGeneration += 1
        let generation = loadGeneration
        let list = pads
        Self.loadQueue.async {
            for pad in list {
                let data = Self.trimmedSound(pad.url)
                DispatchQueue.main.async {
                    MainActor.assumeIsolated {
                        guard self.loadGeneration == generation else { return }
                        self.audio[pad.id] = data
                    }
                }
            }
        }
    }

    private static let loadQueue = DispatchQueue(label: "djanimator.soundboard-load", qos: .userInitiated)
    private var loadGeneration = 0

    /// The file without silence at the start and end, as an in-memory WAV (the file itself is untouched).
    /// Keeps 10 ms before the first audible sample and fades out over 50 ms after the last one.
    /// Every sound is also brought to the same loudness (`levelGain`), so all pads play about equally loud.
    /// Falls back to the raw file if it can't be decoded.
    static func trimmedSound(_ url: URL) -> Data? {
        guard let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil, let data = buffer.floatChannelData, buffer.frameLength > 0
        else { return try? Data(contentsOf: url) }
        let frames = Int(buffer.frameLength), channels = Int(buffer.format.channelCount)
        let rate = file.processingFormat.sampleRate
        let audible: Float = 0.003 // −50 dBFS
        func loud(_ i: Int) -> Bool { (0..<channels).contains { abs(data[$0][i]) > audible } }
        guard let first = (0..<frames).first(where: loud), let last = (0..<frames).last(where: loud) else {
            return try? Data(contentsOf: url)
        }
        let start = max(0, first - Int(rate * 0.01))
        let tail = Int(rate * 0.05), end = min(frames, last + 1 + tail)

        // 32-bit float WAV, interleaved.
        let count = end - start
        let gain = levelGain(data, channels: channels, range: start..<end, rate: rate)
        var samples = [Float](repeating: 0, count: count * channels)
        for i in 0..<count {
            let fade = i >= count - tail ? Float(count - i) / Float(tail) : 1
            for c in 0..<channels { samples[i * channels + c] = softClip(data[c][start + i] * gain) * fade }
        }
        var wav = Data()
        func put<T: FixedWidthInteger>(_ v: T) { withUnsafeBytes(of: v.littleEndian) { wav.append(contentsOf: $0) } }
        let bytes = samples.count * 4
        wav.append(contentsOf: Array("RIFF".utf8)); put(UInt32(36 + bytes))
        wav.append(contentsOf: Array("WAVEfmt ".utf8)); put(UInt32(16))
        put(UInt16(3)) // IEEE float
        put(UInt16(channels)); put(UInt32(rate)); put(UInt32(Int(rate) * channels * 4))
        put(UInt16(channels * 4)); put(UInt16(32))
        wav.append(contentsOf: Array("data".utf8)); put(UInt32(bytes))
        samples.withUnsafeBytes { wav.append(contentsOf: $0) }
        return wav
    }

    /// Loudness target: the average RMS of the sound's audible 50 ms blocks (quiet gaps don't count,
    /// like a loudness meter's gate) is brought to about −16 dBFS. At most +18 dB, and peaks are limited
    /// softly (`softClip`), so quiet recordings come up and loud ones go down.
    private static let targetRMS: Float = 0.16

    static func levelGain(_ data: UnsafePointer<UnsafeMutablePointer<Float>>, channels: Int, range: Range<Int>, rate: Double) -> Float {
        let block = max(1, Int(rate * 0.05))
        var energies: [Float] = []
        var i = range.lowerBound
        while i < range.upperBound {
            let end = min(range.upperBound, i + block)
            var sum: Float = 0
            for c in 0..<channels {
                var part: Float = 0
                vDSP_svesq(data[c] + i, 1, &part, vDSP_Length(end - i))
                sum += part
            }
            energies.append(sum / Float((end - i) * channels))
            i = end
        }
        guard let loudest = energies.max(), loudest > 0 else { return 1 }
        // Gate: blocks within 20 dB of the loudest one.
        let gated = energies.filter { $0 > loudest * 0.01 }
        let rms = sqrt(gated.reduce(0, +) / Float(max(1, gated.count)))
        guard rms > 0 else { return 1 }
        return min(8, targetRMS / rms)
    }

    /// Leaves everything up to 0.75 alone and bends louder samples smoothly toward ±1 (no hard clipping).
    static func softClip(_ x: Float) -> Float {
        let a = abs(x)
        guard a > 0.75 else { return x }
        let y = 0.75 + 0.25 * tanh((a - 0.75) / 0.25)
        return x < 0 ? -y : y
    }

    func color(of pad: Pad) -> NSColor {
        Self.palette[(pads.firstIndex(of: pad) ?? 0) % Self.palette.count]
    }

    func play(_ pad: Pad) {
        hits[pad.id, default: 0] += 1
        // A long sound that's still playing stops instead of starting again.
        if let live = players[pad.id]?.filter(\.isPlaying), let newest = live.last, newest.duration > Self.toggleLength {
            live.forEach { $0.stop() }
            players[pad.id] = nil
            updateProgress()
            onStop?(pad)
            return
        }
        guard let data = audio[pad.id] ?? Self.trimmedSound(pad.url),
              let player = try? AVAudioPlayer(data: data) else { return }
        audio[pad.id] = data
        player.volume = volume
        player.play()
        players[pad.id, default: []].append(player)
        bus.publish(.soundboard(id: pad.title))
        onPlay?(pad, color(of: pad), player.duration)
        startProgressTimer()
    }

    func play(index: Int) {
        guard pads.indices.contains(index) else { return }
        play(pads[index])
    }

    func stopAll() {
        for pad in pads where players[pad.id]?.contains(where: \.isPlaying) == true { onStop?(pad) }
        players.values.joined().forEach { $0.stop() }
        players = [:]
        progress = [:]
        playing = [:]
    }

    /// Opens the soundboard folder (shared sounds) with the act's folder selected.
    func revealFolder() {
        if let folder { NSWorkspace.shared.activateFileViewerSelecting([folder]) }
    }

    private func startProgressTimer() {
        guard timer == nil else { return }
        timer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.updateProgress() }
        }
        updateProgress()
    }

    private func updateProgress() {
        var nextProgress: [String: Double] = [:], nextPlaying: [String: Int] = [:]
        for (id, list) in players {
            let live = list.filter(\.isPlaying)
            players[id] = live.isEmpty ? nil : live
            guard let newest = live.last, newest.duration > 0 else { continue }
            nextProgress[id] = newest.currentTime / newest.duration
            nextPlaying[id] = live.count
        }
        progress = nextProgress
        playing = nextPlaying
        if players.isEmpty {
            timer?.invalidate()
            timer = nil
        }
    }
}

/// The soundboard (left half of the control window), laid out like a QWERTZ keyboard: the number row
/// picks scenes (0 toggles auto-switching), the letter keys are the sound pads (each with a playback bar),
/// + fires fireworks, # strikes lightning and ⏎ is drop mode; the bottom letter row (Y–M) holds the live FX.
/// Every key works from any DJ Animator window (see `AppModel.handleKey`). Sounds beyond the 19 pad keys appear below.
struct SoundboardView: View {
    @ObservedObject var board: Soundboard
    @ObservedObject var model: AppModel
    /// Key labels as the current keyboard layout types them.
    @ObservedObject private var layout = KeyLayout.shared
    private static let sceneRowHeight: CGFloat = 58
    private static let padHeight: CGFloat = 104
    private static let spacing: CGFloat = 8

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Soundboard").font(.title2.bold())
                Picker("Act", selection: Binding(get: { model.actID }, set: { model.selectAct($0) })) {
                    ForEach(model.actChoices, id: \.id) { Text(tr($0.name)).tag($0.id) }
                }
                .labelsHidden()
                .frame(width: 130) // fixed: sized to the content it would start too short, before the acts are listed
                .help("The act on stage; each act has its own sounds (soundboard/<Act>) and faces")
                TitleField(text: model.curtainTitle) { model.curtainTitle = $0 }
                    .frame(width: 180)
                    .help("The title typed out in front of the closed curtain")
                Text(tr("%@ sounds", "\(board.pads.count)")).foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "speaker.wave.2.fill").foregroundStyle(.secondary)
                Slider(value: $board.volume, in: 0...1).frame(width: 140)
                Button("Stop All ⎋") { board.stopAll() }
                Button("Open Folder") { board.revealFolder() }
            }
            if board.pads.isEmpty {
                Text(tr("No sounds yet: drop audio files (mp3, wav, m4a, …) into %@. The file name is the pad's title.", board.folder?.path ?? tr("the soundboard folder")))
                    .font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity, alignment: .leading)
            }
            // The divider above the preview / now-playing row can be dragged to make them bigger or smaller;
            // the one between them sets how much of the row the preview gets.
            VSplitView {
            ScrollView {
                GeometryReader { geo in
                    keyboard(width: geo.size.width)
                }
                .frame(height: Self.sceneRowHeight + CGFloat(KeyLayout.padRows.count + 1) * (Self.padHeight + Self.spacing))
                let extra = Array(board.pads.enumerated()).dropFirst(Soundboard.keyCount)
                if !extra.isEmpty {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], spacing: 8) {
                        ForEach(Array(extra), id: \.element.id) { i, pad in padView(i, pad) }
                    }
                    .padding(.top, 8)
                }
            }
            .frame(minHeight: 120)
            if model.showsPreview || model.showsNowPlaying {
                // Bottom corners: the output preview (left) and what's playing (right).
                HSplitView {
                    if model.showsPreview {
                        OutputPreviewView(preview: model.preview, paused: model.previewPaused,
                                          togglePaused: { model.previewPaused.toggle() },
                                          open: { model.bringOutputToFront() })
                            .frame(minWidth: 140, idealWidth: 280, maxWidth: .infinity, maxHeight: .infinity)
                    }
                    if model.showsNowPlaying {
                        NowPlayingView(nowPlaying: model.nowPlaying)
                            .frame(minWidth: 220, idealWidth: 320, maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
                .padding(.top, 8)
                .frame(minHeight: 150, idealHeight: 220, maxHeight: 600)
            }
            }
        }
        .padding(16)
        .frame(minWidth: 480, minHeight: 420)
    }

    /// Staggered rows like a real keyboard: scenes on the number row, pads on the letters, live FX and ⏎ = drop on the bottom row.
    private func keyboard(width: CGFloat) -> some View {
        let spacing = Self.spacing
        let keyW = (width - spacing * 11 - 40) / 12
        let rows = KeyLayout.padRows
        let starts = rows.indices.map { r in rows[..<r].reduce(0) { $0 + $1.count } }
        return VStack(alignment: .leading, spacing: spacing) {
            HStack(spacing: spacing) {
                ForEach(0..<9, id: \.self) { i in
                    sceneKey(i).frame(width: keyW, height: Self.sceneRowHeight)
                }
                AutoKey(on: model.autoSwitch) { model.autoSwitch.toggle() }
                    .frame(width: keyW, height: Self.sceneRowHeight)
            }
            ForEach(Array(rows.enumerated()), id: \.offset) { row, keys in
                let start = starts[row]
                HStack(spacing: spacing) {
                    ForEach(0..<keys.count, id: \.self) { k in
                        let i = start + k
                        Group {
                            if i < board.pads.count {
                                padView(i, board.pads[i])
                            } else {
                                EmptyKey(key: layout.label(KeyLayout.pads[i]))
                            }
                        }
                        .frame(width: keyW, height: Self.padHeight)
                    }
                    if row == 0 {
                        EffectKey(key: layout.label(KeyLayout.jump), title: tr("Jump!"), colors: [.green, .teal, .blue]) { model.everybodyJump() }
                            .pressFlash(model.keyHits["Ü"] ?? 0)
                            .frame(width: keyW, height: Self.padHeight)
                        EffectKey(key: layout.label(KeyLayout.fireworks), title: tr("Fireworks"), colors: [.orange, .pink, .yellow]) { model.fireworks() }
                            .pressFlash(model.keyHits["+"] ?? 0)
                            .frame(width: keyW, height: Self.padHeight)
                    }
                    if row == 1 {
                        ToggleKey(key: layout.label(KeyLayout.siren), title: tr("SIREN"), colors: [.red, Color(red: 0.6, green: 0, blue: 0), .black], glow: .red,
                                  help: tr("Siren (%@): red alarm light and a spinning beacon on the beat (visual only)", layout.label(KeyLayout.siren)),
                                  on: model.sirenOn, since: model.sirenSince) { model.sirenOn.toggle() }
                            .frame(width: keyW, height: Self.padHeight)
                        HoldKey(key: layout.label(KeyLayout.strobe), title: tr("Strobe"), colors: [.pink, .purple, .black], heldColors: [.white, .yellow, .pink],
                                help: tr("Strobe (%@): hold to flash on every beat", layout.label(KeyLayout.strobe)),
                                held: model.strobeOn, press: { model.setStrobe(true) }, release: { model.setStrobe(false) })
                            .frame(width: keyW, height: Self.padHeight)
                        EffectKey(key: layout.label(KeyLayout.lightning), title: tr("Lightning"), colors: [.indigo, .cyan, .white]) { model.lightning() }
                            .pressFlash(model.keyHits["#"] ?? 0)
                            .frame(width: keyW, height: Self.padHeight)
                    }
                }
                .padding(.leading, CGFloat(row + 1) * 10)
            }
            // Bottom letter row: live FX on the music, each on while held.
            HStack(spacing: spacing) {
                ForEach(LiveFX.Effect.allCases) { effect in
                    FXKey(effect: effect, key: layout.label(KeyLayout.fx[effect.rawValue]),
                          held: model.heldFX.contains(effect), armed: model.liveFXOn,
                          press: { model.pressFX(effect) }, release: { model.releaseFX(effect) })
                        .frame(width: keyW, height: Self.padHeight)
                }
                LiveFXSwitch(on: model.liveFXOn, range: "\(layout.label(KeyLayout.fx.first!))–\(layout.label(KeyLayout.fx.last!))") { model.liveFXOn.toggle() }
                    .frame(width: keyW * 2 + spacing, height: Self.padHeight)
                ToggleKey(key: "⏎", title: "DROP", colors: [.purple, .pink, .orange], glow: .pink, help: tr("Drop mode (⏎)"),
                          on: model.dropMode, since: model.dropSince) { model.toggleDropMode() }
                    .frame(width: keyW, height: Self.padHeight)
            }
            .padding(.leading, CGFloat(rows.count + 1) * 10)
        }
    }

    @ViewBuilder
    private func sceneKey(_ i: Int) -> some View {
        if i < model.sceneIDs.count {
            let id = model.sceneIDs[i]
            SceneKey(key: layout.label(KeyLayout.digits[i]), title: id, current: id == model.currentScene) { model.selectScene(id) }
        } else {
            EmptyKey(key: layout.label(KeyLayout.digits[i]))
        }
    }

    private func padView(_ i: Int, _ pad: Soundboard.Pad) -> some View {
        PadButton(title: pad.title,
                  key: i < Soundboard.keyCount ? layout.label(KeyLayout.pads[i]) : nil,
                  color: Color(nsColor: Soundboard.palette[i % Soundboard.palette.count]),
                  shared: pad.shared,
                  progress: board.progress[pad.id],
                  instances: board.playing[pad.id] ?? 0) { board.play(pad) }
            .pressFlash(board.hits[pad.id] ?? 0)
    }
}

/// Small label in a key's top left corner.
private struct KeyCap: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption.monospaced().bold())
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 4))
    }
}

/// A scene on the number row; the one showing is lit.
private struct SceneKey: View {
    let key: String
    let title: String
    let current: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                KeyCap(text: key)
                Text(title)
                    .font(.caption.bold())
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(current ? .white : .primary)
            .background(current ? AnyShapeStyle(Color.accentColor.gradient) : AnyShapeStyle(Color.gray.opacity(0.18)),
                        in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .help(tr("Show scene %@", title))
    }
}

/// 0: scenes switch by themselves (on) or stay put (off).
private struct AutoKey: View {
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                KeyCap(text: "0")
                Text(tr(on ? "Auto ✓" : "Auto off"))
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(6)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(on ? .white : .secondary)
            .background(on ? AnyShapeStyle(Color.green.gradient) : AnyShapeStyle(Color.gray.opacity(0.18)),
                        in: RoundedRectangle(cornerRadius: 10))
        }
        .buttonStyle(.plain)
        .help("Auto-switch scenes on/off")
    }
}

/// + and #: one-shot show effects (fireworks, lightning) that only happen when pressed.
private struct EffectKey: View {
    let key: String
    let title: String
    let colors: [Color]
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                KeyCap(text: key)
                Text(title)
                    .font(.headline.weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(.white)
            .shadow(color: .black.opacity(0.5), radius: 2)
            .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing).opacity(0.85),
                        in: RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .help("\(title) (\(key))")
    }
}

/// A visual effect that runs while held (key or mouse): the Ä strobe.
private struct HoldKey: View {
    let key: String
    let title: String
    let colors: [Color]
    let heldColors: [Color]
    let help: String
    let held: Bool
    let press: () -> Void
    let release: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            KeyCap(text: key)
            Text(title)
                .font(.headline.weight(.heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(.white)
        .shadow(color: .black.opacity(0.5), radius: 2)
        .background(LinearGradient(colors: held ? heldColors : colors,
                                   startPoint: .topLeading, endPoint: .bottomTrailing).opacity(0.85),
                    in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(held ? 0.9 : 0), lineWidth: 3))
        .contentShape(Rectangle())
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in if !held { press() } }
            .onEnded { _ in release() })
        .help(help)
    }
}

/// On/off switch (⏎ drop, Ö siren); glows while it's on, with a stopwatch in the corner (so it isn't left on too long).
private struct ToggleKey: View {
    let key: String
    let title: String
    let colors: [Color]
    let glow: Color
    let help: String
    let on: Bool
    let since: Date?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    KeyCap(text: key)
                    Spacer(minLength: 0)
                    if on, let since {
                        TimelineView(.periodic(from: since, by: 1)) { context in
                            let s = max(0, Int(context.date.timeIntervalSince(since)))
                            Text(String(format: "%d:%02d", s / 60, s % 60))
                                .font(.caption.monospacedDigit().bold())
                                .padding(.horizontal, 4)
                                .background(s >= 60 ? Color.red : Color.black.opacity(0.35), in: Capsule())
                        }
                    }
                }
                Text(title)
                    .font(.headline.weight(.heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(tr(on ? "on" : "off")).font(.caption2).frame(maxWidth: .infinity)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(.white)
            .background(LinearGradient(colors: on ? colors : [Color.gray.opacity(0.55), Color.gray.opacity(0.35)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(on ? 0.9 : 0), lineWidth: 3))
            .shadow(color: on ? glow.opacity(0.7) : .clear, radius: 8)
        }
        .buttonStyle(.plain)
        .help(help)
    }
}

/// Y X C V B N M: a live effect on the music, on for as long as the key (or the mouse) is held.
private struct FXKey: View {
    let effect: LiveFX.Effect
    let key: String
    let held: Bool
    let armed: Bool
    let press: () -> Void
    let release: () -> Void

    private static let colors: [Color] = [.cyan, .indigo, .gray, .yellow, .orange, .blue, .pink]

    var body: some View {
        let color = Self.colors[effect.rawValue % Self.colors.count]
        VStack(alignment: .leading, spacing: 8) {
            KeyCap(text: key)
            Text(tr(effect.title))
                .font(.headline.weight(.heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.5)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            Text(tr(held ? "ON" : "hold")).font(.caption2.bold()).frame(maxWidth: .infinity)
        }
        .padding(8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .foregroundStyle(armed ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
        .background(armed ? AnyShapeStyle(color.gradient.opacity(held ? 1 : 0.55)) : AnyShapeStyle(Color.gray.opacity(0.15)),
                    in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(held ? 0.95 : 0), lineWidth: 3))
        .shadow(color: held ? color.opacity(0.8) : .clear, radius: 8)
        .scaleEffect(held ? 0.96 : 1)
        .contentShape(RoundedRectangle(cornerRadius: 12))
        .gesture(DragGesture(minimumDistance: 0)
            .onChanged { _ in if !held { press() } }
            .onEnded { _ in release() })
        .help(armed ? tr("%@ (hold %@): %@", tr(effect.title), key, tr(effect.help)) : tr("Switch Live FX on first"))
    }
}

/// Live FX on/off. While on, DJ Animator plays the music itself (the original is muted) so the FX keys work.
private struct LiveFXSwitch: View {
    let on: Bool
    /// The FX keys as labeled, e.g. "Y–M".
    let range: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                Text("LIVE FX")
                    .font(.headline.weight(.heavy))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                Text(on ? tr("on: hold %@", range) : tr("off")).font(.caption2).frame(maxWidth: .infinity)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(.white)
            .background(LinearGradient(colors: on ? [.teal, .blue, .indigo] : [Color.gray.opacity(0.55), Color.gray.opacity(0.35)],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(on ? 0.9 : 0), lineWidth: 3))
        }
        .buttonStyle(.plain)
        .help("Live FX on the music. While on, the original playback is muted and DJ Animator plays it through the effects (adds a few ms of latency).")
    }
}

private struct EmptyKey: View {
    let key: String
    var body: some View {
        Text(key)
            .font(.caption.monospaced())
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2), style: StrokeStyle(lineWidth: 1, dash: [4])))
    }
}

private struct PadButton: View {
    let title: String
    let key: String?
    let color: Color
    let shared: Bool
    let progress: Double?
    let instances: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                HStack {
                    if let key {
                        Text(String(key).uppercased())
                            .font(.caption.monospaced().bold())
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(.black.opacity(0.25), in: RoundedRectangle(cornerRadius: 4))
                    }
                    Spacer()
                    if shared {
                        Image(systemName: "rectangle.stack").font(.caption2).opacity(0.7)
                            .help("Shared by every act (lies directly in the soundboard folder)")
                    }
                    if instances > 1 {
                        Text("×\(instances)").font(.caption.bold())
                    }
                }
                Text(title)
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                ProgressView(value: progress ?? 0)
                    .progressViewStyle(.linear)
                    .tint(.white)
                    .opacity(progress == nil ? 0.25 : 1)
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .foregroundStyle(.white)
            .background(color.gradient.opacity(progress == nil ? 0.75 : 1), in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(progress == nil ? 0 : 0.9), lineWidth: 3))
        }
        .buttonStyle(.plain)
    }
}

/// A quick white flash (and a little squeeze) every time `trigger` changes: shows that a key was hit,
/// by mouse or keyboard.
private struct PressFlash: ViewModifier {
    let trigger: Int
    func body(content: Content) -> some View {
        content.keyframeAnimator(initialValue: 0.0, trigger: trigger) { view, v in
            view
                .overlay(RoundedRectangle(cornerRadius: 12).fill(.white.opacity(0.6 * v)).allowsHitTesting(false))
                .scaleEffect(1 - 0.05 * v)
        } keyframes: { _ in
            KeyframeTrack {
                LinearKeyframe(1, duration: 0.03)
                CubicKeyframe(0, duration: 0.4)
            }
        }
    }
}

extension View {
    fileprivate func pressFlash(_ trigger: Int) -> some View { modifier(PressFlash(trigger: trigger)) }
}
