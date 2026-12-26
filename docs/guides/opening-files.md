# Opening files

A double-click opens a file in its default app. Set `onOpenFile` to open it in yours.

[API reference](../api/customization.md#filesopenrequest) · [日本語](../ja/guides/opening-files.md)

## Open in your own editor

![Double-clicking README.md shows its text in the editor beside the browser](../images/opening-editor.webp)

<!-- snippet: opening-editor -->
```swift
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
```

- The closure gets every file people open, whatever its type. Folders still open in the browser.
- `path` is relative to the root. `size` lets you turn down a file that is too big before you read it.
- `line` is set only when your own code opens a file with `model.open(_:atLine:)`, for example from a list of search results.

The editor above stays empty for a picture or any other file that is not UTF-8 text. Pass those on to their default app yourself:

```swift
onOpenFile: { request in
    let url = folder.appending(path: request.path)
    if (try? String(contentsOf: url, encoding: .utf8)) != nil {
        editor.open(request, in: folder)
    } else {
        NSWorkspace.shared.open(url)
    }
}
```

Open With in the right-click menu always goes to the chosen app, not to your closure.

## Files that are not on this Mac

When the [provider](file-sources.md) returns no local URL, there is no default app to open. Without `onOpenFile` a double-click then does nothing, so set it.

## Good and bad

### Always open something

<!-- snippet: opening-bad -->
```swift
@MainActor
func silentOpenConfiguration(rootURL: URL) -> FilesConfiguration {
    FilesConfiguration(
        rootID: "silent-open",
        rootTitle: { rootURL.lastPathComponent },
        onOpenFile: { _ in }
    )
}
```

Setting `onOpenFile` replaces the default app. With an empty closure, a double-click does nothing, and nobody is told why.
