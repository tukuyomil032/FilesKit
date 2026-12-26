// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

/// The browser with its toolbar editor open.
struct ToolbarSample: View {
    let model: FilesModel

    var body: some View {
        FilesBrowser(model: model)
            .task {
                // The editor hangs from the toolbar, which is only there once the window is.
                try? await Task.sleep(for: .milliseconds(500))
                if !Task.isCancelled { model.isCustomizingToolbar = true }
            }
    }
}

/// What an app can add: information about an entry, an action in the toolbar
/// and the right-click menu, and items in the toolbar's » menu.
struct AdditionsSample: View {
    let state: PlaygroundState
    let model: FilesModel

    var body: some View {
        FilesBrowser(model: model)
            .filesFacts { entry, path in
                [FilesFact(title: text("additions.fact"), value: Self.depth(of: path, isFolder: entry.isDirectory))]
            }
            .filesActions([
                FilesAction(
                    id: "check", title: text("additions.action"), symbol: "checkmark.seal",
                    isEnabled: { !$0.isEmpty && $0.allSatisfy { !$0.isDirectory } },
                    run: { state.checkedNames = $0.map(\.name).sorted() })
            ])
            .filesOverflowMenu {
                Button(text("additions.start"), systemImage: "play.fill") {}
                Button(text("additions.stop"), systemImage: "stop.fill") {}
            }
            .alert(
                text("additions.checked"),
                isPresented: Binding(
                    get: { !state.checkedNames.isEmpty }, set: { if !$0 { state.checkedNames = [] } })
            ) {
                Button(text("sample.ok")) {}
            } message: {
                Text(verbatim: state.checkedNames.joined(separator: "\n"))
            }
    }

    @MainActor static func depth(of path: String, isFolder: Bool) -> String {
        let folders = path.split(separator: "/").count - 1
        return folders == 0 ? text("additions.depth.top") : text("additions.depth", "\(folders)")
    }
}

/// A provider without files on this Mac, which opens them itself.
struct InMemorySample: View {
    @Bindable var state: PlaygroundState
    let model: FilesModel

    var body: some View {
        FilesBrowser(model: model)
            .sheet(item: $state.openedFile) { file in
                VStack(alignment: .leading, spacing: 14) {
                    Text(verbatim: file.name).font(.headline)
                    ScrollView {
                        Text(verbatim: file.text ?? text("sample.notText"))
                            .font(.system(.body, design: .monospaced))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Button(text("sample.ok")) { state.openedFile = nil }
                        .keyboardShortcut(.defaultAction)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                .padding(20)
                .frame(width: 440, height: 300)
            }
    }
}
