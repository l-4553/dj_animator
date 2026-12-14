import Foundation

public enum VisEvent: Sendable {
    case beat(index: Int, beatInBar: Int)
    case bar(index: Int)
    case kick
    case vibeChanged(Vibe)
    /// Fired once when the vibe enters `.drop`.
    case drop
    /// A soundboard pad was hit; `id` is the sound's title (its file name without extension).
    case soundboard(id: String)
    /// Future: the current synced lyric line changed.
    case lyricLine(String)
}

/// Main-thread multicast of visual events. Publish from any thread.
public final class EventBus: @unchecked Sendable {
    public typealias Handler = (VisEvent) -> Void
    private var handlers: [UUID: Handler] = [:]

    public init() {}

    @discardableResult
    public func subscribe(_ handler: @escaping Handler) -> UUID {
        let id = UUID()
        dispatchPrecondition(condition: .onQueue(.main))
        handlers[id] = handler
        return id
    }

    public func unsubscribe(_ id: UUID) {
        dispatchPrecondition(condition: .onQueue(.main))
        handlers[id] = nil
    }

    public func publish(_ event: VisEvent) {
        if Thread.isMainThread {
            deliver(event)
        } else {
            DispatchQueue.main.async { self.deliver(event) }
        }
    }

    private func deliver(_ event: VisEvent) {
        for handler in handlers.values { handler(event) }
    }
}
