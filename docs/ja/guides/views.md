# 表示と移動

Finderと同じように、アイコン、リスト、カラム、ギャラリーがあります。利用者はツールバー、「表示」メニュー、⌘1から⌘4で切り替えます。コードからはモデルを使います。

[APIリファレンス（英語）](../../api/views.md) · [English](../../guides/views.md)

## 4つの表示

![同じフォルダを、アイコン、リスト、カラムで表示する](../../images/views-modes.webp)

コードからフォルダと表示を決めるには、次のようにします。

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

- `navigate(to:)`には、ルートより下のフォルダ名を順に渡します。空の配列はルートです。
- 表示は、フォルダごとに覚えます。まだ覚えていないフォルダでは、[設定](preferences.md)の初期値を使います。最初はリストです。
- カラム表示の間は、移動先のフォルダが別の表示を覚えていても、カラムのままです。

## グループ分け

![ツールバーのメニューで種類ごとに分けると、フォルダ、設定、ログ、テキストに見出しが付く](../../images/views-group.webp)

`model.grouping`には、`.none`、`.kind`、`.modified`、`.size`があります。アイコン、リスト、ギャラリーで使えます。カラムは分けません。独自の種類を足すには、[アイコンと種類](icons-and-kinds.md)をご覧ください。

## 絞り込み

![検索欄に「task」と入力すると、2つのファイルが残る](../../images/views-search.webp)

検索欄は、開いているフォルダの名前を絞り込みます。サブフォルダの中は探しません。別のフォルダを開くと、入力は消えます。コードからは`model.filter`を設定します。`model.isFiltering = true`で検索欄が開きます。

## 選択を取得する

![ブラウザの下の行に項目の数が出て、選ぶと選択した数と大きさに変わる](../../images/views-selection.webp)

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

`selection`に入っているのは、パスではなく、開いているフォルダの中の名前です。`model.relative(name)`で、ルートからのパスになります。`items`にはフォルダの中身がすべて入っていて、表示していない隠しファイルも含みます。

## 自作の操作部品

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

モデルは`@Observable`なので、`@Bindable`でバインディングを作れます。ツールバーのボタンも一緒に変わります。

## 良い例と悪い例

### モデルは1つにする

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

この選択欄が変えているのは、どこにも表示されていないモデルです。両方に同じモデルを渡してください。
