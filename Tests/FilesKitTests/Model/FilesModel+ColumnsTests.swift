// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import FilesKit

@Suite("FilesModel columns", .serialized)
@MainActor
struct FilesModelColumnsTests {
    private func model(root: URL) throws -> FilesModel {
        FilesModel(
            provider: try LocalFileSystem(root: root),
            configuration: FilesConfiguration(
                rootID: "columns", rootTitle: { "" }, preferences: FilesPreferences(defaults: TestDefaults.make())))
    }

    private func entry(_ name: String, directory: Bool = false) -> FileEntry {
        FileEntry(name: name, isDirectory: directory, size: 0, modified: .now)
    }

    private func open() async throws -> (FilesModel, [String]) {
        let root = try TestDirectory.make("columns")
        let relative = "work"
        let url = root.appendingPathComponent(relative)
        try FileManager.default.createDirectory(
            at: url.appendingPathComponent("inner/deeper"), withIntermediateDirectories: true)
        try TestDirectory.write("x\n", to: "file.txt", in: url)
        try TestDirectory.write("y\n", to: "inner/nested.txt", in: url)
        let model = try model(root: root)
        model.navigate(to: [relative])
        await model.reload()
        return (model, [relative])
    }

    @Test func choosingAFolderOpensItToTheRight() async throws {
        let (model, path) = try await open()
        model.chooseInColumn(entry("inner", directory: true), in: path, isCurrent: true)
        #expect(model.path == path + ["inner"])
    }

    @Test func choosingAFileInTheCurrentColumnSelectsIt() async throws {
        let (model, path) = try await open()
        model.chooseInColumn(entry("file.txt"), in: path, isCurrent: true)
        #expect(model.selection == ["file.txt"])
        #expect(model.path == path)
    }

    @Test func choosingAFileInAnEarlierColumnGoesBackToIt() async throws {
        let (model, path) = try await open()
        model.navigate(to: path + ["inner"])
        model.chooseInColumn(entry("file.txt"), in: path, isCurrent: false)
        #expect(model.path == path)
        #expect(model.selection == ["file.txt"])
        #expect(model.selectionAnchor == "file.txt")
    }

    @Test func leftGoesUpWithTheFolderJustLeftSelected() async throws {
        let (model, path) = try await open()
        model.navigate(to: path + ["inner"])
        #expect(model.columnLeft())
        #expect(model.path == path)
        #expect(model.selection == ["inner"])
    }

    @Test func leftAtTheRootDoesNothing() throws {
        let model = try model(root: TestDirectory.make("columns-root"))
        #expect(!model.columnLeft())
    }

    @Test func rightOpensTheOneSelectedFolder() async throws {
        let (model, path) = try await open()
        model.selection = ["inner"]
        #expect(model.columnRight())
        #expect(model.path == path + ["inner"])
    }

    @Test func rightOnAFileOrSeveralEntriesDoesNothing() async throws {
        let (model, path) = try await open()
        model.selection = ["file.txt"]
        #expect(!model.columnRight())
        model.selection = ["inner", "file.txt"]
        #expect(!model.columnRight())
        model.selection = []
        #expect(!model.columnRight())
        #expect(model.path == path)
    }

    @Test func thePreviewIsTheOneSelectedFile() async throws {
        let (model, _) = try await open()
        model.selection = ["file.txt"]
        #expect(model.columnPreviewRow?.name == "file.txt")
        model.selection = ["inner"]
        #expect(model.columnPreviewRow == nil)
        model.selection = ["file.txt", "inner"]
        #expect(model.columnPreviewRow == nil)
    }
}
