import Foundation
import Testing
@testable import DJAnimatorCore

@Suite struct DirectorTests {
    let manifest = ActManifest(id: "test", name: "Test", phraseBars: 8, scenes: [
        .init(id: "calm", vibes: [.chill: 1, .breakdown: 0.8], minBars: 8, maxBars: 32),
        .init(id: "party", vibes: [.drop: 1], minBars: 4, maxBars: 16),
        .init(id: "rise", vibes: [.build: 1], minBars: 4, maxBars: 16),
    ])

    @Test func startsOnChillScene() {
        #expect(Director(manifest: manifest, seed: 1).current == "calm")
    }

    @Test func dropJumpsToDropScene() {
        var d = Director(manifest: manifest, seed: 1)
        for i in 1...3 { _ = d.onBar(index: i, vibe: .build) }
        #expect(d.onDrop() == .init(sceneID: "party", reason: .drop))
    }

    @Test func respectsMinBarsAndPhrase() {
        var d = Director(manifest: manifest, seed: 1)
        for i in 1...7 { #expect(d.onBar(index: i, vibe: .drop) == nil) }
        // Bar 8 is a phrase boundary and minBars is reached; "party" fits drop far better.
        #expect(d.onBar(index: 8, vibe: .drop)?.sceneID == "party")
    }

    @Test func forcesSwitchAtMaxBars() {
        var d = Director(manifest: manifest, seed: 1)
        _ = d.select("party")
        var change: Director.Change?
        for i in 1...16 where change == nil {
            change = d.onBar(index: i * 8 + 1, vibe: .drop) // never a phrase boundary
        }
        #expect(change?.reason == .maxBars)
    }

    @Test func lockPreventsChanges() {
        var d = Director(manifest: manifest, seed: 1)
        d.locked = true
        for i in 1...40 { #expect(d.onBar(index: i, vibe: .drop) == nil) }
        #expect(d.onDrop() == nil)
    }

    @Test func manifestRoundTrip() throws {
        let json = """
        {"id":"pirates","name":"Pirates","phraseBars":16,
         "scenes":[{"id":"ship","vibes":{"drop":1,"bogus":0.5}}]}
        """
        let m = try JSONDecoder().decode(ActManifest.self, from: Data(json.utf8))
        #expect(m.scenes[0].vibes == [.drop: 1])
        #expect(m.scenes[0].minBars == 8)
        let again = try JSONDecoder().decode(ActManifest.self, from: JSONEncoder().encode(m))
        #expect(again == m)
    }
}
