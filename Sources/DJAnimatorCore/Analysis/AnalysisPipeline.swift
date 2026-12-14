import Foundation
import os
import QuartzCore

/// Pulls audio from a source's ring buffer, runs spectral + beat + vibe analysis on a
/// background queue, publishes events and keeps the latest `MusicState` for renderers.
public final class AnalysisPipeline: @unchecked Sendable {
    public let bus: EventBus
    private let queue = DispatchQueue(label: "djanimator.analysis", qos: .userInteractive)
    private var timer: DispatchSourceTimer?
    private let stateLock = OSAllocatedUnfairLock(initialState: MusicState())

    private var source: AudioSource?
    private var analyzer: SpectralAnalyzer!
    private var tracker: BeatTracker!
    private var vibe = VibeClassifier()
    private let hop = 512
    private var frame: [Float] = []
    private var hopBuffer: [Float] = []

    // Smoothed + peak-normalized levels
    private var silent = true
    private var smooth = (rms: Float(0), low: Float(0), mid: Float(0), high: Float(0), centroid: Float(0))
    private var peak = (rms: Float(0.05), low: Float(0.02), mid: Float(0.02), high: Float(0.005), flux: Float(0.01))
    private var kick: Float = 0
    private var kickAvg: Float = 0
    private var framesSinceKick = 0

    // Bar accumulation
    private var barAcc = (energy: Float(0), low: Float(0), bright: Float(0), flux: Float(0), n: Float(0))
    private var barPeak = (energy: Float(0.05), low: Float(0.02), flux: Float(0.01))
    private var barIndex = 0
    private var lastVibe: Vibe = .chill

    public init(bus: EventBus) { self.bus = bus }

    public var state: MusicState { stateLock.withLock { $0 } }

    public func start(source: AudioSource) throws {
        stop()
        try source.start()
        queue.sync {
            self.source = source
            self.analyzer = SpectralAnalyzer(size: 2048, sampleRate: Float(source.sampleRate))
            self.tracker = BeatTracker(frameRate: source.sampleRate / Double(self.hop))
            self.frame = [Float](repeating: 0, count: 2048)
            self.hopBuffer = [Float](repeating: 0, count: self.hop)
            self.vibe = VibeClassifier()
        }
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now(), repeating: .milliseconds(5))
        t.setEventHandler { [weak self] in self?.drain() }
        t.resume()
        timer = t
    }

    public func stop() {
        timer?.cancel()
        timer = nil
        queue.sync {
            source?.stop()
            source = nil
        }
    }

    /// Tap tempo / ×2 / ÷2 from the control panel.
    public func setManualTempo(_ bpm: Double, resetPhase: Bool) {
        queue.async { self.tracker?.setManual(bpm: bpm, resetPhase: resetPhase) }
    }

    private func drain() {
        guard let source else { return }
        while source.ring.read(into: &hopBuffer, count: hop) {
            frame.removeFirst(hop)
            frame.append(contentsOf: hopBuffer)
            let f = frame.withUnsafeBufferPointer { analyzer.process($0.baseAddress!) }
            step(f)
        }
    }

    private func step(_ f: SpectralFrame) {
        silent = f.rms < 1e-5
        // Level smoothing (~100 ms) and slow-decaying peaks for normalization.
        let a: Float = 0.12
        smooth.rms += (f.rms - smooth.rms) * a
        smooth.low += (f.low - smooth.low) * a
        smooth.mid += (f.mid - smooth.mid) * a
        smooth.high += (f.high - smooth.high) * a
        smooth.centroid += (f.centroid - smooth.centroid) * 0.05
        let decay: Float = 0.99995
        peak.rms = max(peak.rms * decay, smooth.rms, 0.02)
        peak.low = max(peak.low * decay, smooth.low, 0.005)
        peak.mid = max(peak.mid * decay, smooth.mid, 0.005)
        peak.high = max(peak.high * decay, smooth.high, 0.001)
        peak.flux = max(peak.flux * decay, f.flux, 0.001)

        // Kick pulse: low-band onset well above its running average.
        kickAvg += (f.lowFlux - kickAvg) * 0.02
        framesSinceKick += 1
        kick *= 0.88
        var kicked = false
        if f.lowFlux > kickAvg * 2.5 + 0.002, framesSinceKick > Int(tracker.frameRate * 0.15) {
            kick = 1
            framesSinceKick = 0
            kicked = true
        }

        // Onset strength for the beat tracker: broadband flux with extra weight on the kick range.
        let onset = f.flux + f.lowFlux
        let beat = tracker.process(onset: onset, lowEnergy: f.low)

        barAcc.energy += smooth.rms
        barAcc.low += smooth.low
        barAcc.bright += min(1, smooth.centroid / 5000)
        barAcc.flux += f.flux
        barAcc.n += 1

        var vibeChange: Vibe?
        if let beat, beat.isDownbeat {
            barIndex += 1
            vibeChange = finishBar()
        }

        var s = MusicState()
        s.time = CACurrentMediaTime()
        s.bpm = tracker.bpm
        s.beatPhase = tracker.phase
        s.beatIndex = tracker.beatIndex
        s.beatInBar = tracker.beatInBar
        s.barIndex = barIndex
        s.confidence = tracker.confidence
        s.vibe = vibe.vibe
        s.energy = min(1, smooth.rms / peak.rms)
        s.level = smooth.rms
        s.silent = silent
        s.low = min(1, smooth.low / peak.low)
        s.mid = min(1, smooth.mid / peak.mid)
        s.high = min(1, smooth.high / peak.high)
        s.brightness = min(1, smooth.centroid / 5000)
        s.kick = kick
        let snapshot = s
        stateLock.withLock { $0 = snapshot }

        if kicked { bus.publish(.kick) }
        if let beat { bus.publish(.beat(index: beat.index, beatInBar: beat.beatInBar)) }
        if beat?.isDownbeat == true { bus.publish(.bar(index: barIndex)) }
        if let vibeChange {
            bus.publish(.vibeChanged(vibeChange))
            if vibeChange == .drop { bus.publish(.drop) }
        }
    }

    private func finishBar() -> Vibe? {
        guard barAcc.n > 0 else { return nil }
        let n = barAcc.n
        let e = barAcc.energy / n, l = barAcc.low / n, fl = barAcc.flux / n
        let barDecay: Float = 0.995
        barPeak.energy = max(barPeak.energy * barDecay, e, 0.02)
        barPeak.low = max(barPeak.low * barDecay, l, 0.005)
        barPeak.flux = max(barPeak.flux * barDecay, fl, 0.001)
        let features = BarFeatures(energy: e / barPeak.energy, low: l / barPeak.low,
                                   brightness: barAcc.bright / n, onsetDensity: fl / barPeak.flux)
        barAcc = (0, 0, 0, 0, 0)
        return vibe.update(bar: features)
    }
}
