// SPDX-License-Identifier: MIT

import FilesKit
import Foundation
import Testing

@testable import FilesKitPlayground

@Suite("MemoryFileSystem")
struct MemoryFileSystemTests {
    private let files = MemoryFileSystem(files: ["a.txt": "12345", "docs/guide.md": "123", "docs/old/b.md": "1"])

    private func names(_ folder: String = "") async throws -> [String] {
        try await files.list(folder).map(\.name).sorted()
    }

    @Test func foldersComeFromThePaths() async throws {
        let root = try await files.list("")
        #expect(root.first { $0.name == "docs" }?.childCount == 2)
        #expect(root.first { $0.name == "a.txt" }?.size == 5)
        #expect(try await files.folderSize("docs").bytes == 4)
        #expect(try await files.folderSize("").bytes == 9)
        #expect(try files.localURL("a.txt") == nil)
        await #expect(throws: FilesError(.notFound)) { try await files.list("a.txt") }
    }

    @Test func createdAndRenamedNamesMustBeFree() async throws {
        try await files.create("new", in: "docs", isDirectory: true)
        #expect(try await names("docs") == ["guide.md", "new", "old"])
        await #expect(throws: FilesError(.alreadyExists)) {
            try await files.create("a.txt", in: "", isDirectory: false)
        }
        await #expect(throws: FilesError(.invalidName)) { try await files.create("a/b", in: "", isDirectory: false) }
        await #expect(throws: FilesError(.alreadyExists)) { try await files.rename("a.txt", to: "docs") }
        try await files.rename("docs", to: "manual")
        #expect(try await names("manual/old") == ["b.md"])
        #expect(try await names() == ["a.txt", "manual"])
    }

    @Test func aFolderCannotMoveIntoItself() async throws {
        await #expect(throws: FilesError(.invalidSource)) { try await files.move(["docs"], to: "docs/old") }
        try await files.move(["a.txt"], to: "docs/old")
        #expect(try await names("docs/old") == ["a.txt", "b.md"])
        #expect(try await names() == ["docs"])
    }

    @Test func aFailedMoveMovesNothing() async throws {
        try await files.create("guide.md", in: "", isDirectory: false)
        await #expect(throws: FilesError(.alreadyExists)) {
            try await files.move(["a.txt", "guide.md"], to: "docs")
        }
        #expect(try await names() == ["a.txt", "docs", "guide.md"])
    }

    @Test func copiesHaveNewNamesAndKeepTheirContents() async throws {
        #expect(try await files.duplicate(["docs"], in: "") == ["docs copy"])
        #expect(try await files.duplicate(["docs"], in: "") == ["docs copy 2"])
        #expect(await files.contents(of: "docs copy/old/b.md") == Data("1".utf8))
        await files.delete(["docs"])
        #expect(try await names() == ["a.txt", "docs copy", "docs copy 2"])
    }

    @Test func foldersOnDiskAreReadWhole() async throws {
        let source = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "../../../.build/test-data/import-\(UUID().uuidString)").standardizedFileURL
        try SampleFolder.make(at: source)
        try await files.importItems([source], to: "docs")
        #expect(
            await files.contents(of: "docs/\(source.lastPathComponent)/Sources/Views/HourlyChart.swift")
                == Data("import Charts\n".utf8))
        await #expect(throws: FilesError(.alreadyExists)) { try await files.importItems([source], to: "docs") }
    }
}
