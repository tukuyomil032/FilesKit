# メニューとショートカット

メニューは`FilesCommands`が足します。ほかのキーは、ブラウザに最初から付いています。

[APIリファレンス（英語）](../../api/shortcuts.md) · [English](../../guides/shortcuts.md)

## メニューを足す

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

- 「ファイル」には選択項目から新規フォルダ、「編集」には項目をここに移動、「表示」には4つの表示、グループ分け、隠しファイル、ツールバーのカスタマイズが入ります。「移動」は新しいメニューで、戻る、進む、上のフォルダ、よく使うフォルダがあります。
- 項目は、一番手前のウィンドウにあるブラウザに働きます。ウィンドウが複数あっても、足すのは1回です。
- `language`と`rootTitle`には、`FilesConfiguration`と同じクロージャを渡します。`rootTitle`は、よく使うフォルダの一覧でルートの名前になります。

## キーの一覧

| キー | 動作 | 付けているもの |
| --- | --- | --- |
| ⌘1から⌘4 | アイコン、リスト、カラム、ギャラリー | `FilesCommands` |
| ⌘[と⌘] | 戻る、進む | `FilesCommands` |
| ⌘↑ | 上のフォルダ | `FilesCommands` |
| ⇧⌘. | 隠しファイルの表示の切り替え | `FilesCommands` |
| ⌃⌘N | 選択項目から新規フォルダ | `FilesCommands` |
| ⌥⌘V | コピーしたファイルをここへ移動 | `FilesCommands` |
| ⌘F | 絞り込み | ブラウザ |
| ⌘I | 情報を見る | ブラウザ |
| ⌘Yかスペース | クイックルック | ブラウザ |
| ⌘D | 複製 | ブラウザ |
| ⌘⌫ | ゴミ箱に入れる | ブラウザ |
| ⌥⌘C | パスをコピー | ブラウザ |
| ⌘R | 読み直す | ブラウザ |
| Return | 開く | ブラウザ |
| ⌘C、⌘V、⌘Z、⇧⌘Z | コピー、ペースト、取り消し、やり直し | アプリの「編集」メニュー |

`FilesCommands`がなければ、表でそう書いたキーは使えません。ほかのキーは使えます。ブラウザのあるウィンドウでは、どのキーも空けておいてください。

## 良い例と悪い例

### ブラウザのある画面に付ける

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

メニューは出ますが、使えるブラウザがどのウィンドウにもないので、項目はすべて淡色になります。`FilesCommands`は、ブラウザを表示するシーンに付けてください。
