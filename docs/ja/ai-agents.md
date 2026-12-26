# AIエージェント向け

Claude CodeやCodexなど、コードを書くAIエージェント向けの規則とプロンプトです。規則を一度プロジェクトに貼っておけば、あとは短いプロンプトで済みます。

[目次](README.md) · [English](../ai-agents.md)

## 貼り付ける規則

`CLAUDE.md`や`AGENTS.md`など、エージェントが読むファイルに貼ります。

```markdown
## FilesKit

このアプリは、macOS 15以降のファイルブラウザにFilesKit（https://github.com/tukuyomil032/FilesKit）を使う。
部品を初めて使う前に https://github.com/tukuyomil032/FilesKit/blob/main/docs/ja/README.md を読み、
引数は docs/api で確かめる。引数の名前を推測しない。

- `FilesModel`は1つのフォルダに1つ。`@State`か、ビューより長く残るオブジェクトに持つ。`body`の中で作らない。
- `rootID`は決まった文字列にする。設定を保存するときの名前になる。
- モデルを入れ替えるときは、ブラウザに`.id(ObjectIdentifier(model))`を付ける。
- `filesActions`、`filesFacts`、`filesOverflowMenu`は、ほかのモディファイアより先に`FilesBrowser`へ直接付ける。
- アクションのidは変えない。`FilesAction.reservedIDs`にあるidは使わない。
- ファイルの変更は、取得元ではなく`FilesModel`（`rename`、`trash`、`move(_:to:)`）で行う。
- パスはルートからの相対パスで、`/`で区切り、先頭に`/`を付けない。ルートは空文字列。
- 実際のファイルがない取得元は、`localURL`で`nil`を返す。全部のメソッドが動くときだけ`WritableFileSystem`に準拠する。
- `FilesCommands()`は、ブラウザを表示するシーンに1回だけ付ける。ウィンドウのツールバーはブラウザのために空けておく。
- サンドボックスでは、security-scopedのアクセス権をモデルと同じ間だけ持ち続ける。
```

## どの部品を使うか

| 必要なもの | 部品 |
| --- | --- |
| ブラウザ全体 | `FilesBrowser`と`FilesModel` |
| このMacのフォルダ | `LocalFileSystem` |
| それ以外の場所にあるファイル | 自作の`FileSystemProvider` |
| 選んだファイルに使うボタン | `filesActions` |
| 「情報を見る」の行 | `filesFacts` |
| 選択が要らないコマンド | `filesOverflowMenu` |
| ファイルをアプリの中で開く | `FilesConfiguration`の`onOpenFile` |
| 自作のダイアログ | `FilesFeedback` |
| 自作の一覧に出すアイコン | `FileIconView` |

## プロンプトの例

`<>`の中は、自分のアプリに合わせて書き換えてください。

### アプリにファイルブラウザを入れる

```text
このアプリに、Swiftパッケージ https://github.com/tukuyomil032/FilesKit.git （0.1.0以降、次のマイナーバージョンの手前まで）を追加してください。
先に、そのリポジトリの docs/getting-started.md と docs/good-and-bad.md を読んでください。
<メインウィンドウ>に<プロジェクトのフォルダ>を表示し、メニューのコマンドも付けてください。
サンドボックスのアプリなら、docs/guides/embedding.md のとおりに、フォルダを選んでもらってアクセス権を持ち続けてください。
アプリをビルドし、今回の変更で出た警告をすべて直してください。
```

確かめること：ファイルが表示され、フォルダに入って戻ることができ、⌘1から⌘4で表示が変わる。

### ファイルをアプリのエディターで開く

```text
FilesKitのブラウザでファイルを開いたら、<エディターのビュー>で開くようにしてください。FilesKitの docs/guides/opening-files.md のとおりにしてください。
エディターで表示できないファイルは、既定のアプリで開いてください。フォルダの開き方は変えないでください。
```

確かめること：テキストと画像をダブルクリックすると、テキストはエディターで、画像は既定のアプリで開く。

### 選んだファイルに使うアクションを足す

```text
FilesKitのブラウザに、<アップロード>のアクションを足してください。FilesKitの docs/guides/toolbar-and-menus.md のとおりにしてください。
使えるのは<フォルダ以外のファイル>だけにし、結果はブラウザの通知で知らせてください。処理をする関数のテストも書いてください。
```

確かめること：ツールバーのカスタマイズと右クリックメニューにボタンがあり、フォルダを選んだときは使えない。

### サーバーのファイルを表示する

```text
<自分のAPIにあるファイル>を一覧にするFileSystemProviderを書いてください。先に、FilesKitの docs/guides/file-sources.md を読んでください。
読み取り専用なので、WritableFileSystemには準拠しないでください。localURLはnilを返し、「見つからない」はFilesError(.notFound)にしてください。
ルート、サブフォルダ、存在しないフォルダのテストを書いてください。
```

確かめること：新規作成、名前の変更、ゴミ箱が淡色になり、ファイルを開くと`onOpenFile`が呼ばれる。

### 自作のファイル一覧を置き換える

```text
<自作のファイル一覧のビュー>を、FilesBrowserに置き換えてください。先に、FilesKitの docs/README.md を使って、
今のビューでできることと、それに当たるFilesKitの部品を一覧にしてください。足りないものは、何かを変える前に教えてください。
```

確かめること：アプリを動かし、その一覧を1つずつ試す。

### 見直してもらう

```text
このアプリでのFilesKitの使い方を、FilesKitの docs/good-and-bad.md と見比べてください。表の行ごとに、守れているかどうかを、
ファイル名と行番号を付けて答えてください。まだ何も変えないでください。
```
