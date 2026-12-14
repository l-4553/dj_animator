import Foundation

/// Synthesizes a four-on-the-floor track with a build/drop/breakdown arc, so the
/// visuals can be developed without capture permission or music playing.
public final class DemoAudioSource: AudioSource {
    public let sampleRate: Double = 48_000
    public let ring = RingBuffer(capacity: 48_000 * 4)
    public let bpm: Double

    private var timer: DispatchSourceTimer?
    private var sampleIndex = 0
    private var lastTick = DispatchTime.now()
    private var noiseState: UInt32 = 22222

    public init(bpm: Double = 124) { self.bpm = bpm }

    public func start() throws {
        lastTick = .now()
        let t = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "djanimator.demo-audio"))
        t.schedule(deadline: .now(), repeating: .milliseconds(10))
        t.setEventHandler { [weak self] in self?.tick() }
        t.resume()
        timer = t
    }

    public func stop() {
        timer?.cancel()
        timer = nil
    }

    private func tick() {
        let now = DispatchTime.now()
        let elapsed = Double(now.uptimeNanoseconds - lastTick.uptimeNanoseconds) / 1e9
        lastTick = now
        let n = Int(elapsed * sampleRate)
        guard n > 0 else { return }
        var buf = [Float](repeating: 0, count: n)
        for i in 0..<n { buf[i] = nextSample() }
        buf.withUnsafeBufferPointer { ring.write($0.baseAddress!, count: n) }
    }

    private func noise() -> Float {
        noiseState = noiseState &* 1_664_525 &+ 1_013_904_223
        return Float(noiseState >> 8) / Float(1 << 24) * 2 - 1
    }

    /// 64-bar cycle: 16 chill (hats only), 16 build (snare roll + riser), 24 drop, 8 breakdown.
    private func nextSample() -> Float {
        let t = Double(sampleIndex) / sampleRate
        sampleIndex += 1
        let beatLen = 60.0 / bpm
        let beatPos = t / beatLen
        let bar = Int(beatPos / 4) % 64
        let inBeat = (beatPos - floor(beatPos)) * beatLen        // seconds since beat
        let inEighth = fmod(beatPos * 2, 1) * beatLen / 2

        let drop = bar >= 32 && bar < 56
        let build = bar >= 16 && bar < 32
        let breakdown = bar >= 56

        var s: Float = 0
        if drop || (build && bar < 28) {
            // Kick: pitch-swept sine
            let f = 50 + 120 * exp(-inBeat * 30)
            s += Float(sin(2 * .pi * f * inBeat) * exp(-inBeat * 9)) * 0.9
        }
        if drop {
            // Bass on the off-beat
            let off = fmod(beatPos + 0.5, 1) * beatLen
            s += Float(sin(2 * .pi * 55 * off) * exp(-off * 6)) * 0.5
        }
        // Hats on the off-beat eighths
        let hatEnv = Float(exp(-inEighth * 60))
        s += noise() * hatEnv * (breakdown ? 0.08 : 0.15)
        if build {
            // Snare roll that gets denser, plus a noise riser
            let progress = Double(bar - 16) / 16
            let div = progress < 0.5 ? 1.0 : (progress < 0.75 ? 2.0 : 4.0)
            let inHit = fmod(beatPos * div, 1) * beatLen / div
            s += noise() * Float(exp(-inHit * 25)) * 0.3
            s += noise() * Float(progress) * 0.12
        }
        if breakdown || bar < 16 {
            // Soft pad
            s += Float(sin(2 * .pi * 220 * t) + sin(2 * .pi * 277 * t)) * 0.05
        }
        return s
    }
}
