import QuartzCore

/// Snapshot of the analysis, published ~90×/s. Renderers extrapolate the beat phase
/// with `beatPhase(at:)` so animations stay smooth at any frame rate.
public struct MusicState: Sendable {
    public var time: CFTimeInterval = 0
    public var bpm: Double = 120
    public var beatPhase: Double = 0
    public var beatIndex: Int = 0
    public var beatInBar: Int = 0
    public var barIndex: Int = 0
    public var confidence: Double = 0
    public var vibe: Vibe = .chill

    /// Instantaneous levels, smoothed, normalized ~0...1 against the recent peak.
    public var energy: Float = 0
    public var low: Float = 0
    public var mid: Float = 0
    public var high: Float = 0
    public var brightness: Float = 0
    /// Short decaying pulse (1 → 0) after each detected kick-range onset.
    public var kick: Float = 0
    /// Absolute (not normalized) loudness, RMS of the signal: ~0 when nothing plays.
    public var level: Float = 0
    /// The latest analysis frame (~46 ms) is digital silence: nothing plays at all.
    public var silent = true

    public init() {}

    /// Continuous beat position (beatIndex + phase), extrapolated to `now`.
    public func beatPosition(at now: CFTimeInterval) -> Double {
        Double(beatIndex) + beatPhase + max(0, now - time) * bpm / 60
    }

    /// 0..<1 position in the current beat at `now`.
    public func beatPhase(at now: CFTimeInterval) -> Double {
        let p = beatPosition(at: now)
        return p - floor(p)
    }

    /// 0..<1 position in the current bar at `now`.
    public func barPhase(at now: CFTimeInterval) -> Double {
        let beats = Double(beatInBar) + beatPhase + max(0, now - time) * bpm / 60
        return (beats / 4).truncatingRemainder(dividingBy: 1)
    }
}
