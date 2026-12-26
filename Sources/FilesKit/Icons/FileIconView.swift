// SPDX-License-Identifier: MIT

import SwiftUI

/// A file's or folder's icon in the style the settings choose: a colored icon,
/// or an SF Symbol for the kind.
public struct FileIconView: View {
    private let name: String
    private let isDirectory: Bool
    private let size: CGFloat
    private let style: FileIconStyle?
    private let icons: FilesIconResolver
    @AppStorage private var fileStyle: FileIconStyle
    @AppStorage private var folderStyle: FileIconStyle

    /// `style` fixes the style, for settings previews; nil follows `preferences`.
    public init(
        name: String, isDirectory: Bool, size: CGFloat = 16, style: FileIconStyle? = nil,
        icons: FilesIconResolver = FilesIconResolver(), preferences: FilesPreferences = FilesPreferences()
    ) {
        self.name = name
        self.isDirectory = isDirectory
        self.size = size
        self.style = style
        self.icons = icons
        _fileStyle = AppStorage(
            wrappedValue: .color, preferences.fileIconStyleKey, store: preferences.defaults)
        _folderStyle = AppStorage(
            wrappedValue: .color, preferences.folderIconStyleKey, store: preferences.defaults)
    }

    /// The icon as `model`'s app draws it.
    init(_ model: FilesModel, name: String, isDirectory: Bool, size: CGFloat = 16) {
        self.init(
            name: name, isDirectory: isDirectory, size: size, icons: model.configuration.icons,
            preferences: model.configuration.preferences)
    }

    public var body: some View {
        Group {
            if let image = coloredImage {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
            } else {
                Image(systemName: icons.resolvedSymbol(for: name, isDirectory: isDirectory))
                    .font(.system(size: size * 0.8))
                    .foregroundStyle(isDirectory ? Color.accentColor : .secondary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }

    /// The colored icon, or nil for the simple style (or a missing SVG).
    private var coloredImage: NSImage? {
        guard Self.style(style, isDirectory: isDirectory, files: fileStyle, folders: folderStyle) == .color
        else { return nil }
        return icons.resolvedImage(for: name, isDirectory: isDirectory)
    }

    /// A fixed style wins; otherwise folders and files follow their own setting.
    nonisolated static func style(
        _ fixed: FileIconStyle?, isDirectory: Bool, files: FileIconStyle, folders: FileIconStyle
    ) -> FileIconStyle {
        fixed ?? (isDirectory ? folders : files)
    }
}
