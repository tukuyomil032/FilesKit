# ファイルの取得元

ブラウザは、取得元が返したものをそのまま表示します。フォルダ、アーカイブ、サーバー、メモリ上の辞書など、何でもかまいません。

[APIリファレンス（英語）](../../api/file-sources.md) · [English](../../guides/file-sources.md)

## できること

ブラウザで使える機能は、型が準拠しているプロトコルで決まります。使えないものは淡色になります。

| 取得元 | 使える機能 |
| --- | --- |
| `FileSystemProvider` | 表示、絞り込み、グループ分け、よく使うフォルダ、情報を見る |
| さらに`localURL`がURLを返す | ほかのアプリで開く、クイックルック、サムネイル、コピー、共有、Finder |
| `WritableFileSystem` | 新規作成、名前の変更、複製、移動、取り込み、ペースト |
| さらに`localURL`がURLを返す | ゴミ箱、取り消し |
| `ArchivingFileSystem` | zipの圧縮と展開 |

`LocalFileSystem`は、1つのフォルダについてこれを全部備えています。プロトコルに準拠するのは、すべてのメソッドが動くときだけにしてください。いつもエラーを投げるメソッドがあると、必ず失敗するボタンが残ります。

## 読み取り専用

![名前の変更、移動、削除のボタンが淡色になったフォルダ](../../images/sources-readonly.webp)

<!-- snippet: sources-readonly -->
```swift
struct ReadOnlyDirectory: FileSystemProvider {
    let local: LocalFileSystem

    func list(_ folder: String) async throws -> [FileEntry] {
        try await local.list(folder)
    }

    func folderSize(_ folder: String) async throws -> FolderSize {
        try await local.folderSize(folder)
    }

    func localURL(_ path: String) throws -> URL? {
        try local.localURL(path)
    }
}
```

`LocalFileSystem`を包み、読み込み用の3つのメソッドだけを渡しています。実際のファイルがあるので、クイックルック、コピー、Finderは使えます。

## メモリ上のファイル

![メモリ上にしかない3つのファイル](../../images/sources-memory.webp)

<!-- snippet: sources-memory -->
```swift
struct MemoryCatalog: FileSystemProvider {
    let files: [String: String]

    func list(_ folder: String) async throws -> [FileEntry] {
        guard folder.isEmpty else { throw FilesError(.notFound) }
        return files.map { name, text in
            FileEntry(name: name, isDirectory: false, size: UInt64(text.utf8.count), modified: .now)
        }
    }

    func folderSize(_ folder: String) async throws -> FolderSize {
        guard folder.isEmpty else { throw FilesError(.notFound) }
        let bytes = files.values.reduce(UInt64(0)) { $0 + UInt64($1.utf8.count) }
        return FolderSize(bytes: bytes, complete: true)
    }

    func localURL(_ path: String) throws -> URL? { nil }
}
```

- パスはルートからの相対パスです。名前を`/`で区切り、先頭には付けません。ルートは空文字列です。
- `list`は、隠しファイルも含めて、1つのフォルダの中身をすべて返します。順番は自由です。
- 理由を伝えたいときは、`FilesError(.notFound)`などを投げます。FilesKitが利用者の言語で表示します。ほかのエラーは`localizedDescription`を表示します。
- このようなファイルを開けるアプリはないので、[`onOpenFile`](opening-files.md)を設定してください。

メソッドは`async`なので、サーバーでも同じ書き方になります。`folderSize`を途中で打ち切ったときは、`complete: false`を返します。

## 書き込みとzipに対応する

<!-- snippet: sources-archive -->
```swift
struct WritableZipProvider: ArchivingFileSystem {
    let storage: LocalFileSystem

    func list(_ folder: String) async throws -> [FileEntry] { try await storage.list(folder) }
    func folderSize(_ folder: String) async throws -> FolderSize { try await storage.folderSize(folder) }
    func localURL(_ path: String) throws -> URL? { try storage.localURL(path) }

    func create(_ name: String, in folder: String, isDirectory: Bool) async throws {
        try await storage.create(name, in: folder, isDirectory: isDirectory)
    }

    func rename(_ path: String, to name: String) async throws { try await storage.rename(path, to: name) }
    func move(_ paths: [String], to folder: String) async throws { try await storage.move(paths, to: folder) }
    func duplicate(_ names: [String], in folder: String) async throws -> [String] {
        try await storage.duplicate(names, in: folder)
    }

    func delete(_ paths: [String]) async throws { try await storage.delete(paths) }
    func importItems(_ sources: [URL], to folder: String) async throws {
        try await storage.importItems(sources, to: folder)
    }

    func compress(_ names: [String], in folder: String) async throws -> String {
        try await storage.compress(names, in: folder)
    }

    func extract(_ path: String) async throws -> String { try await storage.extract(path) }
}
```

この例は、すべてをそのまま渡します。変更を記録したり、別の場所へも送ったりするときの出発点になります。自作するときは、次の決まりを守ってください。

- すでにある項目を上書きしない。`FilesError(.alreadyExists)`を投げます。
- `duplicate`、`compress`、`extract`は、空いている名前を選んで返します。
- `delete`は完全に消します。ブラウザが呼ぶのは、自分の後始末のときだけです。実際のファイルがなければゴミ箱もないので、ブラウザに削除の機能は出ません。

## 良い例と悪い例

### ファイルがなければnilを返す

<!-- snippet: sources-bad -->
```swift
struct BrokenMemoryCatalog: FileSystemProvider {
    let files: [String: String]
    private var memory: MemoryCatalog { MemoryCatalog(files: files) }

    func list(_ folder: String) async throws -> [FileEntry] {
        try await memory.list(folder)
    }

    func folderSize(_ folder: String) async throws -> FolderSize {
        try await memory.folderSize(folder)
    }

    func localURL(_ path: String) throws -> URL? {
        URL(fileURLWithPath: path)
    }
}
```

FilesKitは、URLが返ってくれば、そこにファイルがあるものとして扱います。この例では、このMacの`/notes.txt`に対してFinder、クイックルック、コピーが使えるようになります。失敗するか、カタログと関係のないファイルが出てしまいます。
