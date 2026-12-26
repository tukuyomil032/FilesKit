// SPDX-License-Identifier: MIT

import Foundation

@testable import FilesKit

/// Models over a new empty folder, with settings kept in memory.
@MainActor
enum TestModel {
    static func make(_ folder: String = "model") throws -> (model: FilesModel, root: URL) {
        let root = try TestDirectory.make(folder)
        return (try over(LocalFileSystem(root: root)), root)
    }

    static func over(_ provider: any FileSystemProvider, language: String = "en") -> FilesModel {
        FilesModel(
            provider: provider,
            configuration: FilesConfiguration(
                rootID: "test", rootTitle: { "Lobby" }, preferences: FilesPreferences(defaults: TestDefaults.make()),
                language: { language }))
    }

    static func strings(_ language: String = "en") -> FilesStrings {
        FilesStrings(language: { language }, rootName: nil)
    }

    nonisolated static func row(_ name: String, directory: Bool = false, size: UInt64 = 0) -> FileEntry {
        FileEntry(name: name, isDirectory: directory, size: size, modified: Date(timeIntervalSince1970: 1_700_000_000))
    }
}

/// Only lists: nothing can be changed, and the entries are not files on this Mac.
struct ListingOnlyProvider: FileSystemProvider {
    var entries: [FileEntry] = []

    func list(_ path: String) async throws -> [FileEntry] { entries }
    func localURL(_ path: String) throws -> URL? { nil }
    func folderSize(_ path: String) async throws -> FolderSize { FolderSize(bytes: 0, complete: true) }
}
