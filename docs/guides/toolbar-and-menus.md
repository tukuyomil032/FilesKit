# Toolbar and menus

Add what only your app can do: a button for the selected files, lines in Get Info, and a menu for everything else.

[API reference](../api/customization.md) · [日本語](../ja/guides/toolbar-and-menus.md)

These three modifiers belong to `FilesBrowser`. Call them right on it, before `.frame` and the like.

## Add an action

![A README is selected and the Count Words button shows "12 words"](../images/toolbar-action.webp)

<!-- snippet: toolbar-action -->
```swift
struct WordCountBrowser: View {
    let model: FilesModel
    @State private var result = ""
    @State private var isShowingResult = false

    var body: some View {
        FilesBrowser(model: model)
            .filesActions([
                FilesAction(
                    id: "count-words", title: "Count Words", symbol: "textformat.123",
                    isEnabled: { entries in !entries.isEmpty && entries.allSatisfy { !$0.isDirectory } },
                    run: count)
            ])
            .alert(result, isPresented: $isShowingResult) {}
    }

    private func count(_ entries: [FileEntry]) {
        let words = entries.reduce(0) { total, entry in
            guard let url = try? model.provider.localURL(model.relative(entry.name)),
                let text = try? String(contentsOf: url, encoding: .utf8)
            else { return total }
            return total + text.split(whereSeparator: \.isWhitespace).count
        }
        result = "\(words) words"
        isShowingResult = true
    }
}
```

- The action is in the right-click menu at once. As a button it is in Customize Toolbar, and people decide whether they want it.
- `isEnabled` gets the selected entries. When it returns `false`, the button is dimmed and the menu leaves the item out. Without it, the action needs at least one entry.
- `run` gets the same entries. Use `model.relative(_:)` for a path and `provider.localURL(_:)` for the file.
- Show the result yourself, here with `.alert`. The built-in messages are only for FilesKit's own actions. If your app has its own [`FilesFeedback`](feedback.md#use-your-own-dialogs), call `show(_:)` on it.

## Let people rearrange the toolbar

![Count Words is dragged from the Customize Toolbar panel onto the toolbar](../images/toolbar-customize.webp)

This is built in: right-click the toolbar or use the View menu. From code, set `model.isCustomizingToolbar = true`.

The layout is saved in the [preferences](preferences.md), not per folder. Give every browser with the same preferences the same actions: a button whose action is missing is taken out of the saved layout.

## Add lines to Get Info

![Two pictures are selected one after the other in column view; the side pane shows Camera and Album](../images/toolbar-facts.webp)

<!-- snippet: toolbar-facts -->
```swift
struct BrowserWithFacts: View {
    let model: FilesModel

    var body: some View {
        FilesBrowser(model: model)
            .filesFacts { entry, path in
                guard entry.name.hasSuffix(".png") else { return [] }
                return [
                    FilesFact(title: "Camera", value: "Field Camera 2"),
                    FilesFact(title: "Album", value: path.components(separatedBy: "/").first ?? "None"),
                ]
            }
    }
}
```

The lines show in Get Info (⌘I) and in the side pane of the column and gallery views. The closure is `async` and runs each time an entry is shown, so you can read the file there. Return an empty array when there is nothing to say.

## Add a menu

![The menu at the end of the toolbar offers Sync Now and Refresh](../images/toolbar-overflow.webp)

<!-- snippet: toolbar-overflow -->
```swift
struct BrowserWithMenu: View {
    let model: FilesModel
    let sync: () -> Void

    var body: some View {
        FilesBrowser(model: model)
            .filesOverflowMenu {
                Button("Sync Now", systemImage: "arrow.triangle.2.circlepath", action: sync)
                Button("Refresh", systemImage: "arrow.clockwise") { Task { await model.reload() } }
            }
    }
}
```

The items go into the » menu at the end of the toolbar, which is then always there. Buttons that do not fit in a narrow window join them. Use it for commands that are not about the selected files.

## Good and bad

### Use an id of your own

<!-- snippet: toolbar-bad -->
```swift
@MainActor
func conflictingTrashAction() -> FilesAction {
    FilesAction(id: "trash", title: "Review", symbol: "checkmark.seal") { _ in
        print("Review selection")
    }
}
```

`trash` is one of FilesKit's own buttons. This action takes its place, and the button that used to move files to the Trash now does something else. `FilesAction.reservedIDs` has all ids that are taken.

Never change an id later. It is what the saved toolbar refers to.
