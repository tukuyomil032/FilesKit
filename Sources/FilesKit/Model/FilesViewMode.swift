// SPDX-License-Identifier: MIT

import Foundation

/// How the Files view lays out a folder, as in Finder (⌘1–⌘4).
public enum FilesViewMode: String, CaseIterable, Identifiable, Sendable {
    /// Shows entries as resizable icon tiles.
    case icons
    /// Shows entries in sortable rows.
    case list
    /// Shows each folder level in its own column.
    case columns
    /// Shows a focused preview above a strip of entries.
    case gallery

    public var id: Self { self }

    var titleKey: String { "native.files.view.\(rawValue)" }

    /// Its SF Symbol.
    public var symbol: String {
        switch self {
        case .icons: "square.grid.2x2"
        case .list: "list.bullet"
        case .columns: "rectangle.split.3x1"
        case .gallery: "rectangle.on.rectangle"
        }
    }

    /// The digit of its ⌘ shortcut.
    var shortcut: Character {
        switch self {
        case .icons: "1"
        case .list: "2"
        case .columns: "3"
        case .gallery: "4"
        }
    }

    static func preferred(preferences: FilesPreferences) -> FilesViewMode {
        preferences.defaults.string(forKey: preferences.defaultViewKey).flatMap(Self.init(rawValue:)) ?? .list
    }

    static func remembered(preferences: FilesPreferences, rootID: String, folder: String) -> FilesViewMode? {
        preferences.defaults.string(forKey: preferences.viewKey(rootID: rootID, folder: folder))
            .flatMap(Self.init(rawValue:))
    }

    static func remember(_ mode: FilesViewMode, preferences: FilesPreferences, rootID: String, folder: String) {
        preferences.defaults.set(mode.rawValue, forKey: preferences.viewKey(rootID: rootID, folder: folder))
    }

    static func forget(preferences: FilesPreferences, rootID: String, folder: String) {
        preferences.defaults.removeObject(forKey: preferences.viewKey(rootID: rootID, folder: folder))
    }
}
