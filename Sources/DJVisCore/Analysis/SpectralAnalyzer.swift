import Accelerate

/// Per-hop spectral features.
public struct SpectralFrame: Sendable {
    public var rms: Float = 0
    public var low: Float = 0        // 20–150 Hz energy
    public var mid: Float = 0        // 150–2000 Hz
    public var high: Float = 0       // 2000+ Hz
    public var centroid: Float = 0   // Hz
    public var flux: Float = 0       // onset strength (half-wave rectified log-spectral difference)
    public var lowFlux: Float = 0    // onset strength in the kick range
}

/// Windowed FFT over a sliding frame; call `process` once per hop with the latest `size` samples.
public final class SpectralAnalyzer {
    public let size: Int
    public let sampleRate: Float

    private let log2n: vDSP_Length
    private let setup: FFTSetup
    private var window: [Float]
    private var windowed: [Float]
    private var real: [Float]
    private var imag: [Float]
    private var mag: [Float]
    private var logMag: [Float]
    private var prevLogMag: [Float]
    private let lowBin: Int, midBin: Int, highBin: Int

    public init(size: Int = 2048, sampleRate: Float) {
        precondition(size.nonzeroBitCount == 1, "FFT size must be a power of two")
        self.size = size
        self.sampleRate = sampleRate
        log2n = vDSP_Length(log2(Float(size)))
        setup = vDSP_create_fftsetup(log2n, FFTRadix(kFFTRadix2))!
        window = vDSP.window(ofType: Float.self, usingSequence: .hanningDenormalized, count: size, isHalfWindow: false)
        windowed = [Float](repeating: 0, count: size)
        real = [Float](repeating: 0, count: size / 2)
        imag = [Float](repeating: 0, count: size / 2)
        mag = [Float](repeating: 0, count: size / 2)
        logMag = [Float](repeating: 0, count: size / 2)
        prevLogMag = [Float](repeating: 0, count: size / 2)
        let binHz = sampleRate / Float(size)
        lowBin = max(1, Int(20 / binHz))
        midBin = Int(150 / binHz)
        highBin = Int(2000 / binHz)
    }

    deinit { vDSP_destroy_fftsetup(setup) }

    public func process(_ samples: UnsafePointer<Float>) -> SpectralFrame {
        var frame = SpectralFrame()
        let n = size
        let half = n / 2

        var ms: Float = 0
        vDSP_measqv(samples, 1, &ms, vDSP_Length(n))
        frame.rms = sqrt(ms)

        vDSP_vmul(samples, 1, window, 1, &windowed, 1, vDSP_Length(n))
        real.withUnsafeMutableBufferPointer { rp in
            imag.withUnsafeMutableBufferPointer { ip in
                var split = DSPSplitComplex(realp: rp.baseAddress!, imagp: ip.baseAddress!)
                windowed.withUnsafeBufferPointer { wp in
                    wp.baseAddress!.withMemoryRebound(to: DSPComplex.self, capacity: half) {
                        vDSP_ctoz($0, 2, &split, 1, vDSP_Length(half))
                    }
                }
                vDSP_fft_zrip(setup, &split, 1, log2n, FFTDirection(FFT_FORWARD))
                ip[0] = 0 // packed Nyquist; drop it
                vDSP_zvabs(&split, 1, &mag, 1, vDSP_Length(half))
            }
        }
        var scale = 1 / Float(n)
        vDSP_vsmul(mag, 1, &scale, &mag, 1, vDSP_Length(half))

        var weighted: Float = 0, total: Float = 0
        var flux: Float = 0, lowFlux: Float = 0
        for k in lowBin..<half {
            let m = mag[k]
            let e = m * m
            if k < midBin { frame.low += e } else if k < highBin { frame.mid += e } else { frame.high += e }
            weighted += Float(k) * m
            total += m
            let lm = log1p(1000 * m)
            let d = lm - prevLogMag[k]
            if d > 0 {
                flux += d
                if k < midBin { lowFlux += d }
            }
            logMag[k] = lm
        }
        swap(&logMag, &prevLogMag)

        frame.low = sqrt(frame.low)
        frame.mid = sqrt(frame.mid)
        frame.high = sqrt(frame.high)
        frame.centroid = total > 1e-9 ? weighted / total * sampleRate / Float(n) : 0
        frame.flux = flux / Float(half - lowBin)
        frame.lowFlux = lowFlux / Float(max(1, midBin - lowBin))
        return frame
    }
}
