import AudioToolbox
import CoreAudio
import Foundation
import Synchronization

public enum SystemAudioTapError: Error, CustomStringConvertible {
    case coreAudio(String, OSStatus)

    public var description: String {
        switch self {
        case let .coreAudio(step, status): "\(step) failed (OSStatus \(status))"
        }
    }
}

/// Captures everything the Mac plays via a Core Audio process tap (macOS 14.2+).
/// No virtual audio driver needed; the first start triggers the
/// "System Audio Recording" permission prompt.
///
/// Live FX use a second tap that is *muted while tapped*: its aggregate device only runs while FX are on,
/// and then the original playback is silenced and DJ Animator plays the music itself, through `fx`, on the same
/// output device. DJ Animator is excluded from both taps, so there's no feedback. The analysis always listens
/// to the first, unmuted tap, i.e. the untouched music.
public final class SystemAudioTap: AudioSource {
    public let ring = RingBuffer(capacity: 48_000 * 4)
    public private(set) var sampleRate: Double = 48_000
    public let fx: LiveFX?

    /// A process tap plus the private aggregate device that reads it.
    private struct TapDevice {
        var tap = AudioObjectID(kAudioObjectUnknown)
        var aggregate = AudioObjectID(kAudioObjectUnknown)
        var ioProc: AudioDeviceIOProcID?
        var channels = 2
        var interleaved = true
        /// The aggregate's rate, i.e. the output device's: the tap's stream is resampled to it,
        /// so it can differ from the tap's own format (48 kHz tap on 44.1 kHz speakers).
        var sampleRate = 48_000.0
    }

    private var listen: TapDevice?
    private var playThrough: TapDevice?
    private let listenQueue = DispatchQueue(label: "djanimator.tap-io", qos: .userInteractive)
    private let fxQueue = DispatchQueue(label: "djanimator.fx-io", qos: .userInteractive)
    private var monoScratch = [Float](repeating: 0, count: 8192)
    private let fxLeft = UnsafeMutablePointer<Float>.allocate(capacity: 8192)
    private let fxRight = UnsafeMutablePointer<Float>.allocate(capacity: 8192)
    private let listenLeft = UnsafeMutablePointer<Float>.allocate(capacity: 8192)
    private let listenRight = UnsafeMutablePointer<Float>.allocate(capacity: 8192)
    private let fxCallbacks = Atomic<Int>(0)
    private let fxWorstMicros = Atomic<Int>(0)
    public private(set) var isPlayingThrough = false

    public init(fx: LiveFX? = nil) {
        self.fx = fx
        for p in [fxLeft, fxRight, listenLeft, listenRight] { p.initialize(repeating: 0, count: 8192) }
    }

    /// FX render callbacks so far and the slowest one in µs (for self-checks).
    public var fxStats: (callbacks: Int, worstMicros: Int) {
        (fxCallbacks.load(ordering: .relaxed), fxWorstMicros.load(ordering: .relaxed))
    }

    public func start() throws {
        stop()
        let outputUID = try Self.defaultOutputUID()
        var device = try makeTapDevice(name: "DJ Animator Tap", mute: .unmuted, outputUID: outputUID)
        let channels = device.channels, interleaved = device.interleaved
        try check("AudioDeviceCreateIOProcIDWithBlock",
                  AudioDeviceCreateIOProcIDWithBlock(&device.ioProc, device.aggregate, listenQueue) { [weak self] _, inData, _, _, _ in
                      self?.listen(inData, channels: channels, interleaved: interleaved)
                  })
        listen = device
        sampleRate = device.sampleRate
        try check("AudioDeviceStart", AudioDeviceStart(device.aggregate, device.ioProc))
    }

    public func stop() {
        try? setPlayThrough(false)
        destroy(&playThrough)
        destroy(&listen)
    }

    deinit {
        stop()
        for p in [fxLeft, fxRight, listenLeft, listenRight] { p.deallocate() }
    }

