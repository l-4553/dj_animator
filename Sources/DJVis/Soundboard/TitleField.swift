import AppKit
import SwiftUI

/// The curtain title field. It never takes the keys on its own (not when the window opens, not by tab):
/// only a click puts the cursor in it. The text goes on stage when Return is pressed or after 2 s
/// without typing, and then the field lets go, so the keys play the soundboard again.
struct TitleField: NSViewRepresentable {
    let text: String
    let commit: (String) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(commit: commit) }

    func makeNSView(context: Context) -> ClickOnlyField {
        let field = ClickOnlyField(string: text)
        field.placeholderString = tr("Title")
        field.delegate = context.coordinator
        field.bezelStyle = .roundedBezel
        field.lineBreakMode = .byTruncatingTail
        field.cell?.usesSingleLineMode = true
        return field
    }

    func updateNSView(_ field: ClickOnlyField, context: Context) {
        context.coordinator.commit = commit
        if field.currentEditor() == nil, field.stringValue != text { field.stringValue = text }
    }

    final class ClickOnlyField: NSTextField {
        var mayFocus = false
        override var acceptsFirstResponder: Bool { mayFocus && super.acceptsFirstResponder }
        override func mouseDown(with event: NSEvent) {
            mayFocus = true
            window?.makeFirstResponder(self)
            super.mouseDown(with: event)
        }
        func release() {
            mayFocus = false
            if currentEditor() != nil { window?.makeFirstResponder(nil) }
        }
    }

    final class Coordinator: NSObject, NSTextFieldDelegate {
        var commit: (String) -> Void
        private var idle: Timer?
        init(commit: @escaping (String) -> Void) { self.commit = commit }

        func controlTextDidChange(_ note: Notification) {
            guard let field = note.object as? ClickOnlyField else { return }
            idle?.invalidate()
            idle = Timer.scheduledTimer(withTimeInterval: 2, repeats: false) { [weak self, weak field] _ in
                MainActor.assumeIsolated { if let field { self?.finish(field) } }
            }
        }

        func control(_ control: NSControl, textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            guard let field = control as? ClickOnlyField else { return false }
            if selector == #selector(NSResponder.insertNewline(_:)) || selector == #selector(NSResponder.cancelOperation(_:)) {
                finish(field)
                return true
            }
            return false
        }

        func controlTextDidEndEditing(_ note: Notification) {
            guard let field = note.object as? ClickOnlyField else { return }
            idle?.invalidate()
            field.mayFocus = false
            commit(field.stringValue)
        }

        private func finish(_ field: ClickOnlyField) {
            idle?.invalidate()
            commit(field.stringValue)
            field.release()
        }
    }
}
