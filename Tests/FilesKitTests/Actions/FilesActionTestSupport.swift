// SPDX-License-Identifier: MIT

import AppKit
import Foundation

@testable import FilesKit

@MainActor
enum FilesActionTestSupport {
    struct Workspace {
        let model: FilesModel
        let feedback: RecordingFilesFeedback
        let path: [String]
        let url: URL
    }

    static func openWorkspace(_ name: String) async throws -> Workspace {
        let root = try TestDirectory.make("files-actions-root-\(name)")
        let relative = "workspace-\(UUID().uuidString)"
        let url = root.appendingPathComponent(relative, isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: false)
        let model = try makeModel(provider: LocalFileSystem(root: root), rootID: name)
        let feedback = RecordingFilesFeedback()
        model.feedback = feedback
        model.navigate(to: [relative])
        await model.reload()
        return Workspace(model: model, feedback: feedback, path: [relative], url: url)
    }

    static func makeModel(
        provider: any FileSystemProvider,
        rootID: String = UUID().uuidString,
        language: @escaping () -> String = { "en" }
    ) throws -> FilesModel {
        let configuration = FilesConfiguration(
            rootID: rootID,
            rootTitle: { "Test Folder" },
            preferences: FilesPreferences(defaults: TestDefaults.make()),
            language: language)
        return FilesModel(provider: provider, configuration: configuration)
    }
}

enum TestPasteboard {
    static let isAvailable: Bool = {
        let pasteboard = NSPasteboard(name: .init(rawValue: "fileskit-tests-\(UUID().uuidString)"))
        defer {
            pasteboard.clearContents()
            pasteboard.releaseGlobally()
        }

        let text = "fileskit-pasteboard-\(UUID().uuidString)"
        let writesString = pasteboard.setString(text, forType: .string)
        let readsString = pasteboard.string(forType: .string) == text

        pasteboard.clearContents()
        let url = URL(fileURLWithPath: "/private/tmp/fileskit-pasteboard-capability")
        let writesFileURL = pasteboard.writeObjects([url as NSURL])
        let fileURLs =
            pasteboard.readObjects(
                forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [NSURL] ?? []
        let readsFileURL = fileURLs.contains { ($0 as URL).standardizedFileURL == url.standardizedFileURL }

        return writesString && readsString && writesFileURL && readsFileURL
    }()
}

struct ReadOnlyProvider: FileSystemProvider {
    let fileSystem: LocalFileSystem

    func list(_ folder: String) async throws -> [FileEntry] {
        try await fileSystem.list(folder)
    }

    func folderSize(_ folder: String) async throws -> FolderSize {
        try await fileSystem.folderSize(folder)
    }

    func localURL(_ path: String) throws -> URL? {
        try fileSystem.localURL(path)
    }
}

struct NoLocalArchivingProvider: ArchivingFileSystem {
    let fileSystem: LocalFileSystem
    /// Runs before each move with the target folder; may throw to fail the move.
    var beforeMove: (@Sendable (String) async throws -> Void)?

    func list(_ folder: String) async throws -> [FileEntry] {
        try await fileSystem.list(folder)
    }

    func folderSize(_ folder: String) async throws -> FolderSize {
        try await fileSystem.folderSize(folder)
    }

    func localURL(_ path: String) throws -> URL? {
        nil
    }

    func create(_ name: String, in folder: String, isDirectory: Bool) async throws {
        try await fileSystem.create(name, in: folder, isDirectory: isDirectory)
    }

    func rename(_ path: String, to name: String) async throws {
        try await fileSystem.rename(path, to: name)
    }

    func move(_ paths: [String], to folder: String) async throws {
        try await beforeMove?(folder)
        try await fileSystem.move(paths, to: folder)
    }

    func duplicate(_ names: [String], in folder: String) async throws -> [String] {
        try await fileSystem.duplicate(names, in: folder)
    }

    func delete(_ paths: [String]) async throws {
        try await fileSystem.delete(paths)
    }

    func importItems(_ sources: [URL], to folder: String) async throws {
        try await fileSystem.importItems(sources, to: folder)
    }

    func compress(_ names: [String], in folder: String) async throws -> String {
        try await fileSystem.compress(names, in: folder)
    }

    func extract(_ path: String) async throws -> String {
        try await fileSystem.extract(path)
    }
}
