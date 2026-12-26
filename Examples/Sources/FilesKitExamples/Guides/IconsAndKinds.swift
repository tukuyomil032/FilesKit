// SPDX-License-Identifier: MIT

import AppKit
import FilesKit
import SwiftUI

// docs:begin icons-and-kinds
@MainActor
func projectFilesConfiguration(rootURL: URL) -> FilesConfiguration {
    let icons = FilesIconResolver(
        iconName: { name, isDirectory in
            !isDirectory && name.hasSuffix(".task") ? "task" : nil
        },
        image: { iconName in
            guard iconName == "task" else { return nil }
            return NSImage(systemSymbolName: "checkmark.seal.fill", accessibilityDescription: "Task")
        },
        symbol: { name in
            name.hasSuffix(".task") ? "checkmark.seal" : nil
        }
    )
    let taskKind = FilesKind(
        id: "tasks",
        title: { "Tasks" },
        matches: { !$0.isDirectory && $0.name.hasSuffix(".task") }
    )

    return FilesConfiguration(
        rootID: "task-project",
        rootTitle: { rootURL.lastPathComponent },
        icons: icons,
        extraKinds: [taskKind]
    )
}
// docs:end icons-and-kinds

// docs:begin icons-style
struct IconStylePicker: View {
    let preferences: FilesPreferences
    @AppStorage private var fileStyle: FileIconStyle

    init(preferences: FilesPreferences = FilesPreferences()) {
        self.preferences = preferences
        _fileStyle = AppStorage(
            wrappedValue: .color, preferences.fileIconStyleKey, store: preferences.defaults)
    }

    var body: some View {
        Picker("File icons", selection: $fileStyle) {
            ForEach(FileIconStyle.allCases) { style in
                HStack {
                    FileIconView(name: "App.swift", isDirectory: false, style: style)
                    FileIconView(name: "photo.png", isDirectory: false, style: style)
                    FileIconView(name: "settings.json", isDirectory: false, style: style)
                    Text(style == .color ? "Color" : "Simple")
                }
                .tag(style)
            }
        }
        .pickerStyle(.radioGroup)
    }
}
// docs:end icons-style

// docs:begin icons-bad
@MainActor
func unusedTaskImage() -> FilesIconResolver {
    FilesIconResolver(image: { iconName in
        guard iconName == "task" else { return nil }
        return NSImage(systemSymbolName: "checkmark.seal.fill", accessibilityDescription: "Task")
    })
}
// docs:end icons-bad

extension Example {
    static let icons: [Example] = [
        Example("icons-and-kinds", height: 560) { folder in
            let model = FilesModel(
                provider: try LocalFileSystem(root: folder), configuration: projectFilesConfiguration(rootURL: folder))
            model.grouping = .kind
            return FilesBrowser(model: model)
        },
        Example("icons-style", width: 360, height: 130) { _ in IconStylePicker().padding() },
    ]
}
