# Getting started

Add FilesKit and show a folder in a window.

[Contents](README.md) · [日本語](ja/getting-started.md)

## What you need

- Xcode 26 or later
- An app for macOS 15 or later

On macOS 26 the toolbar uses Liquid Glass. On macOS 15 the same code draws a material.

## Add the package

In Xcode, choose **File → Add Package Dependencies…** and enter:

```text
https://github.com/tukuyomil032/FilesKit.git
```

Or in `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/tukuyomil032/FilesKit.git", .upToNextMinor(from: "0.1.2"))
],
targets: [
    .executableTarget(
        name: "MyApp",
        dependencies: [.product(name: "FilesKit", package: "FilesKit")])
]
```

A package that builds an app also needs `platforms: [.macOS(.v15)]`.

The first build also downloads [GlassKit](https://github.com/tukuyomil032/GlassKit), which FilesKit draws its glass with.

## Show a folder

![A folder in list view; the pointer opens the Photos folder and selects a picture](images/start-view.webp)

<!-- snippet: start-view -->
```swift
struct FolderView: View {
    let folder: URL
    @State private var model: FilesModel?

    var body: some View {
        Group {
            if let model {
                FilesBrowser(model: model)
            } else {
                ContentUnavailableView("Cannot Open the Folder", systemImage: "folder.badge.questionmark")
            }
        }
        .onAppear(perform: open)
    }

    private func open() {
        guard model == nil, let files = try? LocalFileSystem(root: folder) else { return }
        model = FilesModel(
            provider: files,
            configuration: FilesConfiguration(rootID: "documents", rootTitle: { folder.lastPathComponent }))
    }
}
```

What each part does:

1. `LocalFileSystem` reads and changes one folder. It fails when the folder does not exist or may not be read.
2. `FilesConfiguration` describes the folder. `rootID` is the name its settings are saved under, so never change it. `rootTitle` is what the path bar shows.
3. `FilesModel` holds the open folder, the selection and the undo history. It is kept in `@State`, so it lives as long as the view.
4. `FilesBrowser` draws everything: the toolbar, the files and the path bar.

## Add the menus

<!-- snippet: start-app -->
```swift
struct FolderApp: App {
    var body: some Scene {
        WindowGroup {
            FolderView(folder: .documentsDirectory)
                .frame(minWidth: 640, minHeight: 400)
        }
        .commands { FilesCommands() }
    }
}
```

`FilesCommands` adds the View and Go menus and their shortcuts. The browser puts its buttons in the window's toolbar, so leave that free.

This app reads the Documents folder. If your app is sandboxed, ask for a folder first: see [Work in a sandbox](guides/embedding.md#work-in-a-sandbox).

## Next

- To add your own buttons, read [Toolbar and menus](guides/toolbar-and-menus.md).
- To open files in your app, read [Opening files](guides/opening-files.md).
- Before you ship, go through [Good and bad](good-and-bad.md).
