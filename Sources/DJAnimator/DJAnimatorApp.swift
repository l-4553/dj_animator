import IOKit.pwr_mgt
import AppKit
import SwiftUI

@main
struct DJAnimatorApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        // One control window: the soundboard on the left, the face list and settings on the right.
        // ⌘S and ⌘, show/hide either half; whatever is shown fills the window.
        Window("DJ Animator", id: "control") {
            MainWindow(model: delegate.model)
        }
        .windowResizability(.contentMinSize)
        .commands {
            CommandGroup(replacing: .appSettings) { PanelCommands(model: delegate.model, settingsOnly: true) }
            CommandGroup(before: .toolbar) { PanelCommands(model: delegate.model, settingsOnly: false) }
            CommandMenu("Sounds") { SoundsMenu(board: delegate.model.soundboard) }
        }
    }
}

/// Toggles for the two halves of the control window (and the output's fullscreen).
private struct PanelCommands: View {
    @ObservedObject var model: AppModel
    let settingsOnly: Bool
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if settingsOnly {
            Button(model.showsSettings ? tr("Hide Settings") : tr("Show Settings")) {
                model.showsSettings.toggle()
                openWindow(id: "control")
            }
            .keyboardShortcut(",", modifiers: .command)
        } else {
            Button(model.showsSoundboard ? tr("Hide Soundboard") : tr("Show Soundboard")) {
                model.showsSoundboard.toggle()
                openWindow(id: "control")
            }
            .keyboardShortcut("s", modifiers: .command)
            Button("Bring Soundboard to Front") {
                model.showsSoundboard = true
                openWindow(id: "control")
                Self.activateControlWindow()
            }
            .keyboardShortcut("s", modifiers: [.command, .shift])
            Button(model.showsFaces ? tr("Hide Faces") : tr("Show Faces")) {
                model.showsFaces.toggle()
                openWindow(id: "control")
            }
            .keyboardShortcut("e", modifiers: .command)
            Button(model.fullscreen ? tr("Exit Fullscreen Output") : tr("Fullscreen Output")) { model.fullscreen.toggle() }
                .keyboardShortcut("f", modifiers: .command)
            Divider()
        }
    }

    /// Makes the control window the active window, also when the fullscreen output (another screen) had focus.
    private static func activateControlWindow() {
        NSApp.activate()
        let output = NSApp.windows.first { $0 is OutputWindow }
        let control = NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("control") == true }
            ?? NSApp.windows.first { $0 !== output && $0.canBecomeMain && $0.isVisible }
        control?.makeKeyAndOrderFront(nil)
    }
}

/// Every soundboard pad as a menu item (the plain letter keys play them from any DJ Animator window).
private struct SoundsMenu: View {
    @ObservedObject var board: Soundboard
    @ObservedObject private var layout = KeyLayout.shared

    var body: some View {
        Button("Stop All Sounds") { board.stopAll() }.keyboardShortcut(".", modifiers: .command)
        Divider()
        ForEach(Array(board.pads.enumerated()), id: \.element.id) { i, pad in
            Button(i < Soundboard.keyCount ? "\(pad.title)  (\(layout.label(KeyLayout.pads[i])))" : pad.title) { board.play(pad) }
        }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()

    func applicationDidFinishLaunching(_ notification: Notification) {
        // DJANIMATOR_BACKGROUND=1 (debug): a test instance that never takes focus from a running show.
        let background = ProcessInfo.processInfo.environment["DJANIMATOR_BACKGROUND"] != nil
        NSApp.setActivationPolicy(background ? .accessory : .regular)
        model.start()
        stayAwake()
        if !background { NSApp.activate() }
    }

    /// Keeps the Mac and the displays awake while DJ Animator runs (like `caffeinate -d`); released when it quits.
    private var awake: IOPMAssertionID = 0

    private func stayAwake() {
        IOPMAssertionCreateWithName(kIOPMAssertionTypePreventUserIdleDisplaySleep as CFString, IOPMAssertionLevel(kIOPMAssertionLevelOn),
                                    "DJ Animator show running" as CFString, &awake)
    }

    func applicationWillTerminate(_ notification: Notification) {
        if awake != 0 { IOPMAssertionRelease(awake) }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
