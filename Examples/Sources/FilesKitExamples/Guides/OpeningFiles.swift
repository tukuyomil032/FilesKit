// SPDX-License-Identifier: MIT

import FilesKit
import Observation
import SwiftUI

// docs:begin opening-editor
@MainActor
@Observable
final class TextEditorState {
    var title = "Nothing open"
    var text = ""

    func open(_ request: FilesOpenRequest, in folder: URL) {
        title = request.name
        text = (try? String(contentsOf: folder.appending(path: request.path), encoding: .utf8)) ?? ""
    }
}

struct EditorWindow: View {
    @State private var editor: TextEditorState
    @State private var model: FilesModel

    init(folder: URL) throws {
        let editor = TextEditorState()
        _editor = State(initialValue: editor)
        _model = State(
            initialValue: FilesModel(
                provider: try LocalFileSystem(root: folder),
                configuration: FilesConfiguration(
                    rootID: "editor", rootTitle: { folder.lastPathComponent },
                    onOpenFile: { request in editor.open(request, in: folder) })))
    }

    var body: some View {
        HStack(spacing: 0) {
            FilesBrowser(model: model)
            Divider()
            VStack(alignment: .leading) {
                Text(editor.title).font(.headline)
                TextEditor(text: $editor.text).font(.body.monospaced())
            }
            .padding()
            .frame(width: 270)
        }
    }
}
// docs:end opening-editor

// docs:begin opening-bad
@MainActor
func silentOpenConfiguration(rootURL: URL) -> FilesConfiguration {
    FilesConfiguration(
        rootID: "silent-open",
        rootTitle: { rootURL.lastPathComponent },
        onOpenFile: { _ in }
    )
}
// docs:end opening-bad

extension Example {
    static let opening: [Example] = [
        Example("opening-editor", duration: 5) { folder in
            try EditorWindow(folder: folder)
        } play: { hand in
            await hand.wait(0.3)
            await hand.doubleClick("README.md")
            await hand.wait(1)
            await hand.doubleClick("packing.task")
            await hand.wait(1)
            await hand.rest()
        }
    ]
}
