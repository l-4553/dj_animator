import AVFoundation

/// Listens to the room through the Mac's current input (built-in mic, interface, …), so the show follows music
/// playing on another computer or the PA. Nothing is recorded or played back.
public final class MicrophoneSource: AudioSource, @unchecked Sendable {
    public private(set) var sampleRate: Double = 48_000
    public let ring = RingBuffer(capacity: 48_000 * 4)
    /// Called (on any thread) when the input device changed and the source has to be started anew.
    public var onDeviceChange: (@Sendable () -> Void)?

    private let engine = AVAudioEngine()
    private var sink: AVAudioSinkNode?
    private var observer: NSObjectProtocol?
    private var leveler = MicLeveler(sampleRate: 48_000)
    private var mono = [Float](repeating: 0, count: 16_384)

    public init() {}

    public enum Failure: Error, CustomStringConvertible {
        case noInput
        public var description: String { "No microphone or other audio input found." }
    }

    /// The name of the input macOS is using right now.
    public static var deviceName: String? { AVCaptureDevice.default(for: .audio)?.localizedName }

    public func start() throws {
        let format = engine.inputNode.inputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw Failure.noInput }
        sampleRate = format.sampleRate
        leveler = MicLeveler(sampleRate: format.sampleRate)
        // A sink instead of a tap: taps deliver in lumps of about 100 ms, which the beat would lag behind.
        let sink = AVAudioSinkNode { [weak self] _, frames, buffers in
            self?.receive(buffers, frames: Int(frames))
            return noErr
        }
        self.sink = sink
        engine.attach(sink)
        engine.connect(engine.inputNode, to: sink, format: format)
        try engine.start()
        observer = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
            self?.onDeviceChange?()
        }
    }

    public func stop() {
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        engine.stop()
        if let sink { engine.detach(sink) }
        sink = nil
    }

    /// Audio thread: mixes the channels to mono, evens out the level and hands it to the analysis.
    private func receive(_ list: UnsafePointer<AudioBufferList>, frames: Int) {
        let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: list))
        let n = min(frames, mono.count)
        guard n > 0, !buffers.isEmpty else { return }
        mono.withUnsafeMutableBufferPointer { out in
            for i in 0..<n { out[i] = 0 }
            var channels: Float = 0
            for b in buffers {
                guard let data = b.mData?.assumingMemoryBound(to: Float.self) else { continue }
                let stride = max(1, Int(b.mNumberChannels))
                let count = min(n, Int(b.mDataByteSize) / (MemoryLayout<Float>.size * stride))
                for c in 0..<stride {
                    for i in 0..<count { out[i] += data[i * stride + c] }
                    channels += 1
                }
            }
            if channels > 1 { for i in 0..<n { out[i] /= channels } }
            leveler.process(out.baseAddress!, count: n)
            ring.write(out.baseAddress!, count: n)
        }
    }
}

/// Brings a microphone to the level the show expects from system audio: music far away or on a quiet mic is
/// turned up (slowly, so its dynamics survive), and bare room noise is pushed down, so it counts as "no music".
public struct MicLeveler: Sendable {
    /// The loudness (RMS) the loudest recent parts are brought to.
    public static let target: Float = 0.15
    /// Never amplifies as if the room were quieter than this.
    static let quietest: Float = 0.006
    /// Below this there's only room noise.
    static let noise: Float = 0.003

    private let sampleRate: Float
    private var mean: Float = 0
    private var loudest: Float = MicLeveler.quietest
    private var gain: Float = 0

    public init(sampleRate: Double) { self.sampleRate = Float(sampleRate) }

    public mutating func process(_ x: UnsafeMutablePointer<Float>, count n: Int) {
        guard n > 0 else { return }
        var sum: Float = 0
        for i in 0..<n { sum += x[i] * x[i] }
        let time = Float(n) / sampleRate
        // Loudness over about 0.15 s; the loudest recent value fades over about 15 s.
        mean += (sum / Float(n) - mean) * (1 - exp(-time / 0.15))
        let rms = mean.squareRoot()
        loudest = max(loudest * exp(-time / 15), rms, Self.quietest)
        let open = min(1, rms / Self.noise)
        let wanted = Self.target / loudest * open * open * open
        // Glides to the new gain within the block, so there are no steps (they'd look like beats).
        let step = (wanted - gain) / Float(n)
        for i in 0..<n {
            gain += step
            x[i] *= gain
        }
        gain = wanted
    }
}
