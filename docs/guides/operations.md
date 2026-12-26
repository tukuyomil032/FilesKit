# File operations

Everything the toolbar does to files is also a method of the model, with the same questions, messages and undo.

[API reference](../api/operations.md) · [日本語](../ja/guides/operations.md)

## Start an operation from code

![A log is moved to the Trash with a button under the browser, and Undo brings it back](../images/operations-undo.webp)

<!-- snippet: operations-undo -->
```swift
struct FileOperationControls: View {
    let model: FilesModel

    var body: some View {
        HStack {
            Button("Rename") {
                guard let name = model.selection.first else { return }
                Task { await model.rename(name) }
            }
            Button("Move to Trash") {
                Task { await model.trash(model.selection) }
            }
            Button("Undo", action: model.undo)
            Button("Redo", action: model.redo)
        }
    }
}
```

- The methods take names in the open folder. `move(_:to:)` is the exception: it takes paths below the root.
- They are `async` because they wait for people's answers and for the files.
- `create`, `rename` and `trash` ask first. `trash`, `duplicate`, `compress` and `extract` do nothing while another action is running, so dim your buttons with `model.isBusy`.
- They never throw. A failure goes to the [feedback](feedback.md).

## What can be undone

| Undo works | Undo does not |
| --- | --- |
| New, rename, move, Trash, paste, New Folder with Selection | Duplicate, import, zip and unzip |

⌘Z works while the files have the focus. `model.undoManager` is an ordinary `UndoManager`, for a menu of your own. Undo needs a [provider](file-sources.md) that can write and has local files.

If a file has changed its place in the meantime, undo leaves everything as it is and shows an error.

## What does not work

`LocalFileSystem` says no in these cases, with a [`FilesError`](../api/operations.md#fileserror):

| Error | When |
| --- | --- |
| `alreadyExists` | The name is taken. Nothing is ever replaced |
| `unsafePath` | The path leaves the folder or goes through a symbolic link |
| `tooLarge` | An import of more than 100,000 files, 8 GB, 2 GB for one file, or 32 levels |
| `timedOut` | An import or an archive takes more than 5 minutes |
| `invalidArchive` | The zip is damaged, encrypted, or holds paths that lead outside |

## Good and bad

### Use the model, not the provider

<!-- snippet: operations-bad -->
```swift
func permanentlyDelete(
    _ path: String,
    using provider: any WritableFileSystem
) async throws {
    try await provider.delete([path])
}
```

`delete` does not ask, does not use the Trash and cannot be undone. The browser also keeps showing the file. `model.trash` does all of that right.

### Reload after your own changes

FilesKit does not watch the folder. When your app or another one writes a file, call `model.reload()`. People can press ⌘R.
