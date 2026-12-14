import DJAnimatorCore
import SwiftUI

struct ControlPanel: View {
    @ObservedObject var model: AppModel

    var body: some View {
        Form {
            TempoSection(live: model.live, model: model)
            VibeSection(live: model.live)

            Section("Output") {
                Picker("Display", selection: $model.outputScreenIndex) {
                    ForEach(Array(model.screenNames.enumerated()), id: \.offset) { i, name in Text(name).tag(i) }
                }
                Toggle("Fullscreen  ⌘F", isOn: $model.fullscreen)
                Toggle("Show FPS / stats", isOn: $model.showsStats)
                Toggle("Output preview (soundboard, bottom left)", isOn: $model.showsPreview)
                Toggle("Now playing (soundboard, bottom right)", isOn: $model.showsNowPlaying)
                Text("Now playing reads Spotify or Apple Music. The preview needs the Screen Recording permission, now playing the Automation one; macOS asks the first time.")
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Audio") {
                Picker("Source", selection: $model.sourceKind) {
                    ForEach(AppModel.SourceKind.selectable) { Text(tr($0.rawValue)).tag($0) }
                }
                .pickerStyle(.segmented)
                if let error = model.sourceError {
                    Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    Text(tr("Allow DJ Animator under System Settings → Privacy & Security → %@.", tr(model.sourceKind == .microphone ? "Microphone" : "Screen & System Audio Recording")))
                        .font(.caption).foregroundStyle(.secondary)
                }
                if model.sourceKind == .microphone {
                    Text(tr("Syncs to the music in the room, e.g. from another computer. Listening to %@; pick another one under System Settings → Sound → Input.", model.microphoneName ?? tr("the Mac's input")))
                        .font(.caption).foregroundStyle(.secondary)
                }
                Toggle(tr("Live FX on the music (hold %@)", KeyLayout.fx.map(KeyLayout.shared.label).joined(separator: " ")), isOn: $model.liveFXOn)
                    .disabled(model.sourceKind != .system)
                Text("While on, the original playback is muted and DJ Animator plays the music through the effects (a few ms extra latency).")
                    .font(.caption).foregroundStyle(.secondary)
                if let error = model.liveFXError {
                    Label(error, systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                }
            }

            Section("Show") {
                Toggle("Dim to the beat", isOn: $model.beatDim)
                Toggle("Fade the edges to black", isOn: $model.cornerFade)
                Toggle("Motion blur on the drop", isOn: $model.dropBlur)
                Picker("Curtain", selection: $model.curtainMode) {
                    ForEach(StageShow.CurtainMode.allCases) { Text(tr($0.rawValue)).tag($0) }
                }
                .pickerStyle(.segmented)
                Text(model.curtainMode == .auto
                     ? tr(model.musicDetected ? "Music playing: curtain open" : "No music: curtain closed")
                     : tr(model.curtainMode == .open ? "Curtain held open" : "Curtain held closed"))
                    .font(.caption).foregroundStyle(.secondary)
            }

            Section("Scenes") {
                HStack {
                    Text("Scene length")
                    Slider(value: $model.sceneSeconds, in: 0...60, step: 5)
                    Text(model.sceneSeconds == 0 ? "act.json" : "\(Int(model.sceneSeconds)) s")
                        .monospacedDigit()
                        .frame(width: 64, alignment: .trailing)
                }
                .disabled(!model.autoSwitch)
                if let err = model.manifestError {
                    Text(err).font(.caption).foregroundStyle(.orange)
                }
            }

            Section("Crew") {
                Text(tr("%@ faces · %@ pirates (generated ones fill up the crew)", "\(model.faceCount)", "\(model.crewCount)"))
                Text("Photos with a background are cut out automatically. Hidden faces live in faces/hidden.")
                    .font(.caption).foregroundStyle(.secondary)
                Text(model.facesFolder.path).font(.caption.monospaced()).textSelection(.enabled)
                HStack {
                    Button("Open Folder") { model.revealFaces() }
                    Button("Change Folder…") { model.chooseContentRoot() }
                }
            }

            Section("Soundboard") {
                SoundCount(board: model.soundboard)
                Text(model.soundboardFolder.path).font(.caption.monospaced()).textSelection(.enabled)
                HStack {
                    Button("Open Folder") { model.soundboard.revealFolder() }
                    Button("Change Folder…") { model.chooseContentRoot() }
                }
            }
        }
        .formStyle(.grouped)
        .frame(minWidth: 300, minHeight: 400)
    }
}

/// BPM, beat lights and tempo controls. Observes only the live analysis.
private struct TempoSection: View {
    @ObservedObject var live: LiveMusic
    let model: AppModel

