// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

// docs:begin sources-readonly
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
// docs:end sources-readonly

// docs:begin sources-memory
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
// docs:end sources-memory

// docs:begin sources-archive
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
// docs:end sources-archive

// docs:begin sources-bad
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
// docs:end sources-bad

extension Example {
    static let fileSources: [Example] = [
        Example("sources-readonly") { folder in
            let model = FilesModel(
                provider: ReadOnlyDirectory(local: try LocalFileSystem(root: folder)),
                configuration: FilesConfiguration(rootID: "read-only", rootTitle: { "Read Only" }))
            model.selection = ["README.md"]
            return FilesBrowser(model: model)
        },
        Example("sources-memory") { _ in
            FilesBrowser(
                model: FilesModel(
                    provider: MemoryCatalog(files: [
                        "Welcome.md": "# Welcome", "Colors.json": "{}", "Ideas.txt": "Walk the coast",
                    ]),
                    configuration: FilesConfiguration(rootID: "memory", rootTitle: { "In Memory" })))
        },
    ]
}
