# FilesKitのドキュメント

[English](../README.md)

載せているコードは、すべてビルドして確かめています。画像は、そのコードを実際に動かして撮ったものです。

## はじめに

- [はじめ方](getting-started.md)：パッケージを追加し、フォルダを表示する
- [良い例と悪い例](good-and-bad.md)：間違えやすいところのまとめ
- [AIエージェント向け](ai-agents.md)：プロジェクトに貼る規則と、プロンプトの例

## ガイド

| やりたいこと | ガイド |
| --- | --- |
| ウィンドウに組み込む、フォルダを切り替える、サンドボックスで使う | [組み込み](guides/embedding.md) |
| 表示の変更、グループ分け、絞り込み、選択の取得 | [表示と移動](guides/views.md) |
| ボタン、メニュー項目、「情報を見る」の行を足す | [ツールバーとメニュー](guides/toolbar-and-menus.md) |
| ファイルを自分のエディターで開く | [ファイルを開く](guides/opening-files.md) |
| 独自のアイコンと種類を使う | [アイコンと種類](guides/icons-and-kinds.md) |
| 通知と質問を自分の見た目で出す | [通知と確認](guides/feedback.md) |
| 設定画面を作る、言語を変える | [設定と言語](guides/preferences.md) |
| このMacのフォルダにないファイルを表示する | [ファイルの取得元](guides/file-sources.md) |
| コードからファイルを操作する、取り消す | [ファイル操作](guides/operations.md) |
| メニューを足す、キーの一覧を見る | [メニューとショートカット](guides/shortcuts.md) |

## 詳しい資料

- [APIリファレンス（英語）](../api/README.md)：公開している型とメソッドの一覧
- [仕組み](how-it-works.md)：使えるボタンの決まり方、パスをフォルダの中に収める方法、取り消しの記録

自分で触って試すには、このリポジトリで`./run.sh`を実行します。Playgroundが開きます。

ガラスのボタンには[GlassKit](https://github.com/tukuyomil032/GlassKit)を使っています。詳しくは[GlassKitのドキュメント](https://github.com/tukuyomil032/GlassKit/blob/main/docs/ja/README.md)をご覧ください。
