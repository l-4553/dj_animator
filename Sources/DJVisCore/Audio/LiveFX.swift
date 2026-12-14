import Foundation
import Synchronization

/// Hold-to-play effects on the master: each effect is on while its key is held.
/// Controls (`press`, `release`, `bpm`) are safe from any thread; `process` runs on the audio thread
/// and never allocates or locks. Chain: roll → pitch → filter → fades → dry + echo + reverb.
/// Echo and reverb keep ringing out after release; everything else returns to the dry signal quickly.
public final class LiveFX: @unchecked Sendable {
    public enum Effect: Int, CaseIterable, Identifiable, Sendable {
        case echo, reverb, fade, pitchUp, pitchDown, filter, roll

        public var id: Int { rawValue }

        public var title: String {
            switch self {
            case .echo: "Echo"
            case .reverb: "Reverb"
            case .fade: "Fade"
            case .pitchUp: "Pitch ↑"
            case .pitchDown: "Pitch ↓"
            case .filter: "Filter"
            case .roll: "Roll"
            }
        }

        /// What holding the key does, for tooltips.
        public var help: String {
            switch self {
            case .echo: "½-beat ping-pong echo; rings out after release"
            case .reverb: "Big hall reverb; rings out after release"
            case .fade: "Fades the music out over 2 beats, and back in over 2 beats on release (echo/reverb tails stay)"
            case .pitchUp: "Glides the pitch up an octave over 1 beat"
            case .pitchDown: "Glides the pitch down an octave over 1 beat"
            case .filter: "Low-pass sweep down over 2 beats"
            case .roll: "Repeats the last ¼ beat (stutter)"
            }
        }
    }

    private let heldMask = Atomic<UInt32>(0)
    private let bpmBits = Atomic<UInt64>(Double(120).bitPattern)
    private var engine: FXEngine?

    public init() {}

    public func press(_ effect: Effect) { _ = heldMask.bitwiseOr(1 << UInt32(effect.rawValue), ordering: .relaxed) }
    public func release(_ effect: Effect) { _ = heldMask.bitwiseAnd(~(1 << UInt32(effect.rawValue)), ordering: .relaxed) }
    public func releaseAll() { heldMask.store(0, ordering: .relaxed) }
    public func isHeld(_ effect: Effect) -> Bool { heldMask.load(ordering: .relaxed) & (1 << UInt32(effect.rawValue)) != 0 }

    /// Tempo for the beat-synced times (echo, roll, sweep lengths). Ignored outside 40…250.
    public var bpm: Double {
        get { Double(bitPattern: bpmBits.load(ordering: .relaxed)) }
        set { if newValue >= 40, newValue <= 250 { bpmBits.store(newValue.bitPattern, ordering: .relaxed) } }
    }

    /// Builds the delay lines for a sample rate. Call while `process` isn't running.
    public func prepare(sampleRate: Double) {
        if engine?.sr != Float(sampleRate) { engine = FXEngine(sampleRate: Float(sampleRate)) }
        engine?.reset()
    }

    /// Processes `frames` stereo samples in place (at most 8192 per call).
    public func process(left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, frames: Int) {
        engine?.process(left, right, frames, mask: heldMask.load(ordering: .relaxed), bpm: Float(bpm))
    }
}

// MARK: - DSP

/// Fixed-size float buffer with a write head; reads are relative to the newest sample.
private struct Line {
    let buf: UnsafeMutablePointer<Float>
    let size: Int
    var pos = 0

    init(_ size: Int, _ engine: FXEngine) {
        self.size = size
        buf = engine.allocate(size)
    }

    mutating func write(_ x: Float) {
        buf[pos] = x
        pos += 1
        if pos == size { pos = 0 }
    }

    /// `delay` samples behind the newest one (0 = newest), linearly interpolated.
    func read(_ delay: Float) -> Float {
        var idx = Float(pos - 1) - delay
        while idx < 0 { idx += Float(size) }
        let i0 = Int(idx), frac = idx - Float(i0)
        let a = buf[i0 % size], b = buf[(i0 + 1) % size]
        return a + (b - a) * frac
    }

    func zero() { buf.update(repeating: 0, count: size) }
}

