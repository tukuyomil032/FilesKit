# Embedding

One `FilesModel` for one folder, and a `FilesBrowser` that shows it.

[API reference](../api/embedding.md) · [日本語](../ja/guides/embedding.md)

The simplest browser is in [Getting started](../getting-started.md#show-a-folder). This page is about more than one folder and about sandboxed apps.

## Switch between folders

![Choosing Sources in a sidebar shows that folder in the browser, and Photos goes back](../images/embedding-switch.webp)

<!-- snippet: embedding-switch -->
```swift
struct ProjectBrowser: View {
    let folders: [URL]
    @State private var model: FilesModel?
    @State private var folder: URL?

    var body: some View {
        HStack(spacing: 0) {
            List(folders, id: \.self, selection: $folder) { folder in
                Label(folder.lastPathComponent, systemImage: "folder")
            }
            .frame(width: 150)
            if let model {
                // Another model is another browser: without the id it would keep the old one's state.
                FilesBrowser(model: model).id(ObjectIdentifier(model))
            }
        }
        .onAppear { folder = folders.first }
        .onChange(of: folder) { model = folder.flatMap(makeModel) }
    }

    private func makeModel(for folder: URL) -> FilesModel? {
        guard let files = try? LocalFileSystem(root: folder) else { return nil }
        let name = folder.lastPathComponent
        return FilesModel(
            provider: files, configuration: FilesConfiguration(rootID: "project-\(name)", rootTitle: { name }))
    }
}
```

- Each folder gets its own model and its own `rootID`, so it remembers its own view and favorites.
- `.id(ObjectIdentifier(model))` tells SwiftUI that another model is another browser.
- Here a folder starts again at its root each time it is chosen. To come back to where people were, keep the models in a dictionary instead of creating new ones.

## Work in a sandbox

A sandboxed app may only read its own container and the folders people choose. The permission ends when you give it back, so keep it as long as the model:

<!-- snippet: embedding-sandbox -->
```swift
@MainActor
final class ScopedFolder {
    let url: URL

    init?(url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return nil }
        self.url = url
    }

    deinit {
        url.stopAccessingSecurityScopedResource()
    }
}

struct FolderPickerBrowser: View {
    @State private var access: ScopedFolder?
    @State private var model: FilesModel?

    var body: some View {
        VStack {
            Button("Choose Folder", action: chooseFolder)
            if let model {
                FilesBrowser(model: model).id(ObjectIdentifier(model))
            }
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url, let access = ScopedFolder(url: url) else { return }

        do {
            let provider = try LocalFileSystem(root: url)
            let configuration = FilesConfiguration(
                rootID: url.standardizedFileURL.path,
                rootTitle: { url.lastPathComponent }
            )
            let nextModel = FilesModel(provider: provider, configuration: configuration)
            self.access = access
            model = nextModel
        } catch {
            model = nil
            self.access = nil
        }
    }
}
```

- `ScopedFolder` starts the access when it is created and ends it when it goes away. The view holds it next to the model.
- To open the folder again after a restart, save a security-scoped bookmark of the URL. FilesKit does not do this for you.
- The app needs the entitlement for user-selected files. For anything but looking, that is the read and write one.

## Good and bad

### Keep the model

<!-- snippet: embedding-bad -->
```swift
struct RebuildingFilesView: View {
    let provider: LocalFileSystem
    let configuration: FilesConfiguration

    var body: some View {
        FilesBrowser(model: FilesModel(provider: provider, configuration: configuration))
    }
}
```

SwiftUI runs `body` whenever something changes. Each time, this creates a model that is back at the root with nothing selected and nothing to undo. Keep the model in `@State`, or in an object that lives longer than the view.
