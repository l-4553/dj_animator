import Foundation

/// Tempo + beat phase from an onset-strength envelope.
///
/// Tempo: autocorrelation of the last ~8 s of onset envelope, scored with a comb
/// over the first four multiples of each candidate period (0.1 BPM grid, 70–180 BPM).
/// Phase: a free-running clock that is nudged toward the phase that best lines up
/// with recent onsets (a simple PLL), so the beat stays stable through breakdowns.
public final class BeatTracker {
    public struct Beat: Sendable {
        public var index: Int        // running beat count
        public var beatInBar: Int    // 0...3, 0 = downbeat
        public var isDownbeat: Bool { beatInBar == 0 }
    }

    public let frameRate: Double
    public let minBPM: Double = 70
    public let maxBPM: Double = 180

    public private(set) var bpm: Double = 120
    /// 0..<1 position inside the current beat.
    public private(set) var phase: Double = 0
    public private(set) var beatIndex = 0
    /// 0..1, how peaky the autocorrelation is. Low during breakdowns/silence.
    public private(set) var confidence: Double = 0

    private var envelope: [Float]
    private var envWrite = 0
    private var framesSeen = 0
    private var framesSinceTempo = 0
    private var pendingBPM: Double?
    private var pendingCount = 0
    private var downbeatScore = [Float](repeating: 0, count: 4)
    private var downbeatOffset = 0
    /// Set by tap tempo: the tapped tempo and beat hold (no phase nudging, only tiny tempo refinement)
    /// until the detector agrees on a fundamentally different tempo for ~5 s.
    public private(set) var manualLock = false
    private var lockBreakCount = 0

    public init(frameRate: Double, historySeconds: Double = 8) {
        self.frameRate = frameRate
        envelope = [Float](repeating: 0, count: Int(historySeconds * frameRate))
    }

    public var beatInBar: Int { ((beatIndex - downbeatOffset) % 4 + 4) % 4 }

    /// Feed one onset-strength value per analysis frame. Returns a beat if one occurred during this frame.
    public func process(onset: Float, lowEnergy: Float) -> Beat? {
        envelope[envWrite] = onset
        envWrite = (envWrite + 1) % envelope.count
        framesSeen += 1
        framesSinceTempo += 1

        if framesSeen >= envelope.count / 2, framesSinceTempo >= Int(frameRate / 2) {
            framesSinceTempo = 0
            updateTempo()
            updatePhase()
        }

        // Accumulate which beat-in-bar carries the most low-end, to find the downbeat.
        if phase < 0.15 {
            let slot = beatIndex % 4
            downbeatScore[slot] += lowEnergy
        }

        phase += bpm / 60 / frameRate
        guard phase >= 1 else { return nil }
        phase -= 1
        beatIndex += 1
        if beatIndex % 16 == 0 { updateDownbeat() }
        return Beat(index: beatIndex, beatInBar: beatInBar)
    }

    /// Tap-tempo / manual correction: sets tempo and puts a beat right now.
    public func setManual(bpm newBPM: Double, resetPhase: Bool) {
        bpm = min(maxBPM * 2, max(minBPM / 2, newBPM))
        if resetPhase { phase = 0 }
        pendingBPM = nil
        manualLock = true
        lockBreakCount = 0
    }

    // MARK: - Tempo

    private func orderedEnvelope() -> [Float] {
        let n = envelope.count
        var out = [Float](repeating: 0, count: n)
        for i in 0..<n { out[i] = envelope[(envWrite + i) % n] }
        // Light smoothing widens AC peaks so fractional-lag interpolation is accurate.
        var smooth = out
        for i in 1..<(n - 1) { smooth[i] = 0.25 * out[i - 1] + 0.5 * out[i] + 0.25 * out[i + 1] }
        // Remove the local mean, half-wave rectify.
        let w = Int(frameRate * 0.5)
        var acc: Float = 0
        var result = [Float](repeating: 0, count: n)
        for i in 0..<n {
            acc += smooth[i]
            if i >= w { acc -= smooth[i - w] }
            let mean = acc / Float(min(i + 1, w))
            result[i] = max(0, smooth[i] - mean)
        }
        return result
    }

    private func autocorrelation(_ x: [Float], maxLag: Int) -> [Float] {
        let n = x.count
        var ac = [Float](repeating: 0, count: maxLag + 1)
        x.withUnsafeBufferPointer { p in
            for lag in 0...maxLag {
                var s: Float = 0
                for i in lag..<n { s += p[i] * p[i - lag] }
                ac[lag] = s / Float(n - lag)
            }
        }
        return ac
    }

    private func interp(_ ac: [Float], _ lag: Double) -> Float {
        let i = Int(lag)
        guard i + 1 < ac.count else { return 0 }
        let f = Float(lag - Double(i))
        return ac[i] * (1 - f) + ac[i + 1] * f
    }

    private func combScore(_ ac: [Float], bpm: Double) -> Float {
        let period = 60 / bpm * frameRate
        var s: Float = 0
        for k in 1...4 { s += interp(ac, period * Double(k)) }
        return s / 4
    }

