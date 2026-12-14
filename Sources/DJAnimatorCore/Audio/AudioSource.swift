import Foundation

/// Anything that pushes mono samples into a ring buffer.
public protocol AudioSource: AnyObject {
    var sampleRate: Double { get }
    var ring: RingBuffer { get }
    func start() throws
    func stop()
}
