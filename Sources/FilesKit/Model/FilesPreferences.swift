// SPDX-License-Identifier: MIT

import Foundation

/// Where the Files view keeps its settings: a `UserDefaults` and the start of
/// every key it uses there. Two Files views with different prefixes keep
/// separate settings.
public struct FilesPreferences: @unchecked Sendable {
    // UserDefaults is thread-safe but not marked Sendable in every SDK.
    /// The store where FilesKit reads and writes its settings.
    public let defaults: UserDefaults
    /// The prefix added to every setting key; defaults to `files.`.
    public let prefix: String

    /// Uses `UserDefaults.standard` and the `files.` key prefix by default.
    public init(defaults: UserDefaults = .standard, prefix: String = "files.") {
        self.defaults = defaults
        self.prefix = prefix
    }

    // MARK: Keys, for settings screens that bind to them with @AppStorage

    /// The Boolean key that stores whether dotfiles are shown.
    public var showsHiddenKey: String { prefix + "showHidden" }
    /// Icon view tile size in points.
    public var iconSizeKey: String { prefix + "iconSize" }
    /// The view of folders that have none of their own.
    public var defaultViewKey: String { prefix + "view.default" }
    /// The key that stores the selected grouping.
    public var groupingKey: String { prefix + "groupBy" }
    /// The key that stores the icon style for files.
    public var fileIconStyleKey: String { prefix + "icons.files" }
    /// The key that stores the icon style for folders.
    public var folderIconStyleKey: String { prefix + "icons.folders" }
    var toolbarLayoutKey: String { prefix + "toolbar.layout" }

    func favoritesKey(rootID: String) -> String { prefix + "favorites:\(rootID)" }

    func viewKey(rootID: String, folder: String) -> String { prefix + "view:\(rootID):\(folder)" }
}
