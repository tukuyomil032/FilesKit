# Preferences and language

FilesKit saves its settings in `UserDefaults`. Your settings screen can bind to the same keys.

[API reference](../api/preferences.md) · [日本語](../ja/guides/preferences.md)

## What is saved

| Setting | For | Key |
| --- | --- | --- |
| Hidden files, grouping, icon size, icon styles | All folders | `showsHiddenKey`, `groupingKey`, `iconSizeKey`, `fileIconStyleKey`, `folderIconStyleKey` |
| The view of folders without one of their own | All folders | `defaultViewKey` |
| Toolbar layout | All folders | Internal |
| Each folder's view, favorites | One `rootID` | Internal |

## A settings screen

![A form with hidden files, the view to open folders in and the folder icons](../images/preferences-settings.webp)

<!-- snippet: preferences-settings -->
```swift
struct FilesSettingsView: View {
    @AppStorage private var showsHidden: Bool
    @AppStorage private var defaultView: FilesViewMode
    @AppStorage private var folderIcons: FileIconStyle

    init(preferences: FilesPreferences) {
        let store = preferences.defaults
        _showsHidden = AppStorage(wrappedValue: false, preferences.showsHiddenKey, store: store)
        _defaultView = AppStorage(wrappedValue: .list, preferences.defaultViewKey, store: store)
        _folderIcons = AppStorage(wrappedValue: .color, preferences.folderIconStyleKey, store: store)
    }

    var body: some View {
        Form {
            Toggle("Show hidden files", isOn: $showsHidden)
            Picker("Open folders as", selection: $defaultView) {
                ForEach(FilesViewMode.allCases) { Label($0.rawValue.capitalized, systemImage: $0.symbol).tag($0) }
            }
            Picker("Folder icons", selection: $folderIcons) {
                ForEach(FileIconStyle.allCases) { Text($0.rawValue.capitalized).tag($0) }
            }
        }
        .formStyle(.grouped)
    }
}
```

- Give `@AppStorage` the same `defaults` as the browser, and start from the same values: hidden files off, list view, color icons.
- Hidden files and icon styles change in an open browser at once. The default view is used the next time a folder opens.
- To change the grouping of an open browser, set `model.grouping`.

## Follow the app's language

![The buttons under the browser switch its headings between English and Japanese](../images/preferences-language.webp)

<!-- snippet: preferences-language -->
```swift
@MainActor
@Observable
final class LanguageSetting {
    var code = FilesConfiguration.systemLanguage
}

struct BrowserWithLanguage: View {
    @State private var language: LanguageSetting
    @State private var model: FilesModel

    init(files: any FileSystemProvider) {
        let language = LanguageSetting()
        _language = State(initialValue: language)
        _model = State(
            initialValue: FilesModel(
                provider: files,
                configuration: FilesConfiguration(
                    rootID: "language", rootTitle: { language.code == "ja" ? "プロジェクト" : "Project" },
                    language: { language.code })))
    }

    var body: some View {
        VStack(spacing: 0) {
            FilesBrowser(model: model)
            Divider()
            HStack {
                Button("English") { language.code = "en" }
                Button("日本語") { language.code = "ja" }
            }
            .padding(10)
        }
    }
}
```

FilesKit has English and Japanese. `language` is read each time a text is needed, so a value from an `@Observable` object changes an open browser at once. Without it, FilesKit follows the system. Any other code gives English.

`FilesCommands` has its own `language`. Pass the same closure to both.

## Two browsers with separate settings

<!-- snippet: preferences-prefix -->
```swift
@MainActor
func makeTwoBrowsers(notes: any FileSystemProvider, archive: any FileSystemProvider) -> [FilesModel] {
    [
        FilesModel(
            provider: notes,
            configuration: FilesConfiguration(
                rootID: "notes", rootTitle: { "Notes" }, preferences: FilesPreferences(prefix: "notes."))),
        FilesModel(
            provider: archive,
            configuration: FilesConfiguration(
                rootID: "archive", rootTitle: { "Archive" }, preferences: FilesPreferences(prefix: "archive."))),
    ]
}
```

Different `rootID`s already keep favorites and views apart. A different prefix also separates the toolbar, hidden files and icon styles. For tests, pass a `UserDefaults(suiteName:)` of their own.

## Good and bad

### Keep the rootID

<!-- snippet: preferences-bad -->
```swift
@MainActor
func makeUnstableProjectModel(provider: any FileSystemProvider) -> FilesModel {
    let configuration = FilesConfiguration(
        rootID: UUID().uuidString,
        rootTitle: { "Project" })
    return FilesModel(provider: provider, configuration: configuration)
}
```

Each start saves under a new name. The views and favorites from last time are still in the defaults, but nothing finds them again. Use a fixed string, or an id you save together with the project.
