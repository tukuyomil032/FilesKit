# ファイル操作

ツールバーでできるファイル操作は、すべてモデルのメソッドでもできます。質問、通知、取り消しも同じです。

[APIリファレンス（英語）](../../api/operations.md) · [English](../../guides/operations.md)

## コードから操作する

![ブラウザの下のボタンでログをゴミ箱へ移し、Undoで元に戻す](../../images/operations-undo.webp)

<!-- snippet: operations-undo -->
```swift
struct FileOperationControls: View {
    let model: FilesModel

    var body: some View {
        HStack {
            Button("Rename") {
                guard let name = model.selection.first else { return }
                Task { await model.rename(name) }
            }
            Button("Move to Trash") {
                Task { await model.trash(model.selection) }
            }
            Button("Undo", action: model.undo)
            Button("Redo", action: model.redo)
        }
    }
}
```

- メソッドには、開いているフォルダの中の名前を渡します。`move(_:to:)`だけは、ルートからのパスを渡します。
- 利用者の答えとファイルの処理を待つので、`async`です。
- `create`、`rename`、`trash`は、先に質問します。`trash`、`duplicate`、`compress`、`extract`は、別の処理が動いている間は何もしません。`model.isBusy`を使って、ボタンを淡色にしてください。
- エラーは投げません。失敗したことは[通知](feedback.md)で伝えます。

## 取り消せる操作

| 取り消せる | 取り消せない |
| --- | --- |
| 新規作成、名前の変更、移動、ゴミ箱、ペースト、選択項目から新規フォルダ | 複製、取り込み、zipの圧縮と展開 |

⌘Zは、ファイルにフォーカスがあるときに使えます。`model.undoManager`は普通の`UndoManager`なので、自作のメニューからも使えます。取り消しには、変更ができて実際のファイルがある[取得元](file-sources.md)が必要です。

その間にファイルの場所が変わっていたら、取り消しは何も変えずにエラーを出します。

## できないこと

`LocalFileSystem`は、次のときに[`FilesError`](../../api/operations.md#fileserror)で断ります。

| エラー | どんなとき |
| --- | --- |
| `alreadyExists` | 同じ名前がある。上書きは決してしません |
| `unsafePath` | パスがフォルダの外へ出るか、シンボリックリンクを通る |
| `tooLarge` | 取り込みが10万ファイル、合計8 GB、1ファイル2 GB、32階層のどれかを超える |
| `timedOut` | 取り込みかzipの処理が5分を超える |
| `invalidArchive` | zipが壊れているか、暗号化されているか、外へ出るパスを含む |

## 良い例と悪い例

### 取得元ではなくモデルを使う

<!-- snippet: operations-bad -->
```swift
func permanentlyDelete(
    _ path: String,
    using provider: any WritableFileSystem
) async throws {
    try await provider.delete([path])
}
```

`delete`は確認をせず、ゴミ箱も使わず、取り消せません。ブラウザにもファイルが表示されたままになります。`model.trash`なら、どれも正しく処理します。

### 自分で変えたら読み直す

FilesKitはフォルダを監視していません。アプリやほかのアプリがファイルを書いたら、`model.reload()`を呼んでください。利用者は⌘Rで読み直せます。
