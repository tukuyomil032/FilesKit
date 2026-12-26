// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import FilesKit

@Suite("Files action provider capabilities", .serialized)
@MainActor
struct FilesActionCapabilitiesTests {
    @Test func readOnlyProvidersDoNotRunChangingActions() async throws {
        let workspace = try TestDirectory.make("files-actions-read-only")
        let existing = try TestDirectory.write("keep", to: "before.txt", in: workspace)
        let destination = workspace.appendingPathComponent("destination", isDirectory: true)
        try FileManager.default.createDirectory(at: destination, withIntermediateDirectories: false)
        let externalRoot = try TestDirectory.make("files-actions-read-only-import")
        let external = try TestDirectory.write("external", to: "outside.txt", in: externalRoot)
        let provider = ReadOnlyProvider(fileSystem: try LocalFileSystem(root: workspace))
        let model = try FilesActionTestSupport.makeModel(provider: provider)
        let feedback = RecordingFilesFeedback()
        model.feedback = feedback
        await model.reload()

        #expect(!model.canWrite)
        #expect(!model.canArchive)
        #expect(model.hasLocalFiles)

        await model.create(isDirectory: false)
        await model.rename("before.txt")
        await model.duplicate(["before.txt"])
        await model.move(["before.txt"], to: ["destination"])
        await model.drop(["before.txt"], onto: "destination")
        await model.trash(["before.txt"])
        await model.compress(["before.txt"])
        await model.extract(["before.txt"])
        await model.importFiles([external])
        await model.newFolderWithSelection(["before.txt"])

        #expect(try String(contentsOf: existing, encoding: .utf8) == "keep")
        #expect(try FileManager.default.contentsOfDirectory(atPath: destination.path).isEmpty)
        #expect(model.selection.isEmpty)
        #expect(model.activity == nil)
        #expect(!model.undoManager.canUndo)
        #expect(feedback.prompts.isEmpty)
        #expect(feedback.confirmations.isEmpty)
        #expect(feedback.errors.isEmpty)
    }

    @Test func providerWithoutLocalURLsKeepsProviderActionsAndSkipsUndo() async throws {
        let workspace = try TestDirectory.make("files-actions-no-local")
        let existing = try TestDirectory.write("before", to: "before.txt", in: workspace)
        try FileManager.default.createDirectory(
            at: workspace.appendingPathComponent("destination", isDirectory: true), withIntermediateDirectories: false)
        let externalRoot = try TestDirectory.make("files-actions-no-local-import")
        let external = try TestDirectory.write("external", to: "outside.txt", in: externalRoot)
        let provider = NoLocalArchivingProvider(fileSystem: try LocalFileSystem(root: workspace))
        let model = try FilesActionTestSupport.makeModel(provider: provider)
        let feedback = RecordingFilesFeedback()
        model.feedback = feedback
        await model.reload()

        #expect(model.canWrite)
        #expect(model.canArchive)
        #expect(!model.hasLocalFiles)
        #expect(model.fileURLs(["before.txt"]).isEmpty)
        #expect(model.openWithApps(for: "before.txt").isEmpty)

        feedback.promptResponse = "created.txt"
        await model.create(isDirectory: false)
        feedback.promptResponse = "renamed.txt"
        await model.rename("before.txt")
        await model.move(["renamed.txt"], to: ["destination"])
        await model.duplicate(["created.txt"])
        let duplicate = model.selection.first
        #expect(duplicate != nil)
        #expect(
            duplicate.map {
                FileManager.default.fileExists(atPath: workspace.appendingPathComponent($0).path)
            } == true)
        await model.compress(["created.txt"])
        #expect(model.selection.first?.hasSuffix(".zip") == true)
        await model.importFiles([external])

        await model.reload()
        model.open("created.txt")
        model.showInFinder("created.txt")

        #expect(!FileManager.default.fileExists(atPath: existing.path))
        #expect(
            FileManager.default.fileExists(
                atPath: workspace.appendingPathComponent("destination/renamed.txt").path))
        #expect(FileManager.default.fileExists(atPath: workspace.appendingPathComponent("created.txt").path))
        #expect(FileManager.default.fileExists(atPath: workspace.appendingPathComponent("outside.txt").path))
        #expect(!model.undoManager.canUndo)

        feedback.confirmationResponse = true
        await model.trash(["created.txt"])
        #expect(FileManager.default.fileExists(atPath: workspace.appendingPathComponent("created.txt").path))
        #expect(feedback.confirmations.isEmpty)
    }

    @Test func aNewFolderNothingMovedIntoIsRemovedWithoutLocalURLs() async throws {
        let (model, feedback) = try await openWithoutLocalFiles("files-actions-no-local-folder")

        await model.newFolderWithSelection(["missing.txt"])

        #expect(model.items.isEmpty)
        #expect(model.selection.isEmpty)
        #expect(feedback.errors.last?.title == model.strings("files.toast.moveFailed"))
        #expect(!model.undoManager.canUndo)
    }

    @Test func aNewFolderThatGotSomethingInItIsKeptWithoutLocalURLs() async throws {
        let (model, feedback) = try await openWithoutLocalFiles("files-actions-no-local-kept") { files, folder in
            try await files.create("arrived.txt", in: folder, isDirectory: false)
            throw FilesError(.failed, message: "The move failed")
        }

        await model.newFolderWithSelection(["missing.txt"])

        let folderName = model.strings("native.files.newFolderWithItems")
        #expect(model.items.map(\.name) == [folderName])
        #expect(model.selection == [folderName])
        #expect(try await model.provider.list(folderName).map(\.name) == ["arrived.txt"])
        #expect(feedback.errors.last?.title == model.strings("files.toast.moveFailed"))
    }

    private func openWithoutLocalFiles(
        _ name: String, beforeMove: (@Sendable (LocalFileSystem, String) async throws -> Void)? = nil
    ) async throws -> (FilesModel, RecordingFilesFeedback) {
        let files = try LocalFileSystem(root: TestDirectory.make(name))
        var provider = NoLocalArchivingProvider(fileSystem: files)
        if let beforeMove { provider.beforeMove = { try await beforeMove(files, $0) } }
        let model = try FilesActionTestSupport.makeModel(provider: provider)
        let feedback = RecordingFilesFeedback()
        model.feedback = feedback
        await model.reload()
        return (model, feedback)
    }
}
