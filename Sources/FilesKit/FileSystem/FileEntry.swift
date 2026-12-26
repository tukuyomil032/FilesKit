// SPDX-License-Identifier: MIT

import Foundation

/// One entry of a listed folder.
public struct FileEntry: Identifiable, Hashable, Sendable {
    /// The entry's name inside its parent folder.
    public var name: String
    /// Whether this entry is a folder.
    public var isDirectory: Bool
    /// The file's size in bytes. A folder's own size comes from
    /// `FileSystemProvider.folderSize(_:)`.
    public var size: UInt64
    /// The entry's modification date.
    public var modified: Date
    /// The entry's creation date, when the provider can read it.
    public var created: Date?
    /// Direct entries of a folder; nil for files or when unreadable.
    public var childCount: Int?

    /// The entry name, which is unique within its parent folder.
    public var id: String { name }
    /// Whether the name starts with a dot.
    public var isHidden: Bool { name.hasPrefix(".") }

    /// Creates an entry; size defaults to zero, and creation date and child count default to nil.
    public init(
        name: String, isDirectory: Bool, size: UInt64 = 0, modified: Date, created: Date? = nil,
        childCount: Int? = nil
    ) {
        self.name = name
        self.isDirectory = isDirectory
        self.size = size
        self.modified = modified
        self.created = created
        self.childCount = childCount
    }

    /// Sort keys: names ignore case, and missing values sort first.
    var sortName: String { name.lowercased() }
    var sortCreated: Date { created ?? .distantPast }
    var sortChildCount: Int { childCount ?? -1 }
}

/// What a folder's contents take up.
public struct FolderSize: Hashable, Sendable {
    /// The measured size in bytes.
    public var bytes: UInt64
    /// False when the measurement stopped early or skipped unreadable parts.
    public var complete: Bool

    /// Creates a size result and records whether measurement finished.
    public init(bytes: UInt64, complete: Bool) {
        self.bytes = bytes
        self.complete = complete
    }
}
