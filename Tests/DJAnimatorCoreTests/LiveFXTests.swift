import Foundation
import Testing
@testable import DJAnimatorCore

@Suite struct LiveFXTests {
    static let sr = 48_000.0

    /// Runs `seconds` of `signal(sampleIndex)` (mono, sent to both sides) through a fresh LiveFX at 120 BPM.
    /// `control(sampleIndex, fx)` runs before every 256-sample block, to press and release keys.
    static func render(seconds: Double, signal: (Int) -> Float,
                       control: (Int, LiveFX) -> Void = { _, _ in }) -> (l: [Float], r: [Float], input: [Float]) {
        let fx = LiveFX()
        fx.bpm = 120
        fx.prepare(sampleRate: sr)
        let n = Int(seconds * sr)
        let input = (0..<n).map(signal)
        var l = input, r = input
        let block = 256
        var start = 0
        while start < n {
            let count = min(block, n - start)
            control(start, fx)
            l.withUnsafeMutableBufferPointer { lp in
                r.withUnsafeMutableBufferPointer { rp in
                    fx.process(left: lp.baseAddress! + start, right: rp.baseAddress! + start, frames: count)
                }
            }
            start += count
        }
        return (l, r, input)
    }

    static func sine(_ freq: Double, _ amp: Float = 0.5) -> (Int) -> Float {
        { i in amp * Float(sin(2 * .pi * freq * Double(i) / sr)) }
    }

    static func noise(seed: UInt64 = 7) -> (Int) -> Float {
        { i in
            var x = UInt64(i) &* 6364136223846793005 &+ seed
            x ^= x >> 33; x &*= 0xff51afd7ed558ccd; x ^= x >> 33
            return Float(Double(x % 10_000) / 10_000 - 0.5) * 0.6
        }
    }

    static func rms(_ x: [Float], _ from: Double, _ to: Double) -> Float {
        let a = Int(from * sr), b = Int(to * sr)
        let s = x[a..<b].reduce(Float(0)) { $0 + $1 * $1 }
        return sqrt(s / Float(b - a))
    }

    /// Frequency from positive-going zero crossings.
    static func frequency(_ x: [Float], _ from: Double, _ to: Double) -> Double {
        let a = Int(from * sr), b = Int(to * sr)
        var crossings = 0
        for i in a + 1..<b where x[i - 1] < 0 && x[i] >= 0 { crossings += 1 }
        return Double(crossings) / (to - from)
    }

    static func hold(_ effect: LiveFX.Effect, from: Double, to: Double) -> (Int, LiveFX) -> Void {
        { i, fx in
            let t = Double(i) / sr
            if t >= from && t < to { fx.press(effect) } else { fx.release(effect) }
        }
    }

    @Test func idleIsExactPassthrough() {
        let out = Self.render(seconds: 1, signal: Self.noise())
        let maxDiff = zip(out.l, out.input).map { abs($0 - $1) }.max()!
        #expect(maxDiff < 1e-6)
        #expect(out.l == out.r)
    }

    @Test func loudMasterPassesUntouchedAndEffectsDontClip() {
        // Mastered tracks peak right below full scale: idle must not touch them, and adding echo/reverb
        // on top must stay within ±1 without the limiter pumping the dry level far down.
        // (Broadband input: a pure sine would partly cancel against its own ½-beat echo.)
        // Sum of four noises: peaks ≈ 3 × RMS like real music, never above 0.9.
        let loud: (Int) -> Float = { i in (1...4).reduce(0) { $0 + Self.noise(seed: UInt64($1) * 7919)(i) } * 0.75 }
        let idle = Self.render(seconds: 1, signal: loud)
        #expect(zip(idle.l, idle.input).allSatisfy { abs($0 - $1) < 1e-6 })
        let wet = Self.render(seconds: 3, signal: loud) { i, fx in
            if Double(i) / Self.sr < 2 { fx.press(.echo); fx.press(.reverb) } else { fx.releaseAll() }
        }
        #expect(wet.l.allSatisfy { abs($0) <= 1 } && wet.r.allSatisfy { abs($0) <= 1 })
        #expect(Self.rms(wet.l, 1.0, 2.0) > Self.rms(idle.l, 0.2, 0.8) * 0.9)
    }

