import Foundation
import Testing
@testable import DJAnimatorCore

/// Renders a synthetic kick (+ optional off-beat hats) track and runs it through the real analysis chain.
func runTracker(bpm: Double, seconds: Double = 16, hats: Bool = true, offbeatBass: Bool = false, sampleRate: Double = 48_000) -> BeatTracker {
    let hop = 512, size = 2048
    let analyzer = SpectralAnalyzer(size: size, sampleRate: Float(sampleRate))
    let tracker = BeatTracker(frameRate: sampleRate / Double(hop))
    let total = Int(seconds * sampleRate)
    let beatLen = 60 / bpm
    var noise: UInt32 = 1
    var signal = [Float](repeating: 0, count: total)
    for i in 0..<total {
        let t = Double(i) / sampleRate
        let inBeat = fmod(t, beatLen)
        let f = 50 + 120 * exp(-inBeat * 30)
        var s = Float(sin(2 * .pi * f * inBeat) * exp(-inBeat * 9))
        if hats {
            let inOff = fmod(t + beatLen / 2, beatLen)
            noise = noise &* 1_664_525 &+ 1_013_904_223
            s += (Float(noise >> 8) / Float(1 << 24) * 2 - 1) * Float(exp(-inOff * 60)) * 0.2
        }
        if offbeatBass {
            let inOff = fmod(t + beatLen / 2, beatLen)
            s += Float(sin(2 * .pi * 55 * inOff) * exp(-inOff * 6)) * 0.5
        }
        signal[i] = s
    }
    signal.withUnsafeBufferPointer { p in
        var start = 0
        while start + size <= total {
            let f = analyzer.process(p.baseAddress! + start)
            _ = tracker.process(onset: f.flux + f.lowFlux, lowEnergy: f.low)
            start += hop
        }
    }
    return tracker
}

@Suite struct BeatTrackerTests {
    @Test(arguments: [90.0, 120.0, 124.0, 128.0, 140.0, 174.0])
    func detectsTempo(bpm: Double) {
        let tracker = runTracker(bpm: bpm)
        #expect(abs(tracker.bpm - bpm) <= 1, "expected \(bpm), got \(tracker.bpm)")
        #expect(tracker.confidence > 0.1)
    }

    @Test func detectsTempoWithoutHats() {
        let tracker = runTracker(bpm: 128, hats: false)
        #expect(abs(tracker.bpm - 128) <= 1, "got \(tracker.bpm)")
    }

    @Test func houseGrooveWithOffbeatBass() {
        // Onsets on every eighth note: must not settle on 2/3 of the tempo (82.7).
        let tracker = runTracker(bpm: 124, seconds: 20, offbeatBass: true)
        #expect(abs(tracker.bpm - 124) <= 1, "got \(tracker.bpm)")
    }

    @Test func locksPhaseToKicks() {
        // At 120 BPM a beat lands every 0.5 s. After exactly 16 s the track is on a beat,
        // so the tracker's phase should be close to 0 (or 1) — the frame window adds ~2048 samples of lag.
        let tracker = runTracker(bpm: 120, seconds: 16)
        let lagPhase = (2048.0 / 48_000) / 0.5
        var err = abs(tracker.phase - (1 - lagPhase).truncatingRemainder(dividingBy: 1))
        err = min(err, 1 - err)
        #expect(err < 0.2, "phase \(tracker.phase)")
    }
}
