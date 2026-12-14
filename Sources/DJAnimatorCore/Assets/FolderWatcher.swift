import Foundation

/// Watches a directory and reports the current set of matching files (images by default) whenever it changes.
/// Changes are debounced so half-copied files have time to land.
public final class FolderWatcher {
    public static let imageExtensions: Set<String> = ["png", "jpg", "jpeg", "heic", "webp"]
    public static let audioExtensions: Set<String> = ["mp3", "wav", "m4a", "aif", "aiff", "caf", "aac"]

    public let url: URL
    private var source: DispatchSourceFileSystemObject?
    private var fd: Int32 = -1
    private var pending: DispatchWorkItem?
    private let onChange: ([URL]) -> Void
    private let extensions: Set<String>

    /// `onChange` is called on the main queue with the sorted matching URLs, once at start and after every change.
    public init(url: URL, extensions: Set<String> = imageExtensions, onChange: @escaping ([URL]) -> Void) {
        self.url = url
        self.extensions = extensions
        self.onChange = onChange
    }

    public func start() {
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        fd = open(url.path, O_EVTONLY)
        guard fd >= 0 else { return }
        let src = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .rename, .delete, .extend],
                                                            queue: .main)
        src.setEventHandler { [weak self] in self?.scheduleScan() }
        src.setCancelHandler { [fd] in close(fd) }
        src.resume()
        source = src
        scan()
    }

    public func stop() {
        source?.cancel()
        source = nil
    }

    deinit { stop() }

    private func scheduleScan() {
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.scan() }
        pending = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4, execute: item)
    }

    private func scan() {
        let files = (try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil,
                                                                  options: [.skipsHiddenFiles])) ?? []
        let matches = files
            .filter { extensions.contains($0.pathExtension.lowercased()) }
            .sorted { $0.lastPathComponent.localizedStandardCompare($1.lastPathComponent) == .orderedAscending }
        onChange(matches)
    }
}
