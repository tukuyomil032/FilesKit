// SPDX-License-Identifier: MIT

/// Rows dragged onto a folder row travel as marked strings, so text dropped
/// from other apps is never mistaken for a file.
enum FileDrag {
    private static let prefix = "fileskit-entry:"

    static func payload(_ name: String) -> String { prefix + name }

    static func name(from payload: String) -> String? {
        payload.hasPrefix(prefix) ? String(payload.dropFirst(prefix.count)) : nil
    }
}
