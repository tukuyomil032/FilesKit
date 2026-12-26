# Views and navigation

Icons, list, columns and gallery, as in Finder. People switch with the toolbar, the View menu or ⌘1 to ⌘4. Your code uses the model.

[API reference](../api/views.md) · [日本語](../ja/guides/views.md)

## Four views

![The same folder as icons, as a list and as columns](../images/views-modes.webp)

Set the folder and the view from code:

<!-- snippet: views-code -->
```swift
@MainActor
func showPhotos(in model: FilesModel) {
    model.navigate(to: ["Photos"])
    model.viewMode = .gallery
}

@MainActor
func showEverythingByKind(in model: FilesModel) {
    model.navigate(to: [])
    model.viewMode = .icons
    model.grouping = .kind
    model.showsHidden = true
}
```

- `navigate(to:)` takes the folder names below the root. An empty array is the root.
- The view is remembered for each folder. A folder without one uses the default from the [preferences](preferences.md), which is the list.
- Column view stays while people browse, whatever the next folder remembers.

## Group

![Group by Kind in the toolbar menu puts folders, settings, logs and texts under headings](../images/views-group.webp)

`model.grouping` is `.none`, `.kind`, `.modified` or `.size`. It works in icons, list and gallery; columns are never grouped. To add a kind of your own, see [Icons and kinds](icons-and-kinds.md).

## Filter

![Typing "task" in the search field leaves two files](../images/views-search.webp)

The search field filters the names in the open folder. It does not look into subfolders, and it is cleared when another folder opens. From code, set `model.filter`. `model.isFiltering = true` opens the field.

## Read the selection

![A line under the browser says how many items there are, then how much is selected](../images/views-selection.webp)

<!-- snippet: views-selection -->
```swift
struct BrowserWithStatus: View {
    let model: FilesModel

    var body: some View {
        VStack(spacing: 0) {
            FilesBrowser(model: model)
            Divider()
            Text(status)
                .foregroundStyle(.secondary)
                .padding(8)
        }
    }

    private var status: String {
        let selected = model.items.filter { model.selection.contains($0.name) }
        guard !selected.isEmpty else { return "\(model.items.count) items" }
        let bytes = selected.reduce(0) { $0 + Int64($1.size) }
        return "\(selected.count) selected, \(bytes.formatted(.byteCount(style: .file)))"
    }
}
```

`selection` holds names in the open folder, not paths. `model.relative(name)` gives the path below the root. `items` is the whole folder: hidden files are in it even when they are not shown.

## Your own controls

<!-- snippet: views-controls -->
```swift
struct BrowserWithControls: View {
    @Bindable var model: FilesModel

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Picker("View", selection: $model.viewMode) {
                    ForEach(FilesViewMode.allCases) { mode in
                        Label(mode.rawValue.capitalized, systemImage: mode.symbol).tag(mode)
                    }
                }

                Picker("Group", selection: $model.grouping) {
                    ForEach(FilesGrouping.allCases) { grouping in
                        Text(grouping.rawValue.capitalized).tag(grouping)
                    }
                }
            }

            TextField("Filter this folder", text: $model.filter)
            FilesBrowser(model: model)
        }
    }
}
```

The model is `@Observable`, so `@Bindable` gives you bindings to it. The toolbar's own buttons follow.

## Good and bad

### Use one model

<!-- snippet: views-bad -->
```swift
struct SeparateControlModel: View {
    @Bindable var controlsModel: FilesModel
    let browserModel: FilesModel

    var body: some View {
        VStack {
            Picker("View", selection: $controlsModel.viewMode) {
                ForEach(FilesViewMode.allCases) { mode in
                    Text(mode.rawValue.capitalized).tag(mode)
                }
            }
            FilesBrowser(model: browserModel)
        }
    }
}
```

The picker changes the view of a model nobody sees. Give both the same model.
