# FilesKit

![Swift 6.0](https://img.shields.io/badge/Swift-6.0-F05138?logo=swift&logoColor=white) ![macOS 15+](https://img.shields.io/badge/macOS-15%2B-000000?logo=apple&logoColor=white) [![License: MIT](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

**macOS 15以降のSwiftUIアプリ向けの、Finderのようなファイルブラウザ。**

https://github.com/user-attachments/assets/f7167f79-6555-4d33-baa8-a73e6ad51525

[English](README.md) · [日本語](README.ja.md)

FilesKitは、アプリのウィンドウにファイルブラウザを追加するSwift Packageです。フォルダか独自のファイルの取得元を渡すと、表示、ツールバー、メニュー、ファイル操作がまとめて使えます。

## できること

- アイコン、リスト、カラム、ギャラリーの4つの表示（フォルダごとに記憶）
- ドラッグで並べ替えられるLiquid Glassのツールバー、検索、よく使うフォルダ
- 新規作成、名前の変更、複製、移動、読み込み、コピーとペースト、ZIPの圧縮と展開、ゴミ箱、取り消す
- 情報を見る、クイックルック、サムネイル、共有、このアプリケーションで開く
- 種類、日付、サイズでのグループ分け、パスバー、ドラッグ＆ドロップ
- ファイル名やフォルダ名に合わせたカラーアイコン、またはSF Symbols
- 英語と日本語

## 追加方法

Xcodeで **File → Add Package Dependencies…** を開き、`https://github.com/tukuyomil032/FilesKit.git` を入力します。または、`Package.swift` に追加します。

```swift
dependencies: [
    .package(url: "https://github.com/tukuyomil032/FilesKit.git", .upToNextMinor(from: "0.1.1")),
],
targets: [
    .target(
        name: "MyApp",
        dependencies: [.product(name: "FilesKit", package: "FilesKit")]
    ),
]
```

一緒に入るパッケージは[GlassKit](https://github.com/tukuyomil032/GlassKit)だけです。

## 使い方

```swift
import FilesKit
import SwiftUI

@main
struct MyApp: App {
    @State private var model: FilesModel?

    var body: some Scene {
        WindowGroup {
            Group {
                if let model { FilesBrowser(model: model) }
            }
            .task {
                guard model == nil, let folder = try? LocalFileSystem(root: .documentsDirectory) else { return }
                model = FilesModel(
                    provider: folder,
                    configuration: FilesConfiguration(rootID: "documents", rootTitle: { "Documents" }))
            }
        }
        .commands { FilesCommands() }
    }
}
```

モデルは、フォルダ、選択、取り消しの履歴を持っています。ウィンドウを表示している間は同じものを使ってください。`rootID` は保存した設定でフォルダを区別するための名前なので、起動のたびに変えないでください。

サンドボックス化したアプリでは、先に「開く」パネルなどでフォルダへのアクセス許可を得る必要があります。

## アプリから追加する

```swift
FilesBrowser(model: model)
    // 「情報を見る」と横の情報欄に出す行
    .filesFacts { entry, path in [FilesFact(title: "Owner", value: await owner(of: path))] }
    // ツールバーの編集に出るボタンと、右クリックメニューの項目
    .filesActions([
        FilesAction(id: "check", title: "Check", symbol: "checkmark.seal") { entries in check(entries) }
    ])
    // ツールバーの»メニューの項目
    .filesOverflowMenu { Button("Sync Now") { sync() } }
```

言語、独自のアイコン（`icons`）、グループ分けの種類（`extraKinds`）、ファイルを開く処理（`onOpenFile`）、設定の保存先（`preferences`）は `FilesConfiguration` で指定します。メッセージや確認をアプリの見た目で出すには `model.feedback` を設定します。設定しない場合は、標準のアラートと短い通知を使います。

## 別の場所のファイルを表示する

`FileSystemProvider` に準拠した型を渡すと、どこにあるファイルでも表示できます。準拠するプロトコルによって使える操作が決まり、使えない操作は選べなくなります。

| プロトコル | できること |
| --- | --- |
| `FileSystemProvider` | 一覧の表示。`localURL` がURLを返す場合は、開く、クイックルック、コピー、共有、Finderで表示 |
| `WritableFileSystem` | 新規作成、名前の変更、複製、移動、読み込み、ペースト。`localURL` がある場合は、ゴミ箱と取り消す |
| `ArchivingFileSystem` | ZIPの圧縮と展開 |

`LocalFileSystem` は3つすべてに準拠しています。ルートのフォルダの外に出るパスや、シンボリックリンクを通るパスは拒否します。

## キーボードショートカット

ブラウザを表示している間、FilesKitは次のキーを使います。アプリのメニューでは別のキーを割り当ててください。

⌘1〜⌘4 表示の切り替え · ⌘F 検索 · ⌘[ ⌘] ⌘↑ 戻る、進む、上の階層 · ⌘I 情報を見る · ⌘Y クイックルック · ⌘D 複製 · ⌘⌫ ゴミ箱 · ⌘R 最新にする · ⌥⌘C パスをコピー · ⌥⌘V ここに移動 · ⌃⌘N 選択項目から新規フォルダ · ⇧⌘. 隠しファイル

## ドキュメント

すべての例に画像を付けたガイド、APIリファレンス、間違えやすいところ、AIエージェント向けの規則を[`docs/ja/`](docs/ja/README.md)にまとめています。[はじめ方](docs/ja/getting-started.md)から読んでください。

## 動作環境

- macOS 15以降。Liquid Glassの見た目にはmacOS 26が必要で、macOS 15ではマテリアルの見た目になります。
- ビルドにはXcode 26以降が必要です。GlassKitがmacOS 26 SDKを使うためです。

## 制限

- フォルダの変化は監視しません。ほかのアプリによる変更は、⌘Rを押すか、フォルダを開き直すと表示されます。
- 検索は、今のフォルダの項目を名前で絞り込みます。サブフォルダの中は探しません。

## Playground

`./run.sh` を実行すると、macOS用のPlaygroundをビルドして開きます。一時的な見本フォルダ、読み取り専用のフォルダ、メモリ上のファイル、ツールバーの編集、上で説明した追加の例、アイコンを、英語と日本語で確認できます。[`Playground/`](Playground)にある別のパッケージなので、アプリには含まれません。

## ライセンス

MIT Licenseです。[LICENSE](LICENSE)を参照してください。アイコンにはMaterial Icon Theme（MIT）とMaterial Design Icons（Apache 2.0）を使っています。FilesKitを組み込んだアプリを配布するときは、[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)の表示も含めてください。
