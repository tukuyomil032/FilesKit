# 設定と言語

FilesKitは、設定を`UserDefaults`に保存します。自分の設定画面からも、同じキーを使えます。

[APIリファレンス（英語）](../../api/preferences.md) · [English](../../guides/preferences.md)

## 保存するもの

| 設定 | 範囲 | キー |
| --- | --- | --- |
| 隠しファイル、グループ分け、アイコンの大きさとスタイル | すべてのフォルダ | `showsHiddenKey`, `groupingKey`, `iconSizeKey`, `fileIconStyleKey`, `folderIconStyleKey` |
| 表示を覚えていないフォルダの表示 | すべてのフォルダ | `defaultViewKey` |
| ツールバーの並び | すべてのフォルダ | 非公開 |
| フォルダごとの表示、よく使うフォルダ | 1つの`rootID` | 非公開 |

## 設定画面を作る

![隠しファイル、フォルダを開くときの表示、フォルダのアイコンを選ぶフォーム](../../images/preferences-settings.webp)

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

- `@AppStorage`には、ブラウザと同じ`defaults`を渡します。初期値もそろえます。隠しファイルはオフ、表示はリスト、アイコンはカラーです。
- 隠しファイルとアイコンのスタイルは、開いているブラウザにすぐ反映されます。初期の表示は、次にフォルダを開いたときに使われます。
- 開いているブラウザのグループ分けを変えるには、`model.grouping`を設定します。

## アプリの言語に合わせる

![ブラウザの下のボタンで、見出しが英語と日本語に切り替わる](../../images/preferences-language.webp)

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

FilesKitは英語と日本語に対応しています。`language`は文章が必要になるたびに読むので、`@Observable`のオブジェクトの値を使うと、開いているブラウザもすぐに変わります。指定しなければシステムの言語に従い、対応していない言語では英語になります。

`FilesCommands`にも別に`language`があります。両方に同じクロージャを渡してください。

## 2つのブラウザの設定を分ける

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

よく使うフォルダと表示は、`rootID`が違うだけで分かれます。`prefix`も変えると、ツールバー、隠しファイル、アイコンのスタイルも分かれます。テストでは、専用の`UserDefaults(suiteName:)`を渡してください。

## 良い例と悪い例

### rootIDを変えない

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

起動するたびに、新しい名前で保存されます。前回の表示とよく使うフォルダは残っていますが、二度と見つけられません。決まった文字列か、プロジェクトと一緒に保存したidを使ってください。
