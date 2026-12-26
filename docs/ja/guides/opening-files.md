# ファイルを開く

ダブルクリックすると、ファイルは既定のアプリで開きます。自分のアプリで開くには、`onOpenFile`を設定します。

[APIリファレンス（英語）](../../api/customization.md#filesopenrequest) · [English](../../guides/opening-files.md)

## 自分のエディターで開く

![README.mdをダブルクリックすると、ブラウザの横のエディターに中身が出る](../../images/opening-editor.webp)

<!-- snippet: opening-editor -->
```swift
@MainActor
@Observable
final class TextEditorState {
    var title = "Nothing open"
    var text = ""

    func open(_ request: FilesOpenRequest, in folder: URL) {
        title = request.name
        text = (try? String(contentsOf: folder.appending(path: request.path), encoding: .utf8)) ?? ""
    }
}

struct EditorWindow: View {
    @State private var editor: TextEditorState
    @State private var model: FilesModel

    init(folder: URL) throws {
        let editor = TextEditorState()
        _editor = State(initialValue: editor)
        _model = State(
            initialValue: FilesModel(
                provider: try LocalFileSystem(root: folder),
                configuration: FilesConfiguration(
                    rootID: "editor", rootTitle: { folder.lastPathComponent },
                    onOpenFile: { request in editor.open(request, in: folder) })))
    }

    var body: some View {
        HStack(spacing: 0) {
            FilesBrowser(model: model)
            Divider()
            VStack(alignment: .leading) {
                Text(editor.title).font(.headline)
                TextEditor(text: $editor.text).font(.body.monospaced())
            }
            .padding()
            .frame(width: 270)
        }
    }
}
```

- クロージャには、種類に関係なく、開かれたファイルがすべて届きます。フォルダは今までどおりブラウザで開きます。
- `path`はルートからの相対パスです。`size`を使うと、大きすぎるファイルを読む前に断れます。
- `line`は、自分のコードが`model.open(_:atLine:)`で開いたときだけ入ります。検索結果の一覧から開くときなどに使います。

上のエディターは、画像などUTF-8のテキストでないファイルを開くと空のままです。そうしたファイルは、自分で既定のアプリに渡します。

```swift
onOpenFile: { request in
    let url = folder.appending(path: request.path)
    if (try? String(contentsOf: url, encoding: .utf8)) != nil {
        editor.open(request, in: folder)
    } else {
        NSWorkspace.shared.open(url)
    }
}
```

右クリックメニューの「このアプリケーションで開く」は、クロージャではなく、いつも選んだアプリで開きます。

## このMacにないファイル

[取得元](file-sources.md)がURLを返さないときは、開けるアプリがありません。`onOpenFile`がないとダブルクリックしても何も起きないので、必ず設定してください。

## 良い例と悪い例

### 必ず何かを開く

<!-- snippet: opening-bad -->
```swift
@MainActor
func silentOpenConfiguration(rootURL: URL) -> FilesConfiguration {
    FilesConfiguration(
        rootID: "silent-open",
        rootTitle: { rootURL.lastPathComponent },
        onOpenFile: { _ in }
    )
}
```

`onOpenFile`を設定すると、既定のアプリの代わりにそれが呼ばれます。クロージャが空だと、ダブルクリックしても何も起きず、理由も分かりません。
