import AppKit
import CoreAudio
import DJAnimatorCore
import Foundation

/// Debug: DJANIMATOR_FX_SELFTEST=<log path> checks live FX on the real audio hardware. Play a steady 440 Hz tone
/// (e.g. `afplay tone.wav`) and launch the app; it switches live FX on, holds each effect, records what DJ Animator
/// actually sends to the output (a tap on its own process) and writes the measurements plus PASS/FAIL, then quits.
@MainActor
enum FXSelfTest {
    static func run(model: AppModel) {
        let path = ProcessInfo.processInfo.environment["DJANIMATOR_FX_SELFTEST"] ?? "/tmp/djanimator-fx-selftest.log"
        Task { @MainActor in
            var log = ""
            var failures = 0
            func say(_ line: String) { log += line + "\n"; print(line) }
            func check(_ ok: Bool, _ line: String) {
                if !ok { failures += 1 }
                say((ok ? "PASS " : "FAIL ") + line)
            }
            func wait(_ s: Double) async { try? await Task.sleep(for: .seconds(s)) }

            await wait(3)
            guard let tap = model.systemAudioTap else { say("FAIL no system tap (source error: \(model.sourceError ?? "-"))"); finish(log, path); return }
            let monitor = OwnOutputMonitor()
            do { try await Task.detached { try monitor.start() }.value } catch { say("FAIL monitor: \(error)"); finish(log, path); return }
            let sr = tap.sampleRate
            func measure(after settle: Double, for length: Double) async -> [Float] {
                await wait(settle); _ = monitor.take()
                await wait(length); return monitor.take()
            }

            var out = await measure(after: 0.3, for: 0.5)
            check(rms(out) < 1e-4, String(format: "FX off: DJ Animator outputs nothing (rms %.5f)", rms(out)))

            model.liveFXOn = true
            check(model.liveFXOn && tap.isPlayingThrough, "FX on (error: \(model.liveFXError ?? "none"))")
            out = await measure(after: 0.8, for: 1.0)
            let dryRMS = rms(out)
            check(abs(frequency(out, sr) - 440) < 5 && dryRMS > 0.01,
                  String(format: "pass-through: %.1f Hz, rms %.4f", frequency(out, sr), dryRMS))

            model.liveFX.bpm = 120
            for (effect, want) in [(LiveFX.Effect.pitchDown, 220.0), (.pitchUp, 880.0)] {
                model.pressFX(effect)
                out = await measure(after: 0.8, for: 1.0)
                model.releaseFX(effect)
                check(abs(frequency(out, sr) - want) < want / 40,
                      String(format: "%@: %.1f Hz (want %.0f)", effect.title, frequency(out, sr), want))
                out = await measure(after: 0.4, for: 0.5)
                check(abs(frequency(out, sr) - 440) < 5, String(format: "after %@ release: %.1f Hz", effect.title, frequency(out, sr)))
            }

            model.pressFX(.fade)
            out = await measure(after: 2.1, for: 0.3)
            model.releaseFX(.fade)
            check(rms(out) < dryRMS * 0.02, String(format: "fade (held 2 beats): rms %.5f (dry %.4f)", rms(out), dryRMS))
            let rising = await measure(after: 0.3, for: 0.2)
            out = await measure(after: 1.9, for: 0.3)
            check(rms(rising) > dryRMS * 0.05 && rms(rising) < dryRMS * 0.8 && abs(rms(out) - dryRMS) < dryRMS * 0.1,
                  String(format: "fade (released): rising rms %.4f, after 2 beats %.4f", rms(rising), rms(out)))

            model.pressFX(.filter)
            out = await measure(after: 1.2, for: 0.4)
            model.releaseFX(.filter)
            check(rms(out) < dryRMS * 0.7, String(format: "filter: rms %.4f (440 Hz above the 250 Hz end)", rms(out)))

            model.pressFX(.roll)
            out = await measure(after: 0.3, for: 0.5)
            model.releaseFX(.roll)
            check(rms(out) > dryRMS * 0.3, String(format: "roll: rms %.4f", rms(out)))

            for effect in [LiveFX.Effect.echo, .reverb] {
                await wait(0.5)
                model.pressFX(effect)
                out = await measure(after: 0.5, for: 0.5)
                model.releaseFX(effect)
                // On a pure sine the delayed copies add or partly cancel depending on the (detected) BPM,
                // so only check that the wet signal is mixed in audibly, cleanly and in tune.
                // Timing, tails and loudness on music-like signals are covered by LiveFXTests.
                let peak = out.map(abs).max() ?? 0, f = frequency(out, sr)
                check(abs(rms(out) - dryRMS) > dryRMS * 0.05 && peak <= 1 && abs(f - 440) < 5,
                      String(format: "%@: rms %.4f (dry %.4f), peak %.3f, %.1f Hz", effect.title, rms(out), dryRMS, peak, f))
            }

            let stats = tap.fxStats
            let budget = 256 / sr * 1_000_000
            check(stats.callbacks > 100 && Double(stats.worstMicros) < budget * 0.5,
                  "FX render: \(stats.callbacks) callbacks, slowest \(stats.worstMicros) µs (buffer \(Int(budget)) µs)")

            model.liveFXOn = false
            out = await measure(after: 0.3, for: 0.5)
            check(!tap.isPlayingThrough && rms(out) < 1e-4, String(format: "FX off again: DJ Animator output rms %.5f", rms(out)))

            say(failures == 0 ? "ALL PASSED" : "\(failures) FAILED")
            monitor.stop()
            finish(log, path)
        }
    }

