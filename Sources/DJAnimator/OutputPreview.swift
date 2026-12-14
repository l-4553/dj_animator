import AppKit
import CoreMedia
import ScreenCaptureKit
import SwiftUI

/// A small live copy of the output window for the control window (ScreenCaptureKit: the frames stay on the
/// GPU and are scaled down there, so the visualizer itself doesn't slow down). The first time, macOS asks
/// for the Screen Recording permission.
@MainActor
final class OutputPreview: NSObject, ObservableObject {
    @Published private(set) var error: String?
    /// Shows the frames (its layer gets each frame's IOSurface).
    let view: NSView = {
        let v = NSView()
        v.wantsLayer = true
        v.layer?.contentsGravity = .resizeAspect
        v.layer?.backgroundColor = NSColor.black.cgColor
        return v
    }()

    private var stream: SCStream?
    private var windowID: CGWindowID?
    private let output = FrameSink()

    func start(window: NSWindow?) {
        guard let window else { return }
        let id = CGWindowID(window.windowNumber)
        guard stream == nil || windowID != id else { return }
        stop()
        windowID = id
        output.layer = view.layer
        Task {
            do {
                let content = try await SCShareableContent.excludingDesktopWindows(false, onScreenWindowsOnly: false)
                guard let target = content.windows.first(where: { $0.windowID == id }) else {
                    self.error = tr("Output window not found")
                    return
                }
                let config = SCStreamConfiguration()
                config.width = 480
                config.height = 270
                config.minimumFrameInterval = CMTime(value: 1, timescale: 20)
                config.queueDepth = 3
                config.showsCursor = false
                config.pixelFormat = kCVPixelFormatType_32BGRA
                let stream = SCStream(filter: SCContentFilter(desktopIndependentWindow: target), configuration: config, delegate: nil)
                try stream.addStreamOutput(output, type: .screen, sampleHandlerQueue: .main)
                try await stream.startCapture()
                self.stream = stream
                self.error = nil
            } catch {
                NSLog("DJ Animator preview: capture failed: %@", String(describing: error))
                self.windowID = nil
                self.error = tr("Allow DJ Animator under System Settings → Privacy & Security → Screen & System Audio Recording (screen), then turn the preview off and on.")
            }
        }
    }

    func stop() {
        if let stream { Task { try? await stream.stopCapture() } }
        stream = nil
        windowID = nil
    }
}

/// Puts each captured frame into the preview layer.
private final class FrameSink: NSObject, SCStreamOutput {
    weak var layer: CALayer?
    private var loggedFirst = false

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, sampleBuffer.isValid,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let raw = attachments.first?[.status] as? Int, SCFrameStatus(rawValue: raw) == .complete,
              let pixels = sampleBuffer.imageBuffer,
              let surface = CVPixelBufferGetIOSurface(pixels)?.takeUnretainedValue()
        else { return }
        if !loggedFirst { loggedFirst = true; NSLog("DJ Animator preview: first frame") }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer?.contents = surface
        CATransaction.commit()
    }
}

/// Lower left of the soundboard: the preview, 16:9. Clicking it brings the output window back (also when it
/// was closed); the eye in the corner stops and starts the mirroring.
struct OutputPreviewView: View {
    @ObservedObject var preview: OutputPreview
    let paused: Bool
    let togglePaused: () -> Void
    let open: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                if paused {
                    Color.black
                    VStack(spacing: 4) {
                        Label("Preview off", systemImage: "eye.slash").font(.caption)
                        Text("Click the eye to mirror the output (macOS asks for Screen Recording the first time).")
                            .font(.caption2).multilineTextAlignment(.center)
                    }
                    .foregroundStyle(.secondary).padding(8)
                } else {
                    PreviewHost(view: preview.view)
                    if let error = preview.error {
                        Text(error).font(.caption2).foregroundStyle(.orange).padding(6).multilineTextAlignment(.center)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: open)
            .help("Click to bring the output window to the front (opens it again if it was closed)")
            Button(action: togglePaused) {
                Image(systemName: paused ? "eye.slash.fill" : "eye.fill")
                    .font(.caption)
                    .padding(5)
                    .background(.regularMaterial, in: Circle())
            }
            .buttonStyle(.plain)
            .padding(6)
            .help(tr(paused ? "Start mirroring the output" : "Stop mirroring the output"))
        }
        .aspectRatio(16 / 9, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.4)))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
    }
}

private struct PreviewHost: NSViewRepresentable {
    let view: NSView
    func makeNSView(context: Context) -> NSView { view }
    func updateNSView(_ nsView: NSView, context: Context) {}
}
