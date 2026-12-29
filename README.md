# FilesKit

![Swift 6.0](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white) ![macOS 15+](https://img.shields.io/badge/macOS-15%2B-000000?logo=apple&logoColor=white) [![License: MIT](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

**A Finder-style file browser for SwiftUI apps on macOS 15+.**

https://github.com/user-attachments/assets/f7167f79-6555-4d33-baa8-a73e6ad51525

[English](README.md) · [日本語](README.ja.md)

FilesKit puts a complete file browser in your window: give it a folder, or your own source of files, and it brings the views, the toolbar, the menus and the file operations.

## Features

- Icon, list, column and gallery views, remembered per folder
- A Liquid Glass toolbar people can customize by dragging, with search and favorites
- New, rename, duplicate, move, import, copy and paste, zip and unzip, Trash, and undo
- Get Info, Quick Look, thumbnails, sharing, and Open With
- Grouping by kind, date or size, a path bar, and drag and drop
- Colored icons for common file and folder names, or plain SF Symbols
- English and Japanese

## Add FilesKit

In Xcode, choose **File → Add Package Dependencies…** and enter `https://github.com/tukuyomil032/FilesKit.git`, or add it to `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/tukuyomil032/FilesKit.git", .upToNextMinor(from: "0.1.2")),
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [.product(name: "FilesKit", package: "FilesKit")]
    ),
]
```

It brings [GlassKit](https://github.com/tukuyomil032/GlassKit) with it, and nothing else.

## Quick start

```swift
import FilesKit
import SwiftUI

@main
struct MyApp: App {
    @State private var model: FilesModel?

    var body: some Scene {
        WindowGroup {
            Group {
                if let model { FilesBrowser(model: model) }
            }
            .task {
                guard model == nil, let folder = try? LocalFileSystem(root: .documentsDirectory) else { return }
                model = FilesModel(
                    provider: folder,
                    configuration: FilesConfiguration(rootID: "documents", rootTitle: { "Documents" }))
            }
        }
        .commands { FilesCommands() }
    }
}
```

Keep the model as long as the window: it holds the folder, the selection and the undo history. `rootID` tells folders apart in the saved settings, so keep it the same between launches.

A sandboxed app needs the user's permission for the folder first, for example through an open panel.

## Add your own

```swift
FilesBrowser(model: model)
    // Lines in Get Info and the side pane.
    .filesFacts { entry, path in [FilesFact(title: "Owner", value: await owner(of: path))] }
    // Buttons in Customize Toolbar, and items in the right-click menu.
    .filesActions([
        FilesAction(id: "check", title: "Check", symbol: "checkmark.seal") { entries in check(entries) }
    ])
    // Items in the toolbar's » menu.
    .filesOverflowMenu { Button("Sync Now") { sync() } }
```

`FilesConfiguration` takes the rest: the language, your own icons (`icons`), kinds for grouping (`extraKinds`), what opens a file (`onOpenFile`), and where settings are kept (`preferences`). Set `model.feedback` to show messages and questions in your own style; otherwise FilesKit uses standard alerts and a short notice.

## Other sources of files

A type that conforms to `FileSystemProvider` can show files from anywhere. What it conforms to decides what people can do, and the rest is dimmed:

| Protocol | Adds |
| --- | --- |
| `FileSystemProvider` | Browsing. When `localURL` returns a URL: opening, Quick Look, copying, sharing and Finder |
| `WritableFileSystem` | New, rename, duplicate, move, import and paste. With `localURL`: the Trash and undo |
| `ArchivingFileSystem` | Zip and unzip |

`LocalFileSystem` conforms to all three. It stays inside its root: paths that leave it, or go through a symbolic link, are refused.

## Keyboard shortcuts

FilesKit uses these while the browser is on screen, so leave them free in your own menus:

⌘1–⌘4 views · ⌘F search · ⌘[ ⌘] ⌘↑ back, forward and up · ⌘I Get Info · ⌘Y Quick Look · ⌘D duplicate · ⌘⌫ Trash · ⌘R refresh · ⌥⌘C copy path · ⌥⌘V move here · ⌃⌘N new folder with selection · ⇧⌘. hidden files

## Documentation

Guides with a picture of every example, the API reference, common mistakes, and rules for AI agents are in [`docs/`](docs/README.md). Start with [Getting started](docs/getting-started.md).

## Requirements

- macOS 15 or later. The Liquid Glass look needs macOS 26; macOS 15 uses a material look.
- Xcode 26 or later to build, because GlassKit uses the macOS 26 SDK

## Limits

- The folder is not watched: changes made by other apps appear after ⌘R or on opening the folder again.
- Search filters the current folder by name; it does not look into subfolders.

## Playground

Run `./run.sh` to build and open the macOS Playground. It shows the browser over a temporary sample folder, a read-only one and one kept in memory, the toolbar editor, the additions above, and the icons, in English and Japanese. It is a separate package in [`Playground/`](Playground), so none of it reaches your app.

## License

MIT License. See [LICENSE](LICENSE). The icons come from Material Icon Theme (MIT) and Material Design Icons (Apache 2.0); see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md), which an app that ships FilesKit has to carry too.
