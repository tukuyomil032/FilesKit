# アイコンと種類

FilesKitには、よく使うファイルとフォルダのカラーアイコンがあります。独自のアイコンや、自分のファイル用の見出しも足せます。

[APIリファレンス（英語）](../../api/customization.md#filesiconresolver) · [English](../../guides/icons-and-kinds.md)

## アイコンと種類を足す

![.taskで終わるファイルに印章のアイコンが付き、Tasksの見出しの下に並んでいる](../../images/icons-and-kinds.webp)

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

`FilesIconResolver`の3つのクロージャは、それぞれ別の質問に答えます。変えたくないものには`nil`を返します。

| クロージャ | 質問 | 使う場面 |
| --- | --- | --- |
| `iconName` | この項目のアイコンの名前は？ | カラー |
| `image` | この名前のアイコンの絵は？ | カラー |
| `symbol` | このファイルに使うSF Symbolは？ | シンプル（ファイルのみ） |

`FilesKind`は、種類ごとのグループ分けに見出しを足し、「情報を見る」の種類にも出ます。自分で足した種類が先に、書いた順で調べられ、最初に合ったものを使います。idは、組み込みの`folder`、`config`、`log`、`java`、`archive`、`image`、`script`、`text`、`code`、`other`と重ならないようにしてください。

## 利用者がスタイルを選べるようにする

![設定の行に、3つのファイルのカラーとシンプルのアイコンが並ぶ](../../images/icons-style.webp)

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

`FileIconView`は、アプリのどこにでも1つのアイコンを描けます。この見本のように`style`を渡すと、そのスタイルに固定されます。渡さなければ設定に従います。ファイルとフォルダの設定は別々で、`fileIconStyleKey`と`folderIconStyleKey`です。

## 良い例と悪い例

### アイコンの名前も返す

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

FilesKitは、先にアイコンの名前を聞き、次にその名前の絵を聞きます。ここでは`task`という名前のアイコンを持つファイルがないので、絵は使われません。上の例のように、`iconName`で名前を返してください。
