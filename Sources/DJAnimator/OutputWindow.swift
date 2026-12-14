import AppKit
import SpriteKit

/// Can become key (for keyboard input, Esc) in any style.
final class OutputWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

private final class OutputView: SKView {
    var onEscape: (() -> Void)?
    override var acceptsFirstResponder: Bool { true }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 53 { onEscape?() } else { super.keyDown(with: event) }
    }
}

/// The visualizer output: one SKView in its own window on any display. Fullscreen is macOS's own
/// (its own desktop/Space, menu bar hidden), so the green button, ⌃⌘F, F/⌘F and Esc all do the same thing.
@MainActor
final class OutputController: NSObject, NSWindowDelegate {
    private let outputView = OutputView()
    var skView: SKView { outputView }
    /// Esc pressed in the output window (used to leave fullscreen).
    var onEscape: (() -> Void)? {
        get { outputView.onEscape }
        set { outputView.onEscape = newValue }
    }
    /// Fullscreen entered or left from the window itself (green button, ⌃⌘F, Mission Control).
    var onFullscreenChange: ((Bool) -> Void)?
    private(set) var window: NSWindow!
    private(set) var screen: NSScreen?
    private(set) var isFullscreen = false
    /// What was last asked for; applied once a running fullscreen animation is done.
    private var wantsFullscreen = false
    private var animating = false
    /// The running fullscreen switch was started by `show`, not by the green button.
    private var ownToggle = false

    override init() {
        super.init()
        skView.ignoresSiblingOrder = false
        skView.shouldCullNonVisibleNodes = true
        skView.allowsTransparency = false
        let w = OutputWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 720),
                             styleMask: [.titled, .resizable, .miniaturizable, .closable], backing: .buffered, defer: false)
        w.title = tr("DJ Animator Output")
        w.contentView = skView
        w.isReleasedWhenClosed = false
        w.backgroundColor = .black
        w.collectionBehavior = [.fullScreenPrimary, .managed]
        w.delegate = self
        window = w
    }

    var showsStats = false {
        didSet {
            skView.showsFPS = showsStats
            skView.showsNodeCount = showsStats
            skView.showsDrawCount = showsStats
        }
    }

    func show(on screen: NSScreen?, fullscreen: Bool) {
        let target = screen ?? NSScreen.screens.first(where: { $0 != NSScreen.main }) ?? NSScreen.main!
        let moved = self.screen != target
        self.screen = target
        wantsFullscreen = fullscreen
        skView.preferredFramesPerSecond = target.maximumFramesPerSecond
        guard !animating else { return } // picked up when the animation ends
        if isFullscreen {
            // Leaving, or moving to another display: out of fullscreen first (re-entered when done).
            if !fullscreen || moved { toggle() }
            return
        }
        if moved || !window.isVisible { place(on: target) }
        window.orderFront(nil)
        if fullscreen { toggle() }
    }

    /// A 1280×720 window in the middle of the display.
    private func place(on target: NSScreen) {
        let size = NSSize(width: 1280, height: 720)
        let vf = target.visibleFrame
        window.setFrame(NSRect(x: vf.midX - size.width / 2, y: vf.midY - size.height / 2,
                               width: size.width, height: size.height), display: true)
    }

    // MARK: Fullscreen

    func windowWillEnterFullScreen(_ notification: Notification) { animating = true }
    func windowWillExitFullScreen(_ notification: Notification) { animating = true }

    func windowDidEnterFullScreen(_ notification: Notification) {
        animating = false
        isFullscreen = true
        window.makeFirstResponder(outputView)
        NSCursor.setHiddenUntilMouseMoves(true)
        if !ownToggle { wantsFullscreen = true; onFullscreenChange?(true); return } // green button / ⌃⌘F
        ownToggle = false
        if !wantsFullscreen { toggle() } // switched back off during the animation
    }

    func windowDidExitFullScreen(_ notification: Notification) {
        animating = false
        isFullscreen = false
        if !ownToggle { wantsFullscreen = false; onFullscreenChange?(false); return } // green button / ⌃⌘F
        ownToggle = false
        guard wantsFullscreen else { return }
        // Moving to another display (or switched back on during the animation): enter again there.
        if let screen, window.screen != screen { place(on: screen) }
        toggle()
    }

    func windowDidFailToEnterFullScreen(_ window: NSWindow) {
        animating = false
        ownToggle = false
        wantsFullscreen = false
        onFullscreenChange?(false)
    }

    /// Starts a fullscreen switch from here (as opposed to the user using the window's own controls).
    private func toggle() {
        ownToggle = true
        window.makeKeyAndOrderFront(nil)
        window.toggleFullScreen(nil)
    }

    func present(_ scene: SKScene) {
        skView.presentScene(scene)
    }

    /// Renders the current scene to a PNG (debug aid).
    func snapshot(to url: URL) {
        guard let scene = skView.scene, let tex = skView.texture(from: scene) else { return }
        let rep = NSBitmapImageRep(cgImage: tex.cgImage())
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
