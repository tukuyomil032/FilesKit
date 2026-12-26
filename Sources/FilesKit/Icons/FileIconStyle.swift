// SPDX-License-Identifier: MIT

/// How the Files view draws icons, chosen separately for files and
/// folders.
public enum FileIconStyle: String, CaseIterable, Identifiable, Sendable {
    /// Material Icon Theme's colored icons.
    case color
    /// One SF Symbol per kind.
    case simple

    public var id: Self { self }
}
