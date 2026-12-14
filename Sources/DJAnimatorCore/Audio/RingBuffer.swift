import os

/// Mono float ring buffer. The audio thread writes, the analysis thread reads.
/// Critical sections are a memcpy long, so an unfair lock is fine here.
public final class RingBuffer: @unchecked Sendable {
    private var storage: [Float]
    private var writeIndex = 0
    private var available = 0
    private let lock = OSAllocatedUnfairLock()

    public init(capacity: Int) {
        storage = [Float](repeating: 0, count: capacity)
    }

    public var count: Int { lock.withLockUnchecked { available } }

    public func write(_ samples: UnsafePointer<Float>, count n: Int) {
        lock.withLockUnchecked {
            let cap = storage.count
            for i in 0..<n {
                storage[writeIndex] = samples[i]
                writeIndex = (writeIndex + 1) % cap
            }
            available = min(cap, available + n)
        }
    }

    /// Reads exactly `n` samples (oldest first) if available.
    public func read(into out: inout [Float], count n: Int) -> Bool {
        lock.withLockUnchecked {
            guard available >= n else { return false }
            let cap = storage.count
            var idx = (writeIndex - available + cap) % cap
            for i in 0..<n {
                out[i] = storage[idx]
                idx = (idx + 1) % cap
            }
            available -= n
            return true
        }
    }

    public func clear() {
        lock.withLockUnchecked { available = 0 }
    }
}