    private static func finish(_ log: String, _ path: String) {
        try? log.write(toFile: path, atomically: true, encoding: .utf8)
        NSApp.terminate(nil)
    }

    private static func rms(_ x: [Float]) -> Float {
        x.isEmpty ? 0 : sqrt(x.reduce(0) { $0 + $1 * $1 } / Float(x.count))
    }

    private static func frequency(_ x: [Float], _ sr: Double) -> Double {
        guard x.count > 1000 else { return 0 }
        var crossings = 0
        for i in 1..<x.count where x[i - 1] < 0 && x[i] >= 0 { crossings += 1 }
        return Double(crossings) / (Double(x.count) / sr)
    }
}

/// Records the left channel of everything this process plays, via a tap on our own process.
private final class OwnOutputMonitor: @unchecked Sendable {
    private var tap = AudioObjectID(kAudioObjectUnknown), aggregate = AudioObjectID(kAudioObjectUnknown)
    private var proc: AudioDeviceIOProcID?
    private let lock = NSLock()
    private var samples: [Float] = []

    func start() throws {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject,
                                                 mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var pid = ProcessInfo.processInfo.processIdentifier, me = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, UInt32(MemoryLayout<pid_t>.size), &pid, &size, &me)
        guard me != kAudioObjectUnknown else { throw CocoaError(.featureUnsupported) }

        let desc = CATapDescription(stereoMixdownOfProcesses: [me])
        desc.uuid = UUID()
        desc.isPrivate = true
        var status = AudioHardwareCreateProcessTap(desc, &tap)
        guard status == noErr else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
        let outputUID = try SystemAudioTap.defaultOutputUID()
        let config: [String: Any] = [
            kAudioAggregateDeviceNameKey: "DJ Animator FX Monitor",
            kAudioAggregateDeviceUIDKey: UUID().uuidString,
            kAudioAggregateDeviceMainSubDeviceKey: outputUID,
            kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
            kAudioAggregateDeviceIsPrivateKey: true,
            kAudioAggregateDeviceTapAutoStartKey: true,
            kAudioAggregateDeviceTapListKey: [[kAudioSubTapUIDKey: desc.uuid.uuidString]],
        ]
        status = AudioHardwareCreateAggregateDevice(config as CFDictionary, &aggregate)
        guard status == noErr else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
        status = AudioDeviceCreateIOProcIDWithBlock(&proc, aggregate, DispatchQueue(label: "djanimator.fx-monitor")) { [weak self] _, input, _, _, _ in
            guard let self else { return }
            let list = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
            guard let buf = list.last, let data = buf.mData?.assumingMemoryBound(to: Float.self) else { return }
            let channels = max(1, Int(buf.mNumberChannels)), frames = Int(buf.mDataByteSize) / 4 / channels
            self.lock.lock()
            for f in 0..<frames { self.samples.append(data[f * channels]) }
            self.lock.unlock()
        }
        guard status == noErr else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }
        AudioDeviceStart(aggregate, proc)
    }

    func take() -> [Float] {
        lock.lock()
        defer { samples = []; lock.unlock() }
        return samples
    }

    func stop() {
        AudioDeviceStop(aggregate, proc)
        if let proc { AudioDeviceDestroyIOProcID(aggregate, proc) }
        AudioHardwareDestroyAggregateDevice(aggregate)
        AudioHardwareDestroyProcessTap(tap)
    }
}
