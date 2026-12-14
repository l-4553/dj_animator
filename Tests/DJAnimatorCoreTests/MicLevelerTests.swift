import Foundation
import Testing
@testable import DJAnimatorCore

/// RMS of the last second after feeding `seconds` of a 110 Hz tone with the given RMS through the leveler.
private func leveled(_ rms: Float, seconds: Int, _ l: inout MicLeveler) -> Float {
    let rate = 48_000, block = 512
    var last: [Float] = [], t = 0
    while t < seconds * rate {
        var x = (0..<block).map { Float(sin(Double(t + $0) * 2 * .pi * 110 / Double(rate))) * rms * Float(2).squareRoot() }
        x.withUnsafeMutableBufferPointer { l.process($0.baseAddress!, count: block) }
        if t >= (seconds - 1) * rate { last += x }
        t += block
    }
    return (last.reduce(0) { $0 + $1 * $1 } / Float(last.count)).squareRoot()
}

@Test func quietAndLoudMusicEndUpEquallyLoud() {
    var near = MicLeveler(sampleRate: 48_000), far = MicLeveler(sampleRate: 48_000)
    #expect(abs(leveled(0.3, seconds: 3, &near) - MicLeveler.target) < 0.02)
    #expect(abs(leveled(0.01, seconds: 3, &far) - MicLeveler.target) < 0.02)
}

@Test func roomNoiseCountsAsNoMusic() {
    // 0.0015 is the level below which the curtain closes.
    var l = MicLeveler(sampleRate: 48_000)
    #expect(leveled(0.0008, seconds: 3, &l) < 0.0015)
    _ = leveled(0.1, seconds: 3, &l)
    #expect(leveled(0.0008, seconds: 3, &l) < 0.0015)
}
