import AppKit
import Carbon.HIToolbox

/// The show's keys are physical keys (Mac virtual key codes), so they sit in the same place on every keyboard.
/// Their labels are whatever the current keyboard layout types on them: Ü Ö Ä # + < on a German keyboard,
/// [ ; ' \ ] ` on a US one, and so on. Labels update when the input source changes.
@MainActor
final class KeyLayout: ObservableObject {
    static let shared = KeyLayout()

    /// Sound pads, two rows (Q…P and A…L on a US keyboard); the n-th pad gets the n-th key.
    static let padRows: [[UInt16]] = [
        [UInt16(kVK_ANSI_Q), UInt16(kVK_ANSI_W), UInt16(kVK_ANSI_E), UInt16(kVK_ANSI_R), UInt16(kVK_ANSI_T),
         UInt16(kVK_ANSI_Y), UInt16(kVK_ANSI_U), UInt16(kVK_ANSI_I), UInt16(kVK_ANSI_O), UInt16(kVK_ANSI_P)],
        [UInt16(kVK_ANSI_A), UInt16(kVK_ANSI_S), UInt16(kVK_ANSI_D), UInt16(kVK_ANSI_F), UInt16(kVK_ANSI_G),
         UInt16(kVK_ANSI_H), UInt16(kVK_ANSI_J), UInt16(kVK_ANSI_K), UInt16(kVK_ANSI_L)],
    ]
    static let pads: [UInt16] = padRows.flatMap { $0 }
    /// Live FX on the bottom letter row, in `LiveFX.Effect` order (Z…M on a US keyboard, Y…M on a German one).
    static let fx: [UInt16] = [UInt16(kVK_ANSI_Z), UInt16(kVK_ANSI_X), UInt16(kVK_ANSI_C), UInt16(kVK_ANSI_V),
                               UInt16(kVK_ANSI_B), UInt16(kVK_ANSI_N), UInt16(kVK_ANSI_M)]
    /// The number row 1…9 picks scenes, 0 toggles auto-switching (keypad digits work too).
    static let digits: [UInt16] = [kVK_ANSI_1, kVK_ANSI_2, kVK_ANSI_3, kVK_ANSI_4, kVK_ANSI_5,
                                   kVK_ANSI_6, kVK_ANSI_7, kVK_ANSI_8, kVK_ANSI_9].map(UInt16.init)
    static let keypadDigits: [UInt16] = [kVK_ANSI_Keypad1, kVK_ANSI_Keypad2, kVK_ANSI_Keypad3, kVK_ANSI_Keypad4, kVK_ANSI_Keypad5,
                                         kVK_ANSI_Keypad6, kVK_ANSI_Keypad7, kVK_ANSI_Keypad8, kVK_ANSI_Keypad9].map(UInt16.init)
    static let zero = UInt16(kVK_ANSI_0), keypadZero = UInt16(kVK_ANSI_Keypad0)
    /// Show effects right of the pads (German labels in brackets).
    static let jump = UInt16(kVK_ANSI_LeftBracket)       // Ü
    static let fireworks = UInt16(kVK_ANSI_RightBracket) // +
    static let keypadPlus = UInt16(kVK_ANSI_KeypadPlus)
    static let siren = UInt16(kVK_ANSI_Semicolon)        // Ö
    static let strobe = UInt16(kVK_ANSI_Quote)           // Ä
    static let lightning = UInt16(kVK_ANSI_Backslash)    // #

    /// Off-beat: the key left of the bottom letter row on ISO keyboards (< on a German one); on ANSI
    /// keyboards, which lack it, the key left of 1 (`). macOS reports these two as 10 and 50, and which is
    /// which depends on the keyboard, so take the one that types "<" if there is one.
    private(set) var offBeat = UInt16(kVK_ANSI_Grave)

    @Published private(set) var labels: [UInt16: String] = [:]

    private init() {
        refresh()
        DistributedNotificationCenter.default().addObserver(
            forName: NSNotification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil, queue: .main
        ) { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
    }

    /// What the key types in the current layout, uppercased (falls back to "?" if it types nothing).
    func label(_ code: UInt16) -> String { labels[code] ?? "?" }

    private func refresh() {
        let codes = Self.pads + Self.fx + Self.digits + [Self.zero, Self.jump, Self.fireworks, Self.siren, Self.strobe,
                                                          Self.lightning, UInt16(kVK_ISO_Section), UInt16(kVK_ANSI_Grave)]
        var new: [UInt16: String] = [:]
        for code in codes { new[code] = Self.typed(code)?.uppercased() }
        offBeat = [UInt16(kVK_ISO_Section), UInt16(kVK_ANSI_Grave)].first { new[$0] == "<" } ?? UInt16(kVK_ANSI_Grave)
        labels = new
    }

    /// The character the key types without modifiers in the current layout (dead keys give their own mark).
    private static func typed(_ code: UInt16) -> String? {
        let source = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue()
        var data = source.flatMap { TISGetInputSourceProperty($0, kTISPropertyUnicodeKeyLayoutData) }
        if data == nil { // e.g. a Japanese input method: use its ASCII layout
            let ascii = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue()
            data = ascii.flatMap { TISGetInputSourceProperty($0, kTISPropertyUnicodeKeyLayoutData) }
        }
        guard let data else { return nil }
        let layoutData = Unmanaged<CFData>.fromOpaque(data).takeUnretainedValue() as Data
        return layoutData.withUnsafeBytes { raw -> String? in
            guard let layout = raw.baseAddress?.assumingMemoryBound(to: UCKeyboardLayout.self) else { return nil }
            var deadKeys: UInt32 = 0
            var chars = [UniChar](repeating: 0, count: 4)
            var length = 0
            let status = UCKeyTranslate(layout, code, UInt16(kUCKeyActionDisplay), 0, UInt32(LMGetKbdType()),
                                        OptionBits(kUCKeyTranslateNoDeadKeysMask), &deadKeys, chars.count, &length, &chars)
            guard status == noErr, length > 0 else { return nil }
            let s = String(utf16CodeUnits: chars, count: length).trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters))
            return s.isEmpty ? nil : s
        }
    }
}
