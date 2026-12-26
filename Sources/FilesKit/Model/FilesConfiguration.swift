// SPDX-License-Identifier: MIT

import AppKit

/// What an app tells the Files view about the folder it shows and itself.
@MainActor
public struct FilesConfiguration {
    /// Tells roots apart in saved settings (favorites, each folder's view).
    /// Keep it the same between launches.
    public var rootID: String
    /// The root's name, as the path bar shows it. A closure, so it can follow a rename.
    public var rootTitle: () -> String
    /// The SF Symbol before the root's name.
    public var rootSymbol: String
    /// What messages call the root, e.g. "the project folder"; nil uses "the folder".
    public var rootName: (() -> String)?
    /// The `UserDefaults` store and key prefix used by this browser.
    public var preferences: FilesPreferences
    /// The language to show, "en" or "ja". Read each time text is looked up, so
    /// reading observable state here makes views follow it.
    public var language: () -> String
    /// The app's icon overrides, with built-in icons used for nil results.
    public var icons: FilesIconResolver
    /// Kinds the app adds to "group by kind". The first match wins, before the
    /// built-in kinds.
    public var extraKinds: [FilesKind]
    /// Called when the user opens a file. Nil opens it in its default app.
    public var onOpenFile: ((FilesOpenRequest) -> Void)?

    /// Configures the root and optional behavior. Defaults use a folder symbol, standard preferences, system language,
    /// built-in icons, no extra kinds, and the file's default app.
    public init(
        rootID: String,
        rootTitle: @escaping () -> String,
        rootSymbol: String = "folder.fill",
        rootName: (() -> String)? = nil,
        preferences: FilesPreferences = FilesPreferences(),
        language: @escaping () -> String = { FilesConfiguration.systemLanguage },
        icons: FilesIconResolver = FilesIconResolver(),
        extraKinds: [FilesKind] = [],
        onOpenFile: ((FilesOpenRequest) -> Void)? = nil
    ) {
        self.rootID = rootID
        self.rootTitle = rootTitle
        self.rootSymbol = rootSymbol
        self.rootName = rootName
        self.preferences = preferences
        self.language = language
        self.icons = icons
        self.extraKinds = extraKinds
        self.onOpenFile = onOpenFile
    }

    /// The languages FilesKit has text for.
    public nonisolated static let supportedLanguages = ["en", "ja"]

    /// The user's preferred language among `supportedLanguages`.
    public nonisolated static var systemLanguage: String {
        Bundle.preferredLocalizations(from: supportedLanguages).first ?? "en"
    }
}

/// A file the user opened.
public struct FilesOpenRequest: Hashable, Sendable {
    /// Relative to the root.
    public var path: String
    /// The last path component opened by the user.
    public var name: String
    /// The file's size in bytes when it was opened.
    public var size: UInt64
    /// The line to show, when the file was opened from a place that knows one.
    public var line: Int?

    /// Describes an opened file and, when known, the line to show.
    public init(path: String, name: String, size: UInt64, line: Int? = nil) {
        self.path = path
        self.name = name
        self.size = size
        self.line = line
    }
}

/// A heading for "group by kind", and the files that go under it.
@MainActor
public struct FilesKind: Identifiable {
    public nonisolated let id: String
    /// The localized heading for this kind.
    public var title: () -> String
    /// Returns whether an entry belongs to this kind.
    public var matches: (FileEntry) -> Bool

    /// `id` must differ from the built-in kinds: folder, config, log, java,
    /// archive, image, script, text, code and other.
    public init(id: String, title: @escaping () -> String, matches: @escaping (FileEntry) -> Bool) {
        self.id = id
        self.title = title
        self.matches = matches
    }
}