    @Test func echoRepeatsHalfABeatLaterPingPong() {
        // One click at 0.1 s with echo held; at 120 BPM ½ beat = 0.25 s = 12 000 samples.
        let click = Int(0.1 * Self.sr)
        let out = Self.render(seconds: 1.5, signal: { $0 == click ? 1 : 0 }, control: Self.hold(.echo, from: 0, to: 0.2))
        let firstL = out.l.indices.dropFirst(click + 100).max { abs(out.l[$0]) < abs(out.l[$1]) }!
        #expect(abs(firstL - (click + 12_000)) < 30)
        // Second repeat comes back on the right, after the key was released (tail rings out).
        let secondR = out.r.indices.dropFirst(click + 100).max { abs(out.r[$0]) < abs(out.r[$1]) }!
        #expect(abs(secondR - (click + 24_000)) < 60)
        #expect(abs(out.r[secondR]) > 0.03)
    }

    @Test func reverbTailRingsOutAndDecays() {
        let burst = Self.noise()
        let out = Self.render(seconds: 12, signal: { $0 < Int(0.3 * Self.sr) ? burst($0) : 0 },
                              control: Self.hold(.reverb, from: 0, to: 0.3))
        let early = Self.rms(out.l, 0.5, 1.0), late = Self.rms(out.l, 3.0, 3.5), end = Self.rms(out.l, 11, 12)
        #expect(early > 0.01)
        #expect(late < early * 0.5)
        #expect(end < 1e-4)
    }

    @Test func fadeGoesOutWhileHeldAndBackInAfterRelease() {
        let out = Self.render(seconds: 5.5, signal: Self.sine(440), control: Self.hold(.fade, from: 0.5, to: 2.8))
        let full = Self.rms(out.l, 0.1, 0.4)
        #expect(Self.rms(out.l, 0.9, 1.0) < full * 0.5)
        #expect(Self.rms(out.l, 1.6, 2.8) < full * 0.01) // 2 beats = 1 s at 120 BPM
        // Released at 2.8 s: rises gradually, full again after 2 beats.
        let rising = Self.rms(out.l, 3.2, 3.4)
        #expect(rising > full * 0.1 && rising < full * 0.6)
        #expect(abs(Self.rms(out.l, 4.9, 5.4) - full) < full * 0.02)
    }

    @Test func fadeReleasedHalfwayComesBackFromWhereItWas() {
        let out = Self.render(seconds: 3, signal: Self.sine(440), control: Self.hold(.fade, from: 0.5, to: 0.75))
        let full = Self.rms(out.l, 0.1, 0.4)
        let low = Self.rms(out.l, 0.73, 0.77)
        #expect(low > full * 0.4 && low < full * 0.7) // ¼ of the way: (1 − 0.25)² ≈ 0.56
        #expect(Self.rms(out.l, 0.85, 0.95) > low) // turned around right away
        #expect(abs(Self.rms(out.l, 1.1, 1.5) - full) < full * 0.02) // same ¼ s back up
    }

    @Test func pitchGoesDownAnOctave() {
        let out = Self.render(seconds: 2.5, signal: Self.sine(440), control: Self.hold(.pitchDown, from: 0.5, to: 2))
        #expect(abs(Self.frequency(out.l, 0.1, 0.5) - 440) < 5)
        #expect(abs(Self.frequency(out.l, 1.3, 1.9) - 220) < 8) // 1 beat glide is over by 1.0 s
        #expect(Self.rms(out.l, 1.3, 1.9) > 0.2)
        #expect(abs(Self.frequency(out.l, 2.2, 2.5) - 440) < 5)
    }

