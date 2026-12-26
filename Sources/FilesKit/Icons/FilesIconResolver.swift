// SPDX-License-Identifier: MIT

import AppKit

/// Lets an app add its own colored icons or replace the built-in ones.
@MainActor
public struct FilesIconResolver {
    /// The icon's name for an entry, or nil to use the built-in choice.
    public var iconName: (_ name: String, _ isDirectory: Bool) -> String?
    /// The image for an icon name, or nil when the app has none by that name;
    /// FilesKit then looks among its own.
    public var image: (_ iconName: String) -> NSImage?
    /// The SF Symbol of a file in the simple icon style, or nil to use the
    /// built-in choice.
    public var symbol: (_ name: String) -> String?

    /// Creates icon overrides; nil results use FilesKit's built-in choices.
    public init(
        iconName: @escaping (_ name: String, _ isDirectory: Bool) -> String? = { _, _ in nil },
        image: @escaping (_ iconName: String) -> NSImage? = { _ in nil },
        symbol: @escaping (_ name: String) -> String? = { _ in nil }
    ) {
        self.iconName = iconName
        self.image = image
        self.symbol = symbol
    }

    /// The icon's name for an entry: the app's, or FilesKit's.
    public func resolvedName(for name: String, isDirectory: Bool) -> String {
        iconName(name, isDirectory) ?? FileIconCatalog.iconName(for: name, isDirectory: isDirectory)
    }

    func resolvedSymbol(for name: String, isDirectory: Bool) -> String {
        isDirectory ? "folder.fill" : symbol(name) ?? FileKind.symbol(for: name)
    }

    /// The colored icon of an entry.
    public func resolvedImage(for name: String, isDirectory: Bool) -> NSImage? {
        let name = resolvedName(for: name, isDirectory: isDirectory)
        return image(name) ?? FileIconImages.image(named: name)
    }
}