/// Freeverb comb filter with damping in the feedback path.
private struct Comb {
    var line: Line
    var store: Float = 0

    mutating func process(_ x: Float, feedback: Float, damp: Float) -> Float {
        let out = line.buf[line.pos]
        store = out * (1 - damp) + store * damp
        if abs(store) < 1e-20 { store = 0 }
        line.buf[line.pos] = x + store * feedback
        line.pos += 1
        if line.pos == line.size { line.pos = 0 }
        return out
    }
}

/// Freeverb all-pass diffuser.
private struct Allpass {
    var line: Line

    mutating func process(_ x: Float) -> Float {
        let b = line.buf[line.pos]
        var stored = x + b * 0.5
        if abs(stored) < 1e-20 { stored = 0 }
        line.buf[line.pos] = stored
        line.pos += 1
        if line.pos == line.size { line.pos = 0 }
        return b - x
    }
}

final class FXEngine {
    let sr: Float
    private var allocations: [UnsafeMutablePointer<Float>] = []

    // Smoothing coefficients
    private let fast: Float      // ~5 ms, for switching mixes
    private let echoGlide: Float // ~300 ms, delay time follows tempo changes
    private let echoDampCoef: Float

    private var prevMask: UInt32 = 0

    // Fade: gain = (1 − fadePos)², fadePos rises while held and falls back at the same rate
    private var fadePos: Float = 0

    // Pitch: delay-line shifter with two crossfaded taps; pitchPos is in octaves (−1…1)
    private var pitchL: Line!, pitchR: Line!
    private var pitchPos: Float = 0, pitchMix: Float = 0, pitchPhase: Float = 0
    private let pitchWindow: Float

    // Filter: state-variable low-pass, always running so engaging it doesn't click
    private var filterPos: Float = 0, filterMix: Float = 0
    private var ic1L: Float = 0, ic2L: Float = 0, ic1R: Float = 0, ic2R: Float = 0
    private var fa1: Float = 0, fa2: Float = 0, fa3: Float = 0

    // Roll: the last ¼ beat, captured on press and looped
    private var rollHistL: Line!, rollHistR: Line!
    private var loopL: UnsafeMutablePointer<Float>!, loopR: UnsafeMutablePointer<Float>!
    private let loopMax: Int
    private var loopLen = 1, loopT = 0
    private var rollMix: Float = 0

    // Echo: ping-pong delay with a darkening feedback path
    private var echoL: Line!, echoR: Line!
    private var echoSend: Float = 0
    private var echoDelay: Float = -1
    private var dampL: Float = 0, dampR: Float = 0

    // Reverb: Freeverb (8 combs + 4 all-passes per side)
    private var combsL: [Comb] = [], combsR: [Comb] = []
    private var allpassL: [Allpass] = [], allpassR: [Allpass] = []
    private var reverbSend: Float = 0

    // Output limiter: only acts when the sum would go over full scale
    private var limiterGain: Float = 1
    private let limiterRelease: Float