    var body: some View {
        let music = live.state
        Section("Tempo") {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 16) {
                    readout(music)
                    Spacer()
                    buttons
                }
                VStack(alignment: .leading, spacing: 8) {
                    readout(music)
                    buttons
                }
            }
        }
    }

    private func readout(_ music: MusicState) -> some View {
        HStack(alignment: .center, spacing: 12) {
            Text(String(format: "%.1f", music.bpm))
                .font(.system(size: 40, weight: .heavy, design: .rounded).monospacedDigit())
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 6) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .fill(i == music.beatInBar ? (i == 0 ? Color.red : Color.yellow) : Color.gray.opacity(0.3))
                            .frame(width: 14, height: 14)
                    }
                }
                Text(tr("confidence %@%%  ·  bar %@", "\(Int(music.confidence * 100))", "\(music.barIndex)"))
                    .font(.caption).foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
    }

    private var buttons: some View {
        HStack {
            Button("Tap ⇥") { model.tapTempo() }
            Button("÷2") { model.scaleTempo(0.5) }
            Button("×2") { model.scaleTempo(2) }
            OffBeatToggle(model: model)
        }
    }
}

/// `<`: every beat-driven effect runs half a beat later, on the off-beat.
private struct OffBeatToggle: View {
    @ObservedObject var model: AppModel
    @ObservedObject private var layout = KeyLayout.shared
    var body: some View {
        let key = layout.label(layout.offBeat)
        Toggle(tr("Off-beat %@", key), isOn: $model.offBeat)
            .toggleStyle(.button)
            .help(tr("Off-beat (%@): every beat-driven light, glow and move hits halfway between the beats", key))
    }
}

/// Vibe label and level meters. Observes only the live analysis.
private struct VibeSection: View {
    @ObservedObject var live: LiveMusic

    var body: some View {
        let music = live.state
        Section("Vibe") {
            HStack {
                Text(music.vibe.rawValue.uppercased())
                    .font(.headline)
                    .padding(.horizontal, 10).padding(.vertical, 4)
                    .background(color(music.vibe).opacity(0.25), in: Capsule())
                Spacer()
            }
            Meter(label: "Energy", value: music.energy, color: .pink)
            Meter(label: "Low", value: music.low, color: .red)
            Meter(label: "Mid", value: music.mid, color: .orange)
            Meter(label: "High", value: music.high, color: .cyan)
            Meter(label: "Kick", value: music.kick, color: .yellow)
        }
    }

    private func color(_ vibe: Vibe) -> Color {
        switch vibe {
        case .chill: .blue
        case .build: .orange
        case .drop: .red
        case .breakdown: .purple
        }
    }
}

private struct SoundCount: View {
    @ObservedObject var board: Soundboard
    var body: some View { Text(tr("%@ sounds · titles come from the file names", "\(board.pads.count)")) }
}

private struct Meter: View {
    let label: String
    let value: Float
    let color: Color

    var body: some View {
        HStack {
            Text(tr(label)).frame(width: 52, alignment: .leading).font(.caption)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.gray.opacity(0.2))
                    Capsule().fill(color).frame(width: geo.size.width * CGFloat(min(1, max(0, value))))
                }
            }
            .frame(height: 8)
        }
    }
}