    @Test func pitchGoesUpAnOctave() {
        let out = Self.render(seconds: 2.5, signal: Self.sine(440), control: Self.hold(.pitchUp, from: 0.5, to: 2))
        #expect(abs(Self.frequency(out.l, 1.3, 1.9) - 880) < 15)
        #expect(Self.rms(out.l, 1.3, 1.9) > 0.2)
        #expect(abs(Self.frequency(out.l, 2.2, 2.5) - 440) < 5)
    }

    @Test func filterSweepsHighsAway() {
        let highs = Self.render(seconds: 2.5, signal: Self.sine(5000), control: Self.hold(.filter, from: 0.5, to: 2.5))
        #expect(Self.rms(highs.l, 2.0, 2.4) < Self.rms(highs.l, 0.1, 0.4) * 0.01)
        let lows = Self.render(seconds: 2.5, signal: Self.sine(80), control: Self.hold(.filter, from: 0.5, to: 2.5))
        #expect(Self.rms(lows.l, 2.0, 2.4) > Self.rms(lows.l, 0.1, 0.4) * 0.7)
    }

    @Test func rollLoopsAQuarterBeat() {
        let out = Self.render(seconds: 2, signal: Self.noise(), control: Self.hold(.roll, from: 0.5, to: 1.8))
        let period = 6000 // ¼ beat at 120 BPM
        var maxDiff: Float = 0
        for i in Int(0.7 * Self.sr)..<Int(1.4 * Self.sr) {
            let phase = (i - Int(0.5 * Self.sr)) % period
            guard phase > 60, phase < period - 60 else { continue } // skip the seam fade
            maxDiff = max(maxDiff, abs(out.l[i] - out.l[i + period]))
        }
        #expect(maxDiff < 1e-5)
        // Live again shortly after release.
        let after = Int(1.85 * Self.sr)
        #expect(abs(out.l[after] - out.input[after]) < 1e-5)
    }

    @Test func everythingAtOnceStaysBoundedAndRecovers() {
        let loud: (Int) -> Float = { i in Self.noise()(i) * 3 }
        let out = Self.render(seconds: 25, signal: loud) { i, fx in
            for e in LiveFX.Effect.allCases {
                if Double(i) / Self.sr < 5 { fx.press(e) } else { fx.release(e) }
            }
        }
        #expect(out.l.allSatisfy { $0.isFinite && abs($0) <= 1 })
        #expect(out.r.allSatisfy { $0.isFinite && abs($0) <= 1 })
        // Long after release (tails gone), quiet input passes through untouched again.
        let quiet = Self.render(seconds: 25, signal: Self.sine(300, 0.3)) { i, fx in
            for e in LiveFX.Effect.allCases {
                if Double(i) / Self.sr < 3 { fx.press(e) } else { fx.release(e) }
            }
        }
        let tailEnd = Int(22 * Self.sr)
        let diff = (tailEnd..<quiet.l.count).map { abs(quiet.l[$0] - quiet.input[$0]) }.max()!
        #expect(diff < 1e-4)
    }

    @Test func pressingAndReleasingIsClickFree() {
        // Tap every effect on a steady sine; no sample-to-sample jump may be far above the sine's own slope.
        let out = Self.render(seconds: 6, signal: Self.sine(220, 0.4)) { i, fx in
            let t = Double(i) / Self.sr
            for (k, e) in LiveFX.Effect.allCases.enumerated() where e != .roll {
                let on = t > 0.3 + Double(k) * 0.8 && t < 0.7 + Double(k) * 0.8
                if on { fx.press(e) } else { fx.release(e) }
            }
        }
        let sineSlope: Float = 0.4 * 2 * .pi * 220 / Float(Self.sr)
        var worst: Float = 0
        for i in 1..<out.l.count { worst = max(worst, abs(out.l[i] - out.l[i - 1])) }
        #expect(worst < sineSlope * 4)
    }
}