    /// Gentle log-normal preference for club tempos. When every eighth note has an onset
    /// (kick + off-beat bass + hats), 124 and 82.7 (= 124 × 2/3) fit equally well; this breaks the tie.
    private func tempoPrior(_ bpm: Double) -> Float {
        let octaves = log2(bpm / 122)
        return Float(exp(-0.5 * pow(octaves / 0.8, 2)))
    }

    private func updateTempo() {
        let env = orderedEnvelope()
        let maxLag = min(env.count - 1, Int(60 / minBPM * frameRate * 4) + 2)
        let ac = autocorrelation(env, maxLag: maxLag)
        guard ac[0] > 1e-9 else { confidence = 0; return }

        var best = minBPM, bestScore: Float = -1
        var sum: Float = 0, count: Float = 0
        var b = minBPM
        while b <= maxBPM {
            let s = combScore(ac, bpm: b) * tempoPrior(b)
            sum += s; count += 1
            if s > bestScore { bestScore = s; best = b }
            b += 0.1
        }
        // A slower winner whose double-time fits about as well is probably a half-time error.
        if best * 2 <= maxBPM, combScore(ac, bpm: best * 2) >= 0.92 * bestScore {
            best *= 2
        }
        // Onsets on every eighth note make 2/3 of the true tempo fit too (124 → 82.7, 174 → 116).
        // The true beat lines up kick-to-kick at every lag, so its raw comb score is at least as high.
        if best * 1.5 <= maxBPM, combScore(ac, bpm: best * 1.5) >= 0.95 * combScore(ac, bpm: best) {
            best *= 1.5
        }
        // Refine around the winner.
        var refined = best, refinedScore = combScore(ac, bpm: best)
        var r = best - 0.1
        while r <= best + 0.1 {
            let s = combScore(ac, bpm: r)
            if s > refinedScore { refinedScore = s; refined = r }
            r += 0.02
        }
        best = refined

        let mean = sum / max(1, count)
        confidence = Double(max(0, min(1, (bestScore - mean) / ac[0] * 4)))
        guard confidence > 0.1 else { return }
        if manualLock { holdManualTempo(detected: best); return }

        if abs(best - bpm) / bpm < 0.03 {
            bpm += (best - bpm) * 0.3
            pendingBPM = nil
        } else if let p = pendingBPM, abs(p - best) / best < 0.03 {
            pendingCount += 1
            // Needs ~2.5 s of agreement so a busy fill or bassline can't yank a locked tempo.
            if pendingCount >= 4 || framesSeen < envelope.count {
                bpm = best
                pendingBPM = nil
            }
        } else {
            pendingBPM = best
            pendingCount = 0
            if beatIndex < 8 { bpm = best }
        }
    }

    /// While a tapped tempo holds: the same tempo (within 2 %) refines it a little; half/double/⅔/1.5×
    /// are the detector's usual octave mix-ups and are ignored; any other tempo has to persist for
    /// ~5 s (10 estimates) before the lock lets go and the detected tempo takes over.
    private func holdManualTempo(detected best: Double) {
        guard confidence > 0.15 else { return }
        let ratio = best / bpm
        if abs(ratio - 1) < 0.02 {
            bpm += (best - bpm) * 0.05
            lockBreakCount = 0
            return
        }
        if [2, 0.5, 1.5, 2.0 / 3].contains(where: { abs(ratio / $0 - 1) < 0.03 }) { return }
        if let p = pendingBPM, abs(p - best) / best < 0.03 {
            lockBreakCount += 1
        } else {
            pendingBPM = best
            lockBreakCount = 0
        }
        if lockBreakCount >= 10 {
            manualLock = false
            bpm = best
            pendingBPM = nil
        }
    }

    // MARK: - Phase

    private func updatePhase() {
        guard confidence > 0.1, !manualLock else { return }
        let env = orderedEnvelope()
        let n = env.count
        let period = 60 / bpm * frameRate
        let beats = min(8, Int(Double(n) / period) - 1)
        guard beats >= 2 else { return }

        // Find the offset (frames back from "now") where onsets line up best with the beat grid.
        var bestOffset = 0.0, bestScore: Float = -1
        let steps = Int(period)
        for o in 0..<steps {
            var s: Float = 0
            for k in 0..<beats {
                let pos = Double(n - 1) - Double(o) - Double(k) * period
                let i = Int(pos)
                if i >= 1 && i < n - 1 { s += env[i - 1] * 0.5 + env[i] + env[i + 1] * 0.5 }
            }
            if s > bestScore { bestScore = s; bestOffset = Double(o) }
        }
        // A beat happened `bestOffset` frames ago, so the measured phase is offset/period.
        let measured = bestOffset / period
        var err = measured - phase
        if err > 0.5 { err -= 1 }
        if err < -0.5 { err += 1 }
        // Large errors (start-up, tempo change) snap; small ones get nudged.
        let gain = abs(err) > 0.25 && beatIndex < 16 ? 1.0 : 0.35
        phase += err * gain
        if phase < 0 { phase += 1 }
        if phase >= 1 { phase -= 1 }
    }

    private func updateDownbeat() {
        if let best = downbeatScore.indices.max(by: { downbeatScore[$0] < downbeatScore[$1] }) {
            downbeatOffset = best
        }
        for i in 0..<4 { downbeatScore[i] *= 0.7 }
    }
}