    /// Live FX on: the original playback is muted and DJ Animator plays the music through `fx` instead.
    /// Off: back to listening only.
    public func setPlayThrough(_ on: Bool) throws {
        guard let fx, listen != nil, on != isPlayingThrough else { return }
        if on {
            if playThrough == nil {
                var device = try makeTapDevice(name: "DJ Animator FX", mute: .mutedWhenTapped, outputUID: Self.defaultOutputUID())
                let channels = device.channels, interleaved = device.interleaved
                let status = AudioDeviceCreateIOProcIDWithBlock(&device.ioProc, device.aggregate, fxQueue) { [weak self] _, inData, _, outData, _ in
                    self?.playThrough(inData, outData, channels: channels, interleaved: interleaved)
                }
                playThrough = device
                if status != noErr {
                    destroy(&playThrough)
                    throw SystemAudioTapError.coreAudio("FX output", status)
                }
            }
            guard let device = playThrough else { return }
            fx.prepare(sampleRate: device.sampleRate)
            try check("Starting FX output", AudioDeviceStart(device.aggregate, device.ioProc))
            isPlayingThrough = true
        } else if let device = playThrough {
            AudioDeviceStop(device.aggregate, device.ioProc)
            isPlayingThrough = false
        }
    }

    /// Tap (excluding DJ Animator) + private aggregate on the default output, without IO started.
    private func makeTapDevice(name: String, mute: CATapMuteBehavior, outputUID: String) throws -> TapDevice {
        let excluded = Self.ownProcessObject().map { [$0] } ?? []
        let desc = CATapDescription(stereoGlobalTapButExcludeProcesses: excluded)
        desc.uuid = UUID()
        desc.muteBehavior = mute
        desc.isPrivate = true
        desc.name = name

        var device = TapDevice()
        try check("AudioHardwareCreateProcessTap", AudioHardwareCreateProcessTap(desc, &device.tap))
        do {
            var asbd = AudioStreamBasicDescription()
            try getProperty(device.tap, kAudioTapPropertyFormat, &asbd)
            device.sampleRate = asbd.mSampleRate
            device.channels = Int(max(1, asbd.mChannelsPerFrame))
            device.interleaved = asbd.mFormatFlags & kAudioFormatFlagIsNonInterleaved == 0

            let aggregate: [String: Any] = [
                kAudioAggregateDeviceNameKey: "\(name) Aggregate",
                kAudioAggregateDeviceUIDKey: UUID().uuidString,
                kAudioAggregateDeviceMainSubDeviceKey: outputUID,
                kAudioAggregateDeviceIsPrivateKey: true,
                kAudioAggregateDeviceIsStackedKey: false,
                kAudioAggregateDeviceTapAutoStartKey: true,
                kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
                kAudioAggregateDeviceTapListKey: [[
                    kAudioSubTapDriftCompensationKey: true,
                    kAudioSubTapUIDKey: desc.uuid.uuidString,
                ]],
            ]
            try check("AudioHardwareCreateAggregateDevice",
                      AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &device.aggregate))
        } catch {
            AudioHardwareDestroyProcessTap(device.tap)
            throw error
        }
        var rate = Float64(0)
        if (try? getProperty(device.aggregate, kAudioDevicePropertyNominalSampleRate, &rate)) != nil, rate > 0 {
            device.sampleRate = rate
        }
        // Small buffers keep the FX path's added latency low; harmless if refused.
        var frames: UInt32 = 256
        var address = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyBufferFrameSize,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        AudioObjectSetPropertyData(device.aggregate, &address, 0, nil, UInt32(MemoryLayout<UInt32>.size), &frames)
        return device
    }

    private func destroy(_ device: inout TapDevice?) {
        guard let d = device else { return }
        if d.aggregate != kAudioObjectUnknown {
            AudioDeviceStop(d.aggregate, d.ioProc)
            if let proc = d.ioProc { AudioDeviceDestroyIOProcID(d.aggregate, proc) }
            AudioHardwareDestroyAggregateDevice(d.aggregate)
        }
        if d.tap != kAudioObjectUnknown { AudioHardwareDestroyProcessTap(d.tap) }
        device = nil
    }

    // MARK: - IO (audio threads)

    /// Copies the tap's stream into `fxLeft`/`fxRight` (mono goes to both); returns the frame count.
    /// The tap's stream comes after any input streams of the output device itself.
    private func split(_ input: UnsafePointer<AudioBufferList>, channels: Int, interleaved: Bool,
                       left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>) -> Int {
        let ins = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
        let tapBuffers = ins.suffix(interleaved ? 1 : channels)
        guard let first = tapBuffers.first, let data = first.mData else { return 0 }
        let frames = Int(first.mDataByteSize) / (MemoryLayout<Float>.size * (interleaved ? channels : 1))
        guard frames > 0, frames <= 8192 else { return 0 }
        if interleaved {
            let src = data.assumingMemoryBound(to: Float.self)
            let rOff = channels > 1 ? 1 : 0
            for f in 0..<frames {
                left[f] = src[f * channels]
                right[f] = src[f * channels + rOff]
            }
        } else {
            let i = tapBuffers.startIndex
            let r = tapBuffers.count > 1 ? ins[i + 1].mData ?? data : data
            left.update(from: data.assumingMemoryBound(to: Float.self), count: frames)
            right.update(from: r.assumingMemoryBound(to: Float.self), count: frames)
        }
        return frames
    }

    private func listen(_ input: UnsafePointer<AudioBufferList>, channels: Int, interleaved: Bool) {
        let frames = split(input, channels: channels, interleaved: interleaved, left: listenLeft, right: listenRight)
        guard frames > 0 else { return }
        for f in 0..<frames { monoScratch[f] = (listenLeft[f] + listenRight[f]) * 0.5 }
        monoScratch.withUnsafeBufferPointer { ring.write($0.baseAddress!, count: frames) }
    }

    private func playThrough(_ input: UnsafePointer<AudioBufferList>, _ output: UnsafeMutablePointer<AudioBufferList>,
                             channels: Int, interleaved: Bool) {
        guard let fx else { return }
        let started = DispatchTime.now().uptimeNanoseconds
        let frames = split(input, channels: channels, interleaved: interleaved, left: fxLeft, right: fxRight)
        guard frames > 0 else { return }
        fx.process(left: fxLeft, right: fxRight, frames: frames)
        writeOutput(output, frames: frames)
        let micros = Int((DispatchTime.now().uptimeNanoseconds - started) / 1000)
        fxCallbacks.wrappingAdd(1, ordering: .relaxed)
        if micros > fxWorstMicros.load(ordering: .relaxed) { fxWorstMicros.store(micros, ordering: .relaxed) }
    }

    /// Writes the processed left/right into the first two output channels (others silent).
    private func writeOutput(_ output: UnsafeMutablePointer<AudioBufferList>, frames: Int) {
        var channel = 0
        for buf in UnsafeMutableAudioBufferListPointer(output) {
            guard let data = buf.mData?.assumingMemoryBound(to: Float.self) else { continue }
            let n = Int(buf.mNumberChannels)
            let count = min(frames, Int(buf.mDataByteSize) / (MemoryLayout<Float>.size * max(1, n)))
            for c in 0..<n {
                let global = channel + c
                for f in 0..<count {
                    data[f * n + c] = global == 0 ? fxLeft[f] : global == 1 ? fxRight[f] : 0
                }
            }
            channel += n
        }
        // A mono output device gets both sides.
        if channel == 1, let data = UnsafeMutableAudioBufferListPointer(output).first?.mData?.assumingMemoryBound(to: Float.self) {
            for f in 0..<frames { data[f] = (fxLeft[f] + fxRight[f]) * 0.5 }
        }
    }

    // MARK: - Core Audio helpers

    private func check(_ step: String, _ status: OSStatus) throws {
        guard status == noErr else { throw SystemAudioTapError.coreAudio(step, status) }
    }

    private func getProperty<T: BitwiseCopyable>(_ object: AudioObjectID, _ selector: AudioObjectPropertySelector, _ value: inout T) throws {
        var address = AudioObjectPropertyAddress(mSelector: selector,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var size = UInt32(MemoryLayout<T>.size)
        try check("AudioObjectGetPropertyData(\(selector))",
                  AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value))
    }

    public static func defaultOutputUID() throws -> String {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultSystemOutputDevice,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var device = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        var status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
        guard status == noErr else { throw SystemAudioTapError.coreAudio("default output device", status) }

        address.mSelector = kAudioDevicePropertyDeviceUID
        var uid: Unmanaged<CFString>?
        size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        status = AudioObjectGetPropertyData(device, &address, 0, nil, &size, &uid)
        guard status == noErr, let uid else { throw SystemAudioTapError.coreAudio("output device UID", status) }
        return uid.takeRetainedValue() as String
    }

    private static func ownProcessObject() -> AudioObjectID? {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyTranslatePIDToProcessObject,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var pid = ProcessInfo.processInfo.processIdentifier
        var object = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address,
                                                UInt32(MemoryLayout<pid_t>.size), &pid, &size, &object)
        return status == noErr && object != kAudioObjectUnknown ? object : nil
    }
}