    init(sampleRate: Float) {
        sr = sampleRate
        fast = 1 - exp(-1 / (0.005 * sampleRate))
        echoGlide = 1 - exp(-1 / (0.3 * sampleRate))
        echoDampCoef = 1 - exp(-2 * .pi * 3500 / sampleRate)
        pitchWindow = 0.05 * sampleRate
        loopMax = Int(sampleRate * 2)
        limiterRelease = 1 - exp(-1 / (0.15 * sampleRate))

        pitchL = Line(Int(pitchWindow) + 64, self)
        pitchR = Line(Int(pitchWindow) + 64, self)
        rollHistL = Line(loopMax, self)
        rollHistR = Line(loopMax, self)
        loopL = allocate(loopMax)
        loopR = allocate(loopMax)
        echoL = Line(Int(sampleRate * 4), self)
        echoR = Line(Int(sampleRate * 4), self)

        let scale = sampleRate / 44_100
        let combTunings = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617]
        let allpassTunings = [556, 441, 341, 225]
        let spread = 23
        combsL = combTunings.map { Comb(line: Line(Int(Float($0) * scale), self)) }
        combsR = combTunings.map { Comb(line: Line(Int(Float($0 + spread) * scale), self)) }
        allpassL = allpassTunings.map { Allpass(line: Line(Int(Float($0) * scale), self)) }
        allpassR = allpassTunings.map { Allpass(line: Line(Int(Float($0 + spread) * scale), self)) }
        setFilter(cutoff: 20_000, q: 0.707)
    }

    deinit { allocations.forEach { $0.deallocate() } }

    func allocate(_ n: Int) -> UnsafeMutablePointer<Float> {
        let p = UnsafeMutablePointer<Float>.allocate(capacity: n)
        p.initialize(repeating: 0, count: n)
        allocations.append(p)
        return p
    }

    func reset() {
        [pitchL, pitchR, rollHistL, rollHistR, echoL, echoR].forEach { $0!.zero() }
        (combsL + combsR).forEach { $0.line.zero() }
        (allpassL + allpassR).forEach { $0.line.zero() }
        for i in combsL.indices { combsL[i].store = 0; combsR[i].store = 0 }
        prevMask = 0
        fadePos = 0
        pitchPos = 0; pitchMix = 0
        filterPos = 0; filterMix = 0
        ic1L = 0; ic2L = 0; ic1R = 0; ic2R = 0
        rollMix = 0
        echoSend = 0; echoDelay = -1; dampL = 0; dampR = 0
        reverbSend = 0
        limiterGain = 1
    }

    private func setFilter(cutoff: Float, q: Float) {
        let g = tan(.pi * min(cutoff, 0.45 * sr) / sr)
        let k = 1 / q
        fa1 = 1 / (1 + g * (g + k))
        fa2 = g * fa1
        fa3 = g * fa2
    }

    func process(_ left: UnsafeMutablePointer<Float>, _ right: UnsafeMutablePointer<Float>, _ frames: Int, mask: UInt32, bpm: Float) {
        let held = { (e: LiveFX.Effect) in mask & (1 << UInt32(e.rawValue)) != 0 }
        let pressed = mask & ~prevMask
        prevMask = mask
        let beat = 60 / bpm * sr

        // Roll: grab the last ¼ beat the moment the key goes down.
        if pressed & (1 << UInt32(LiveFX.Effect.roll.rawValue)) != 0 {
            loopLen = max(256, min(loopMax - 1, Int(beat / 4)))
            for i in 0..<loopLen {
                let d = Float(loopLen - 1 - i)
                loopL[i] = rollHistL.read(d)
                loopR[i] = rollHistR.read(d)
            }
            loopT = 0
        }

        let rollOn = held(.roll), filterOn = held(.filter), fadeOn = held(.fade)
        let pitchTarget: Float = held(.pitchDown) ? -1 : held(.pitchUp) ? 1 : 0 // down wins if both
        let echoTarget: Float = held(.echo) ? 1 : 0, reverbTarget: Float = held(.reverb) ? 1 : 0
        let fadeLen = 2 * beat
        let echoTargetDelay = min(beat / 2, Float(echoL.size - 4))
        if echoDelay < 0 { echoDelay = echoTargetDelay }
        let echoFeedback: Float = 0.6
        let roomFeedback: Float = 0.88 * 0.28 + 0.7, roomDamp: Float = 0.2 * 0.4

        for i in 0..<frames {
            var l = left[i], r = right[i]

            // Roll
            rollHistL.write(l)
            rollHistR.write(r)
            rollMix += ((rollOn ? 1 : 0) - rollMix) * fast
            if rollMix > 1e-4 {
                let idx = loopT % loopLen
                let edge = Float(min(idx, loopLen - 1 - idx))
                let w = min(1, edge / 48) // tiny fade at the loop seam
                l += (loopL[idx] * w - l) * rollMix
                r += (loopR[idx] * w - r) * rollMix
            }
            if rollOn || rollMix > 1e-4 { loopT += 1 } else { loopT = 0 }

            // Pitch
            // Glides towards the held octave over 1 beat; back to normal in 0.1 s.
            let pitchStep = pitchTarget == 0 || pitchPos * pitchTarget < 0 ? 1 / (0.1 * sr) : 1 / beat
            pitchPos += max(-pitchStep, min(pitchStep, pitchTarget - pitchPos))
            pitchMix += ((pitchPos != 0 ? 1 : 0) - pitchMix) * fast
            pitchL.write(l)
            pitchR.write(r)
            if pitchMix > 1e-4 {
                let ratio = exp2(pitchPos)
                pitchPhase += (1 - ratio) / pitchWindow // > 1 reads faster than it writes: pitch up
                pitchPhase -= floor(pitchPhase)
                let p2 = pitchPhase + 0.5 - (pitchPhase >= 0.5 ? 1 : 0)
                let s = sin(.pi * pitchPhase)
                let g1 = s * s, g2 = 1 - g1
                let d1 = pitchPhase * pitchWindow + 2, d2 = p2 * pitchWindow + 2
                let sl = pitchL.read(d1) * g1 + pitchL.read(d2) * g2
                let sr2 = pitchR.read(d1) * g1 + pitchR.read(d2) * g2
                l += (sl - l) * pitchMix
                r += (sr2 - r) * pitchMix
            }

            // Filter
            filterPos = filterOn ? min(1, filterPos + 1 / (2 * beat)) : max(0, filterPos - 1 / (0.2 * sr))
            filterMix += ((filterPos > 0 ? 1 : 0) - filterMix) * fast
            if i & 15 == 0 {
                let p = filterPos * (2 - filterPos) // ease out: most of the sweep early
                setFilter(cutoff: 20_000 * pow(250 / 20_000, p), q: 0.707 + 0.5 * p)
            }
            do {
                var v3 = l - ic2L
                var v1 = fa1 * ic1L + fa2 * v3
                var v2 = ic2L + fa2 * ic1L + fa3 * v3
                ic1L = 2 * v1 - ic1L; ic2L = 2 * v2 - ic2L
                let fl = v2
                v3 = r - ic2R
                v1 = fa1 * ic1R + fa2 * v3
                v2 = ic2R + fa2 * ic1R + fa3 * v3
                ic1R = 2 * v1 - ic1R; ic2R = 2 * v2 - ic2R
                if filterMix > 1e-4 {
                    l += (fl - l) * filterMix
                    r += (v2 - r) * filterMix
                }
            }

            // Fade: out over 2 beats while held, back in over 2 beats after release
            fadePos = fadeOn ? min(1, fadePos + 1 / fadeLen) : max(0, fadePos - 1 / fadeLen)
            let fadeGain = (1 - fadePos) * (1 - fadePos)
            l *= fadeGain
            r *= fadeGain

            // Echo (ping-pong: the left repeat feeds the right line and back)
            echoSend += (echoTarget - echoSend) * fast
            echoDelay += (echoTargetDelay - echoDelay) * echoGlide
            let wetL = echoL.read(echoDelay), wetR = echoR.read(echoDelay)
            dampL += (wetL - dampL) * echoDampCoef
            dampR += (wetR - dampR) * echoDampCoef
            if abs(dampL) < 1e-20 { dampL = 0 }
            if abs(dampR) < 1e-20 { dampR = 0 }
            echoL.write((l + r) * 0.5 * echoSend + dampR * echoFeedback)
            echoR.write(dampL * echoFeedback)

            // Reverb
            reverbSend += (reverbTarget - reverbSend) * fast
            let rin = (l + r) * 0.015 * reverbSend
            var revL: Float = 0, revR: Float = 0
            for c in 0..<8 {
                revL += combsL[c].process(rin, feedback: roomFeedback, damp: roomDamp)
                revR += combsR[c].process(rin, feedback: roomFeedback, damp: roomDamp)
            }
            for a in 0..<4 {
                revL = allpassL[a].process(revL)
                revR = allpassR[a].process(revR)
            }

            // Limiter: pulls the gain down the instant a peak would pass full scale, recovers over ~150 ms.
            // Music at or below full scale with no tails passes untouched.
            let outL = l + wetL * 0.6 + revL * 0.8, outR = r + wetR * 0.6 + revR * 0.8
            let peak = max(abs(outL), abs(outR))
            if peak * limiterGain > 1 { limiterGain = 1 / peak } else { limiterGain += (1 - limiterGain) * limiterRelease }
            left[i] = max(-1, min(1, outL * limiterGain))
            right[i] = max(-1, min(1, outR * limiterGain))
        }
    }
}
