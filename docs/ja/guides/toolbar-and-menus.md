# ツールバーとメニュー

自分のアプリにしかない機能を足せます。選んだファイルに使うボタン、「情報を見る」の行、そのほかのコマンド用のメニューの3つです。

[APIリファレンス（英語）](../../api/customization.md) · [English](../../guides/toolbar-and-menus.md)

3つとも`FilesBrowser`のモディファイアです。`.frame`などより先に、直接付けてください。

## アクションを足す

![READMEを選び、Count Wordsのボタンを押すと「12 words」と出る](../../images/toolbar-action.webp)

<!-- snippet: toolbar-action -->
```swift
struct WordCountBrowser: View {
    let model: FilesModel
    @State private var result = ""
    @State private var isShowingResult = false

    var body: some View {
        FilesBrowser(model: model)
            .filesActions([
                FilesAction(
                    id: "count-words", title: "Count Words", symbol: "textformat.123",
                    isEnabled: { entries in !entries.isEmpty && entries.allSatisfy { !$0.isDirectory } },
                    run: count)
            ])
            .alert(result, isPresented: $isShowingResult) {}
    }

    private func count(_ entries: [FileEntry]) {
        let words = entries.reduce(0) { total, entry in
            guard let url = try? model.provider.localURL(model.relative(entry.name)),
                let text = try? String(contentsOf: url, encoding: .utf8)
            else { return total }
            return total + text.split(whereSeparator: \.isWhitespace).count
        }
        result = "\(words) words"
        isShowingResult = true
    }
}
```

- 右クリックメニューには、すぐに出ます。ボタンは「ツールバーをカスタマイズ」の中にあり、使うかどうかは利用者が決めます。
- `isEnabled`には、選んでいる項目が届きます。`false`を返すと、ボタンは淡色になり、メニューには出ません。書かなければ、1つ以上選んでいるときに使えます。
- `run`にも同じ項目が届きます。パスは`model.relative(_:)`、ファイルは`provider.localURL(_:)`で取れます。
- 結果は自分で表示します。この例では`.alert`を使っています。組み込みの通知は、FilesKit自身の操作だけに使われます。アプリに自作の[`FilesFeedback`](feedback.md#自作のダイアログを使う)があれば、その`show(_:)`を呼びます。

## ツールバーを並べ替えられるようにする

![カスタマイズのパネルからCount Wordsをツールバーへドラッグする](../../images/toolbar-customize.webp)

最初から使えます。ツールバーを右クリックするか、「表示」メニューを使います。コードから開くには、`model.isCustomizingToolbar = true`にします。

並びはフォルダごとではなく、[設定](preferences.md)に保存されます。同じ設定を使うブラウザには、同じアクションを付けてください。アクションがないボタンは、保存した並びから外れます。

## 「情報を見る」に行を足す

![カラム表示で2枚の写真を順に選ぶと、横の欄にカメラとアルバムが出る](../../images/toolbar-facts.webp)

<!-- snippet: toolbar-facts -->
```swift
struct BrowserWithFacts: View {
    let model: FilesModel

    var body: some View {
        FilesBrowser(model: model)
            .filesFacts { entry, path in
                guard entry.name.hasSuffix(".png") else { return [] }
                return [
                    FilesFact(title: "Camera", value: "Field Camera 2"),
                    FilesFact(title: "Album", value: path.components(separatedBy: "/").first ?? "None"),
                ]
            }
    }
}
```

「情報を見る」（⌘I）と、カラム表示とギャラリー表示の横の欄に出ます。クロージャは`async`で、項目を表示するたびに動くので、その場でファイルを読めます。書くことがなければ、空の配列を返します。

## メニューを足す

![ツールバーの端のメニューに、Sync NowとRefreshがある](../../images/toolbar-overflow.webp)

<!-- snippet: toolbar-overflow -->
```swift
struct BrowserWithMenu: View {
    let model: FilesModel
    let sync: () -> Void

    var body: some View {
        FilesBrowser(model: model)
            .filesOverflowMenu {
                Button("Sync Now", systemImage: "arrow.triangle.2.circlepath", action: sync)
                Button("Refresh", systemImage: "arrow.clockwise") { Task { await model.reload() } }
            }
    }
}
```

ツールバーの端の»メニューに入ります。項目があるときは、»がいつも表示されます。狭いウィンドウで入りきらないボタンも、ここに入ります。選んだファイルと関係のないコマンドに使ってください。

## 良い例と悪い例

### 独自のidを使う

<!-- snippet: toolbar-bad -->
```swift
@MainActor
func conflictingTrashAction() -> FilesAction {
    FilesAction(id: "trash", title: "Review", symbol: "checkmark.seal") { _ in
        print("Review selection")
    }
}
```

`trash`は、FilesKitのボタンが使っているidです。このアクションがその場所に入り、ゴミ箱へ移すはずのボタンが別の動作をします。使えないidは、`FilesAction.reservedIDs`にすべてあります。

idは、あとから変えないでください。保存したツールバーの並びが、このidを使っています。
