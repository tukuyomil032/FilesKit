# Menus and shortcuts

`FilesCommands` adds the menus. The browser brings the other keys itself.

[API reference](../api/shortcuts.md) · [日本語](../ja/guides/shortcuts.md)

## Add the menus

<!-- snippet: shortcuts-commands -->
```swift
@MainActor
struct FilesWindowScene: Scene {
    let model: FilesModel

    var body: some Scene {
        WindowGroup {
            FilesBrowser(model: model)
        }
        .commands {
            FilesCommands(
                language: model.configuration.language,
                rootTitle: model.configuration.rootTitle)
        }
    }
}
```

- File gets New Folder with Selection, Edit gets Move Item Here, and View gets the four views, Group By, hidden files and Customize Toolbar. Go is a new menu with back, forward, the enclosing folder and the favorites.
- The items act on the browser in the front window. With several windows, add the commands once.
- `language` and `rootTitle` take the same closures as `FilesConfiguration`. `rootTitle` names the root in the list of favorites.

## Every key

| Key | Does | From |
| --- | --- | --- |
| ⌘1 to ⌘4 | Icons, list, columns, gallery | `FilesCommands` |
| ⌘[ and ⌘] | Back and forward | `FilesCommands` |
| ⌘↑ | Enclosing folder | `FilesCommands` |
| ⇧⌘. | Show or hide hidden files | `FilesCommands` |
| ⌃⌘N | New Folder with Selection | `FilesCommands` |
| ⌥⌘V | Move the copied files here | `FilesCommands` |
| ⌘F | Filter | Browser |
| ⌘I | Get Info | Browser |
| ⌘Y, or Space | Quick Look | Browser |
| ⌘D | Duplicate | Browser |
| ⌘⌫ | Move to Trash | Browser |
| ⌥⌘C | Copy the path | Browser |
| ⌘R | Reload | Browser |
| Return | Open | Browser |
| ⌘C, ⌘V, ⌘Z, ⇧⌘Z | Copy, paste, undo, redo | The app's Edit menu |

Without `FilesCommands`, the keys marked with it do not work. The others do. Leave all of them free in windows that show a browser.

## Good and bad

### Put them where the browser is

<!-- snippet: shortcuts-bad -->
```swift
@MainActor
struct CommandsWithoutFilesWindow: Scene {
    var body: some Scene {
        WindowGroup {
            Text("This window has no Files browser")
        }
        .commands {
            FilesCommands()
        }
    }
}
```

The menus are there, but every item is dimmed: no window has a browser for them. Add `FilesCommands` to the scene that shows one.
