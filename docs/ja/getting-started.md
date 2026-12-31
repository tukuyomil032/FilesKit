# はじめ方

FilesKitを追加し、ウィンドウにフォルダを表示します。

[目次](README.md) · [English](../getting-started.md)

## 必要なもの

- Xcode 26以降
- macOS 15以降向けのアプリ

macOS 26では、ツールバーがLiquid Glassになります。macOS 15では、同じコードがマテリアルを描きます。

## パッケージを追加する

Xcodeで「**File → Add Package Dependencies…**」を選び、次のURLを入力します。

```text
https://github.com/tukuyomil032/FilesKit.git
```

`Package.swift`に書く場合は、次のようにします。

```swift
dependencies: [
    .package(url: "https://github.com/tukuyomil032/FilesKit.git", .upToNextMinor(from: "0.1.3"))
],
targets: [
    .executableTarget(
        name: "MyApp",
        dependencies: [.product(name: "FilesKit", package: "FilesKit")])
]
```

アプリを作るパッケージには、`platforms: [.macOS(.v15)]`も必要です。

最初のビルドでは、FilesKitがガラスの描画に使う[GlassKit](https://github.com/tukuyomil032/GlassKit)もダウンロードされます。

## フォルダを表示する

![リスト表示のフォルダ。ポインターがPhotosフォルダを開き、写真を選ぶ](../images/start-view.webp)

<!-- snippet: start-view -->
```swift
struct FolderView: View {
    let folder: URL
    @State private var model: FilesModel?

    var body: some View {
        Group {
            if let model {
                FilesBrowser(model: model)
            } else {
                ContentUnavailableView("Cannot Open the Folder", systemImage: "folder.badge.questionmark")
            }
        }
        .onAppear(perform: open)
    }

    private func open() {
        guard model == nil, let files = try? LocalFileSystem(root: folder) else { return }
        model = FilesModel(
            provider: files,
            configuration: FilesConfiguration(rootID: "documents", rootTitle: { folder.lastPathComponent }))
    }
}
```

それぞれの役割は次のとおりです。

1. `LocalFileSystem`は、1つのフォルダを読み書きします。フォルダがないときや、読む権限がないときは失敗します。
2. `FilesConfiguration`は、フォルダについての設定です。`rootID`は設定を保存するときの名前なので、あとから変えないでください。`rootTitle`は、パスバーに出る名前です。
3. `FilesModel`は、開いているフォルダ、選択、取り消しの履歴を持ちます。`@State`に入れると、ビューがある間ずっと残ります。
4. `FilesBrowser`は、ツールバー、ファイル、パスバーをすべて描きます。

## メニューを追加する

<!-- snippet: start-app -->
```swift
struct FolderApp: App {
    var body: some Scene {
        WindowGroup {
            FolderView(folder: .documentsDirectory)
                .frame(minWidth: 640, minHeight: 400)
        }
        .commands { FilesCommands() }
    }
}
```

`FilesCommands`は、「表示」と「移動」のメニューとショートカットを足します。ブラウザはウィンドウのツールバーにボタンを置くので、ツールバーは空けておいてください。

このアプリは「書類」フォルダを読みます。サンドボックスのアプリでは、先にフォルダを選んでもらう必要があります。[サンドボックスで使う](guides/embedding.md#サンドボックスで使う)をご覧ください。

## 次に読むもの

- 自分のボタンを足すなら、[ツールバーとメニュー](guides/toolbar-and-menus.md)
- ファイルをアプリの中で開くなら、[ファイルを開く](guides/opening-files.md)
- 公開する前に、[良い例と悪い例](good-and-bad.md)
