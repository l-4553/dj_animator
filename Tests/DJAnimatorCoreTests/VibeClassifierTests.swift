import Testing
@testable import DJAnimatorCore

@Suite struct VibeClassifierTests {
    private func feed(_ c: inout VibeClassifier, _ bars: [BarFeatures]) -> [Vibe] {
        bars.compactMap { c.update(bar: $0) }
    }

    @Test func fullArc() {
        var c = VibeClassifier()
        let chill = Array(repeating: BarFeatures(energy: 0.2, low: 0.15), count: 8)
        #expect(feed(&c, chill).isEmpty)
        #expect(c.vibe == .chill)

        let build = (0..<8).map { BarFeatures(energy: 0.3 + Float($0) * 0.05, low: 0.3) }
        _ = feed(&c, build)
        #expect(c.vibe == .build)

        // Drops commit on the very first bar.
        #expect(c.update(bar: BarFeatures(energy: 0.95, low: 0.95)) == .drop)
        _ = feed(&c, Array(repeating: BarFeatures(energy: 0.9, low: 0.9), count: 8))
        #expect(c.vibe == .drop)

        // Bass out: breakdown after two bars of agreement.
        #expect(c.update(bar: BarFeatures(energy: 0.4, low: 0.1)) == nil)
        #expect(c.update(bar: BarFeatures(energy: 0.4, low: 0.1)) == .breakdown)
    }

    @Test func singleBarBlipDoesNotFlip() {
        var c = VibeClassifier()
        _ = feed(&c, Array(repeating: BarFeatures(energy: 0.2, low: 0.15), count: 8))
        #expect(c.update(bar: BarFeatures(energy: 0.5, low: 0.3)) == nil)
        #expect(c.update(bar: BarFeatures(energy: 0.2, low: 0.15)) == nil)
        #expect(c.vibe == .chill)
    }
}
