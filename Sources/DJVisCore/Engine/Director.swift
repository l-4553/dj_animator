import Foundation

/// Decides which scene of the current act is on screen.
///
/// - Switches on phrase boundaries once a scene has run `minBars`, if another scene fits the vibe better.
/// - Forces a switch after `maxBars` so the show keeps moving.
/// - Jumps straight to the best drop scene when a drop hits.
public struct Director {
    public enum Reason: String, Sendable { case start, phrase, maxBars, drop, vibe, manual, curtain }

    public struct Change: Equatable, Sendable {
        public var sceneID: String
        public var reason: Reason
    }

    public private(set) var manifest: ActManifest
    public private(set) var current: String
    public private(set) var barsInScene = 0
    public var locked = false
    /// When set, scenes switch after exactly this many bars (picking the next by vibe), instead of
    /// the act's minBars/maxBars/phrase rules. Drops still jump right away.
    public var fixedBars: Int?
    /// The scene on screen was picked by hand: a detected drop doesn't jump away before its minBars.
    private var manualPick = false
    private var rng: SplitMix64

    public init(manifest: ActManifest, seed: UInt64 = UInt64.random(in: 0...UInt64.max)) {
        precondition(!manifest.scenes.isEmpty, "An act needs at least one scene")
        self.manifest = manifest
        rng = SplitMix64(seed: seed)
        current = manifest.scenes.max(by: { $0.affinity(.chill) < $1.affinity(.chill) })!.id
    }

    private var rule: ActManifest.SceneRule {
        manifest.scenes.first { $0.id == current } ?? manifest.scenes[0]
    }

    /// Call on every bar (downbeat).
    public mutating func onBar(index: Int, vibe: Vibe) -> Change? {
        barsInScene += 1
        guard !locked, manifest.scenes.count > 1 else { return nil }
        if let fixedBars {
            return barsInScene >= max(1, fixedBars) ? switchTo(pick(for: vibe, excluding: current), reason: .maxBars) : nil
        }
        let r = rule
        if barsInScene >= r.maxBars {
            return switchTo(pick(for: vibe, excluding: current), reason: .maxBars)
        }
        guard barsInScene >= r.minBars, index % manifest.phraseBars == 0 else { return nil }
        let best = pick(for: vibe, excluding: current)
        let bestAffinity = manifest.scenes.first { $0.id == best }?.affinity(vibe) ?? 0
        // Leave if the current scene fits poorly, or occasionally just for variety.
        if r.affinity(vibe) + 0.25 < bestAffinity || rng.nextDouble() < 0.35 {
            return switchTo(best, reason: .phrase)
        }
        return nil
    }

    /// Call when the vibe classifier fires a drop.
    public mutating func onDrop() -> Change? {
        guard !locked, barsInScene >= 2 || rule.affinity(.drop) < 0.5 else { return nil }
        guard !manualPick || barsInScene >= (fixedBars ?? rule.minBars) else { return nil }
        let best = pick(for: .drop, excluding: current)
        guard best != current else { return nil }
        return switchTo(best, reason: .drop)
    }

    /// The curtain shut: it opens on another scene (picked by vibe).
    public mutating func onCurtainClosed(vibe: Vibe) -> Change? {
        guard !locked, manifest.scenes.count > 1 else { return nil }
        return switchTo(pick(for: vibe, excluding: current), reason: .curtain)
    }

    /// Manual override from the control panel. Picking the scene that's already on restarts its timer.
    public mutating func select(_ id: String) -> Change? {
        guard manifest.scenes.contains(where: { $0.id == id }) else { return nil }
        guard id != current else {
            barsInScene = 0
            manualPick = true
            return nil
        }
        let change = switchTo(id, reason: .manual)
        manualPick = true
        return change
    }

    /// Weighted random choice by vibe affinity among the other scenes.
    private mutating func pick(for vibe: Vibe, excluding: String) -> String {
        let candidates = manifest.scenes.filter { $0.id != excluding }
        guard !candidates.isEmpty else { return excluding }
        let weights = candidates.map { pow(max(0.02, $0.affinity(vibe)), 2) }
        var x = rng.nextDouble() * weights.reduce(0, +)
        for (c, w) in zip(candidates, weights) {
            x -= w
            if x <= 0 { return c.id }
        }
        return candidates.last!.id
    }

    private mutating func switchTo(_ id: String, reason: Reason) -> Change {
        current = id
        barsInScene = 0
        manualPick = false
        return Change(sceneID: id, reason: reason)
    }
}

/// Small seedable RNG so director decisions are reproducible in tests.
public struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
    public mutating func nextDouble() -> Double { Double(next() >> 11) / Double(1 << 53) }
}
