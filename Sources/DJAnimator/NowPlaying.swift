import AppKit
import SwiftUI

/// What the music app (Spotify or Apple Music) is playing, read via AppleScript about once a second,
/// with play/pause, previous and next. Only apps that are already running are asked (never launched).
/// The first time, macOS asks whether DJ Animator may control that app (Automation permission).
@MainActor
final class NowPlaying: ObservableObject {
    struct Track: Equatable {
        var app: String
        var title: String
        var artist: String
        var duration: TimeInterval
        var position: TimeInterval
        var playing: Bool
        /// Next track (Apple Music: the next one in the current playlist, ignores shuffle; Spotify can't tell).
        var next: String?
    }

    @Published private(set) var track: Track?
    @Published private(set) var error: String?
    /// When `track.position` was read, so the clock keeps running between polls.
    private(set) var readAt = Date()

    private var timer: Timer?
    private let queue = DispatchQueue(label: "djanimator.now-playing", qos: .utility)
    private var polling = false

    private static let apps: [(name: String, bundleID: String)] = [("Spotify", "com.spotify.client"), ("Music", "com.apple.Music")]

    /// Seconds into the track right now.
    func position(at date: Date) -> TimeInterval {
        guard let track else { return 0 }
        let p = track.position + (track.playing ? date.timeIntervalSince(readAt) : 0)
        return min(track.duration, max(0, p))
    }

    func start() {
        guard timer == nil else { return }
        poll()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func playPause() { send("playpause") }
    func next() { send("next track") }
    func previous() { send("previous track") }

    private func send(_ command: String) {
        guard let app = track?.app ?? runningApps().first else { return }
        let script = "tell application \"\(app)\" to \(command)"
        queue.async {
            _ = Self.run(script)
            DispatchQueue.main.async { MainActor.assumeIsolated { self.poll() } }
        }
    }

    private func runningApps() -> [String] {
        Self.apps.filter { !NSRunningApplication.runningApplications(withBundleIdentifier: $0.bundleID).isEmpty }.map(\.name)
    }

    private func poll() {
        guard !polling else { return }
        let apps = runningApps()
        guard !apps.isEmpty else { track = nil; error = nil; return }
        polling = true
        queue.async {
            var found: Track?
            var failure: String?
            // Prefer an app that's playing; otherwise show the first one with a paused track.
            for app in apps {
                switch Self.read(app) {
                case .success(let t?):
                    if t.playing { found = t; failure = nil; break }
                    if found == nil { found = t }
                case .success(nil): break
                case .failure(let e): failure = e.message
                }
                if found?.playing == true { break }
            }
            let result = found, err = found == nil ? failure : nil
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self.polling = false
                    self.readAt = Date()
                    if self.track != result { self.track = result }
                    if self.error != err { self.error = err }
                }
            }
        }
    }

    // MARK: - AppleScript (off the main thread)

    /// An AppleScript failure, with a message for the panel.
    struct ScriptError: Error { let message: String }

    nonisolated private static func read(_ app: String) -> Result<Track?, ScriptError> {
        let sep = "\u{1F}"
        let durationExpr = app == "Spotify" ? "(duration of current track) / 1000" : "duration of current track"
        let nextExpr = app == "Music"
            ? "try\n set nxt to name of track ((index of current track) + 1) of current playlist\n on error\n set nxt to \"\"\n end try"
            : "set nxt to \"\""
        let script = """
        tell application "\(app)"
            if player state is stopped then return ""
            set t to name of current track
            set a to artist of current track
            set d to \(durationExpr)
            set p to player position
            set s to (player state as text)
            \(nextExpr)
            return t & "\(sep)" & a & "\(sep)" & (d as text) & "\(sep)" & (p as text) & "\(sep)" & s & "\(sep)" & nxt
        end tell
        """
        switch run(script) {
        case .failure(let e): return .failure(e)
        case .success(let out):
            let parts = out.components(separatedBy: sep)
            guard parts.count >= 6 else { return .success(nil) }
            func number(_ s: String) -> Double { Double(s.replacingOccurrences(of: ",", with: ".")) ?? 0 }
            return .success(Track(app: app, title: parts[0], artist: parts[1], duration: number(parts[2]),
                                  position: number(parts[3]), playing: parts[4] == "playing",
                                  next: parts[5].isEmpty ? nil : parts[5]))
        }
    }

    nonisolated private static func run(_ source: String) -> Result<String, ScriptError> {
        var info: NSDictionary?
        guard let script = NSAppleScript(source: source) else { return .failure(ScriptError(message: "Script error")) }
        let out = script.executeAndReturnError(&info)
        if let info {
            let code = info[NSAppleScript.errorNumber] as? Int ?? 0
            if code == -1743 {
                return .failure(ScriptError(message: tr("Allow DJ Animator to control the music app: System Settings → Privacy & Security → Automation.")))
            }
            return .failure(ScriptError(message: info[NSAppleScript.errorMessage] as? String ?? "AppleScript error \(code)"))
        }
        return .success(out.stringValue ?? "")
    }
}

/// Lower right of the control window, centered: title, artist, a progress bar with elapsed / remaining,
/// big previous · play/pause · next buttons, and what's next.
struct NowPlayingView: View {
    @ObservedObject var nowPlaying: NowPlaying

    var body: some View {
        VStack(spacing: 8) {
            if let t = nowPlaying.track {
                Spacer(minLength: 0)
                VStack(spacing: 2) {
                    Text(t.title).font(.title3.weight(.semibold)).lineLimit(1)
                    Text(t.artist).font(.callout).foregroundStyle(.secondary).lineLimit(1)
                }
                .multilineTextAlignment(.center)
                TimelineView(.periodic(from: .now, by: 0.5)) { context in
                    let pos = nowPlaying.position(at: context.date)
                    VStack(spacing: 3) {
                        ProgressView(value: t.duration > 0 ? min(1, pos / t.duration) : 0)
                            .progressViewStyle(.linear).tint(.accentColor)
                        HStack {
                            Text(Self.clock(pos))
                            Spacer()
                            Text("−" + Self.clock(max(0, t.duration - pos)))
                        }
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 22) {
                    Button { nowPlaying.previous() } label: {
                        Image(systemName: "backward.fill").font(.system(size: 20)).frame(width: 36, height: 36)
                    }
                    Button { nowPlaying.playPause() } label: {
                        Image(systemName: t.playing ? "pause.fill" : "play.fill")
                            .font(.system(size: 22, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(width: 50, height: 50)
                            .background(Circle().fill(Color.accentColor))
                    }
                    Button { nowPlaying.next() } label: {
                        Image(systemName: "forward.fill").font(.system(size: 20)).frame(width: 36, height: 36)
                    }
                }
                .buttonStyle(.borderless)
                .contentShape(Rectangle())
                if let next = t.next {
                    Text(tr("Next: %@", next)).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer(minLength: 0)
                Text(t.app).font(.caption2).foregroundStyle(.tertiary)
            } else if let error = nowPlaying.error {
                Label(error, systemImage: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(.orange)
                    .multilineTextAlignment(.center)
            } else {
                Image(systemName: "music.note").font(.system(size: 24)).foregroundStyle(.tertiary)
                Text("Nothing playing in Spotify or Music").font(.caption).foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.gray.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
        .padding(.leading, 8)
    }

    static func clock(_ t: TimeInterval) -> String {
        let s = Int(t.rounded(.down))
        return String(format: "%d:%02d", s / 60, s % 60)
    }
}
