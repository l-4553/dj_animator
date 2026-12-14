import AppKit
import DJAnimatorCore
import SpriteKit

/// The crew shared by every scene of an act: one profile per face photo in the faces
/// folder, topped up with generated placeholder faces so scenes never look empty.
/// Photos are normal pictures with a background; each is cut out (`FaceCutout`) in the background
/// before its pirate appears. Photos in the `hidden` subfolder are listed but not used.
final class PirateRoster {
    /// A photo in the faces folder, for the face list in the control window.
    struct Entry: Identifiable {
        let url: URL
        /// The cut-out face (nil while it's being cut out).
        let image: CGImage?
        let hidden: Bool
        var id: String { url.path }
        var name: String { url.deletingPathExtension().lastPathComponent }
    }

    static let hiddenFolderName = "hidden"

    struct Profile: Equatable {
        let id: String
        let face: SKTexture
        let seed: UInt64
        let isPlaceholder: Bool

        static func == (a: Profile, b: Profile) -> Bool { a.id == b.id && a.face === b.face }
    }

    var minCrew = 6 { didSet { rebuild() } }
    private(set) var profiles: [Profile] = []
    private var faces: [String: (mtime: Date, profile: Profile)] = [:]
    private var observers: [UUID: ([Profile]) -> Void] = [:]
    private var watcher: FolderWatcher?
    private var hiddenWatcher: FolderWatcher?
    private var visibleURLs: [URL] = [], hiddenURLs: [URL] = []
    /// Cut-outs by file name (so hiding/unhiding doesn't cut out again), valid while the modification date matches.
    private var cutouts: [String: (mtime: Date, image: CGImage)] = [:]
    private var cutting: Set<String> = []
    private let cutQueue = DispatchQueue(label: "djanimator.face-cutout", qos: .userInitiated)

    /// Called on the main queue whenever the face list (visible and hidden photos) changes.
    var onLibraryChange: (([Entry]) -> Void)?
    private(set) var library: [Entry] = []

    var realFaceCount: Int { profiles.filter { !$0.isPlaceholder }.count }

    func watch(folder: URL) {
        watcher?.stop()
        hiddenWatcher?.stop()
        faces = [:]
        visibleURLs = []
        hiddenURLs = []
        hiddenWatcher = FolderWatcher(url: folder.appendingPathComponent(Self.hiddenFolderName, isDirectory: true)) { [weak self] urls in
            self?.hiddenURLs = urls
            self?.cutOutMissing(urls)
            self?.publishLibrary()
        }
        watcher = FolderWatcher(url: folder) { [weak self] urls in
            self?.visibleURLs = urls
            self?.load(urls)
        }
        hiddenWatcher?.start()
        watcher?.start()
    }

    /// Moves a photo into the `hidden` subfolder (its pirate leaves) or back out.
    func setHidden(_ entry: Entry, _ hide: Bool) {
        guard entry.hidden != hide else { return }
        let fm = FileManager.default
        let facesFolder = entry.hidden ? entry.url.deletingLastPathComponent().deletingLastPathComponent() : entry.url.deletingLastPathComponent()
        let dir = hide ? facesFolder.appendingPathComponent(Self.hiddenFolderName, isDirectory: true) : facesFolder
        try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
        var target = dir.appendingPathComponent(entry.url.lastPathComponent)
        var n = 2
        while fm.fileExists(atPath: target.path) {
            target = dir.appendingPathComponent("\(entry.name) \(n).\(entry.url.pathExtension)")
            n += 1
        }
        try? fm.moveItem(at: entry.url, to: target)
    }

    private static func mtime(_ url: URL) -> Date {
        (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
    }

    /// Cuts out every photo in `urls` that has no up-to-date cut-out yet, off the main thread;
    /// when one is done the photos are loaded again.
    private func cutOutMissing(_ urls: [URL]) {
        for url in urls {
            let key = url.lastPathComponent, mtime = Self.mtime(url)
            if let c = cutouts[key], c.mtime == mtime { continue }
            guard !cutting.contains(key) else { continue }
            cutting.insert(key)
            cutQueue.async { [weak self] in
                // Unreadable (e.g. still being copied) files are skipped; the next folder event retries them.
                let image = FaceCutout.load(url).map(FaceCutout.cutOut)
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.cutting.remove(key)
                    guard let image else { return }
                    self.cutouts[key] = (mtime, image)
                    self.load(self.visibleURLs)
                }
            }
        }
    }

    private func publishLibrary() {
        let live = Set((visibleURLs + hiddenURLs).map(\.lastPathComponent))
        cutouts = cutouts.filter { live.contains($0.key) }
        library = visibleURLs.map { Entry(url: $0, image: cutouts[$0.lastPathComponent]?.image, hidden: false) }
            + hiddenURLs.map { Entry(url: $0, image: cutouts[$0.lastPathComponent]?.image, hidden: true) }
        onLibraryChange?(library)
    }

    @discardableResult
    func observe(_ handler: @escaping ([Profile]) -> Void) -> UUID {
        let id = UUID()
        observers[id] = handler
        return id
    }

    func removeObserver(_ id: UUID) { observers[id] = nil }

    private func load(_ urls: [URL]) {
        cutOutMissing(urls)
        var next: [String: (Date, Profile)] = [:]
        for url in urls {
            let id = url.lastPathComponent
            let mtime = Self.mtime(url)
            if let existing = faces[id], existing.mtime == mtime {
                next[id] = existing
                continue
            }
            // Waits for its cut-out.
            guard let cut = cutouts[url.lastPathComponent], cut.mtime == mtime else { continue }
            let seed = Self.stableHash(id) // stable across launches, so a face keeps its outfit
            next[id] = (mtime, Profile(id: id, face: ComicArt.face(from: cut.image), seed: seed, isPlaceholder: false))
        }
        faces = next.mapValues { (mtime: $0.0, profile: $0.1) }
        publishLibrary()
        rebuild()
    }

    private static func stableHash(_ s: String) -> UInt64 {
        s.utf8.reduce(14_695_981_039_346_656_037) { ($0 ^ UInt64($1)) &* 1_099_511_628_211 }
    }

    private func rebuild() {
        var list = faces.keys.sorted().compactMap { faces[$0]?.profile }
        var i = 0
        while list.count < minCrew {
            let seed = UInt64(1000 + i)
            list.append(Profile(id: "crew-\(i)", face: ComicArt.placeholderFace(seed: seed), seed: seed, isPlaceholder: true))
            i += 1
        }
        guard list != profiles else { return }
        profiles = list
        for o in observers.values { o(list) }
    }
}
