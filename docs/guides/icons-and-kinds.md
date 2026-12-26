# Icons and kinds

FilesKit has colored icons for common files and folders. Add your own, and give your files a heading of their own.

[API reference](../api/customization.md#filesiconresolver) · [日本語](../ja/guides/icons-and-kinds.md)

## Add an icon and a kind

![Files ending in .task have a seal as their icon and are under the heading Tasks](../images/icons-and-kinds.webp)

<!-- snippet: icons-and-kinds -->
```swift
@MainActor
func projectFilesConfiguration(rootURL: URL) -> FilesConfiguration {
    let icons = FilesIconResolver(
        iconName: { name, isDirectory in
            !isDirectory && name.hasSuffix(".task") ? "task" : nil
        },
        image: { iconName in
            guard iconName == "task" else { return nil }
            return NSImage(systemSymbolName: "checkmark.seal.fill", accessibilityDescription: "Task")
        },
        symbol: { name in
            name.hasSuffix(".task") ? "checkmark.seal" : nil
        }
    )
    let taskKind = FilesKind(
        id: "tasks",
        title: { "Tasks" },
        matches: { !$0.isDirectory && $0.name.hasSuffix(".task") }
    )

    return FilesConfiguration(
        rootID: "task-project",
        rootTitle: { rootURL.lastPathComponent },
        icons: icons,
        extraKinds: [taskKind]
    )
}
```

The three closures of `FilesIconResolver` answer different questions. Return `nil` for everything you do not want to change.

| Closure | Question | Used for |
| --- | --- | --- |
| `iconName` | What is this entry's icon called? | The colored style |
| `image` | What does the icon with this name look like? | The colored style |
| `symbol` | Which SF Symbol does this file get? | The simple style, files only |

A `FilesKind` adds a heading to Group by Kind and is the Kind in Get Info. Your kinds are asked first, in order, and the first match wins. The id must differ from the built-in ones: `folder`, `config`, `log`, `java`, `archive`, `image`, `script`, `text`, `code` and `other`.

## Let people choose the style

![A settings row with the color and the simple icons of three files](../images/icons-style.webp)

<!-- snippet: icons-style -->
```swift
struct IconStylePicker: View {
    let preferences: FilesPreferences
    @AppStorage private var fileStyle: FileIconStyle

    init(preferences: FilesPreferences = FilesPreferences()) {
        self.preferences = preferences
        _fileStyle = AppStorage(
            wrappedValue: .color, preferences.fileIconStyleKey, store: preferences.defaults)
    }

    var body: some View {
        Picker("File icons", selection: $fileStyle) {
            ForEach(FileIconStyle.allCases) { style in
                HStack {
                    FileIconView(name: "App.swift", isDirectory: false, style: style)
                    FileIconView(name: "photo.png", isDirectory: false, style: style)
                    FileIconView(name: "settings.json", isDirectory: false, style: style)
                    Text(style == .color ? "Color" : "Simple")
                }
                .tag(style)
            }
        }
        .pickerStyle(.radioGroup)
    }
}
```

`FileIconView` draws one icon anywhere in your app. With a `style` it is fixed, as in this preview. Without one it follows the setting. Files and folders have separate settings: `fileIconStyleKey` and `folderIconStyleKey`.

## Good and bad

### Name the icon too

<!-- snippet: icons-bad -->
```swift
@MainActor
func unusedTaskImage() -> FilesIconResolver {
    FilesIconResolver(image: { iconName in
        guard iconName == "task" else { return nil }
        return NSImage(systemSymbolName: "checkmark.seal.fill", accessibilityDescription: "Task")
    })
}
```

FilesKit first asks for the icon's name, then for the picture with that name. Here no file has an icon called `task`, so the picture is never used. Return the name from `iconName`, as in the example above.
