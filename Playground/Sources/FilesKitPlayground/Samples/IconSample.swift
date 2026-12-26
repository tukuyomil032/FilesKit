// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

/// Both icon styles side by side, one name per row, at an adjustable size.
struct IconSample: View {
    @Bindable var state: PlaygroundState

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 8, pinnedViews: [.sectionHeaders]) {
                ForEach(IconGroup.allCases) { group in
                    Section {
                        ForEach(group.names, id: \.self) { name in row(name, isFolder: group == .folders) }
                    } header: {
                        header(group.title)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .toolbar {
            Slider(value: $state.iconSize, in: 16...64, step: 4) { Text(text("icons.size")) }
                .frame(width: 200)
        }
        .navigationTitle(state.part.title)
    }

    private var columnWidth: CGFloat { max(120, state.iconSize + 40) }

    private func header(_ title: String) -> some View {
        HStack(spacing: 0) {
            Text(title).frame(maxWidth: .infinity, alignment: .leading)
            Text(text("icons.color")).frame(width: columnWidth)
            Text(text("icons.simple")).frame(width: columnWidth)
        }
        .font(.callout.weight(.semibold))
        .foregroundStyle(.secondary)
        .padding(.vertical, 8)
        .background(.background)
    }

    private func row(_ name: String, isFolder: Bool) -> some View {
        HStack(spacing: 0) {
            Text(verbatim: name)
                .font(.system(.body, design: .monospaced))
                .frame(maxWidth: .infinity, alignment: .leading)
            ForEach(FileIconStyle.allCases) { style in
                FileIconView(name: name, isDirectory: isFolder, size: state.iconSize, style: style)
                    .frame(width: columnWidth)
            }
        }
        .frame(minHeight: state.iconSize + 6)
    }
}

enum IconGroup: String, CaseIterable, Identifiable {
    case folders, files, code

    var id: Self { self }

    @MainActor var title: String { text("icons.\(rawValue)") }

    var names: [String] {
        switch self {
        case .folders:
            [
                "folder", "src", "test", "docs", "config", "logs", "images", "scripts", "backups", "downloads", "data",
                "lang", "dist", "packages", "resources", "archive", "keys",
            ]
        case .files:
            [
                "settings.json", "config.yml", "config.toml", "notes.txt", "README.md", "latest.log", "photo.png",
                "backup.zip", "build.sh", "data.sql", "unknown.bin",
            ]
        case .code:
            [
                "App.swift", "Main.java", "Plugin.kt", "script.js", "index.ts", "tool.py", "lib.rs", "main.go",
                "main.c", "main.cpp", "Program.cs", "app.rb", "index.php", "init.lua", "index.html", "style.css",
            ]
        }
    }
}
