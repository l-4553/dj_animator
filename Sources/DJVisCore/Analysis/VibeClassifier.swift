import Foundation

public enum Vibe: String, Codable, CaseIterable, Sendable {
    case chill, build, drop, breakdown
}

/// Features summarized over one bar, normalized to roughly 0...1 against the recent loudest level.
public struct BarFeatures: Sendable {
    public var energy: Float
    public var low: Float
    public var brightness: Float
    public var onsetDensity: Float

    public init(energy: Float, low: Float, brightness: Float = 0.5, onsetDensity: Float = 0.5) {
        self.energy = energy
        self.low = low
        self.brightness = brightness
        self.onsetDensity = onsetDensity
    }
}

/// Bar-level state machine: chill → build → drop → breakdown → (build → drop …).
/// Drops commit immediately; every other change needs two bars in agreement.
public struct VibeClassifier: Sendable {
    public private(set) var vibe: Vibe = .chill
    private var history: [BarFeatures] = []
    private var candidate: Vibe?
    private var candidateBars = 0
    private var quietBars = 0

    public init() {}

    /// Returns the new vibe if it changed with this bar.
    public mutating func update(bar: BarFeatures) -> Vibe? {
        defer {
            history.append(bar)
            if history.count > 16 { history.removeFirst() }
        }
        let next = classify(bar)
        guard next != vibe else { candidate = nil; return nil }
        if next == .drop {
            return commit(next)
        }
        if candidate == next {
            candidateBars += 1
        } else {
            candidate = next
            candidateBars = 1
        }
        return candidateBars >= 2 ? commit(next) : nil
    }

    private mutating func commit(_ v: Vibe) -> Vibe {
        vibe = v
        candidate = nil
        candidateBars = 0
        return v
    }

    private mutating func classify(_ bar: BarFeatures) -> Vibe {
        let e = bar.energy, l = bar.low
        let recent = history.suffix(4)
        let older = history.suffix(8).prefix(max(0, history.suffix(8).count - 4))
        let recentE = recent.isEmpty ? e : recent.map(\.energy).reduce(0, +) / Float(recent.count)
        let olderE = older.isEmpty ? recentE : older.map(\.energy).reduce(0, +) / Float(older.count)
        let rising = (e + recentE) / 2 - olderE
        let recentDensity = recent.isEmpty ? bar.onsetDensity : recent.map(\.onsetDensity).reduce(0, +) / Float(recent.count)
        quietBars = e < 0.25 ? quietBars + 1 : 0

        // Full energy with the bass in: drop (or staying in it).
        if l > 0.6 && e > 0.6 { return .drop }
        if vibe == .drop && l > 0.45 && e > 0.45 { return .drop }

        // Bass pulled out after a drop: breakdown.
        if (vibe == .drop || vibe == .breakdown) && l < 0.35 {
            if rising > 0.06 || bar.onsetDensity > recentDensity + 0.15 { return .build }
            return quietBars >= 8 ? .chill : .breakdown
        }

        // Rising energy or thickening rhythm: build.
        if rising > 0.06 || (vibe == .build && rising > -0.02 && e > 0.3) { return .build }
        if bar.onsetDensity > recentDensity + 0.15 && e > 0.3 { return .build }

        if e < 0.45 { return .chill }
        return vibe == .breakdown ? .breakdown : (vibe == .drop ? .drop : .build)
    }
}
