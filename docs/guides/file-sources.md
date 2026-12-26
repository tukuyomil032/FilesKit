# File sources

A browser shows whatever its provider lists: a folder, an archive, a server, or a dictionary in memory.

[API reference](../api/file-sources.md) · [日本語](../ja/guides/file-sources.md)

## What people can do

The protocols your type conforms to decide what the browser offers. Everything else is dimmed.

| Your provider | Offers |
| --- | --- |
| `FileSystemProvider` | Browsing, filtering, grouping, favorites, Get Info |
| … and `localURL` returns a URL | Opening in other apps, Quick Look, thumbnails, copying, sharing, Finder |
| `WritableFileSystem` | New, rename, duplicate, move, import and paste |
| … and `localURL` returns a URL | The Trash and undo |
| `ArchivingFileSystem` | Zip and unzip |

`LocalFileSystem` is all of these for one folder. Conform to a protocol only when every method works: a method that always throws leaves a button that always fails.

## Read-only

![A folder where the buttons for renaming, moving and deleting are dimmed](../images/sources-readonly.webp)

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

It wraps `LocalFileSystem` and passes on only the three methods for reading. The files are real, so Quick Look, copying and Finder still work.

## In memory

![Three files that exist only in memory](../images/sources-memory.webp)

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

- Paths are relative to the root, with `/` between names and none at the start. The root is the empty string.
- `list` returns everything in one folder, hidden files too. The order does not matter.
- Throw `FilesError(.notFound)` and the like when the reason helps people. FilesKit shows it in their language. Other errors show their `localizedDescription`.
- Set [`onOpenFile`](opening-files.md), because there is no app to open such a file with.

A server works the same way: the methods are `async`. Return `complete: false` from `folderSize` when you stopped counting early.

## Writable, with zip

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

This one passes everything on, and is a place to start when you want to log changes or send them somewhere as well. The rules for your own:

- Never replace an existing entry. Throw `FilesError(.alreadyExists)`.
- `duplicate`, `compress` and `extract` choose a free name and return it.
- `delete` is permanent. The browser asks for it only to clean up after itself. Without local files there is no Trash, and the browser offers no way to delete.

## Good and bad

### Return nil when there is no file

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

FilesKit takes any URL as a promise that the file is there. It now offers Finder, Quick Look and copying for `/notes.txt` on this Mac. They fail, or show a file that has nothing to do with the catalog.
