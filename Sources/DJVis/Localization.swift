import Foundation

/// UI text in the system language (Resources/<lang>.lproj/Localizable.strings; English, the key itself, is the
/// fallback). Plain SwiftUI literals (`Text("…")`, `Toggle("…")`, `.help("…")`) are looked up the same way by
/// SwiftUI; use `tr` for text built at runtime, ternaries and anything passed around as a `String`.
func tr(_ key: String) -> String {
    Bundle.main.localizedString(forKey: key, value: key, table: nil)
}

/// `tr` with `String(format:)` arguments. Keys use `%@` with `String` arguments only, so they stay type-safe.
func tr(_ key: String, _ args: String...) -> String {
    String(format: tr(key), arguments: args)
}
