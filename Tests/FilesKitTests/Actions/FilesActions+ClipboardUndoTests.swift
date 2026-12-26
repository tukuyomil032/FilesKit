// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import FilesKit

@Suite("Files clipboard undo")
@MainActor
struct FilesActionsClipboardUndoTests {
    @Test func undoAndRedoMoveClipboardEntriesBetweenTheirLocations() throws {
        let root = try TestDirectory.make("clipboard-undo-move")
        let source = root.appendingPathComponent("source.txt")
        let destination = root.appendingPathComponent("destination/source.txt")
        try TestDirectory.write("payload", to: "source.txt", in: root)
        try FileManager.default.createDirectory(
            at: destination.deletingLastPathComponent(), withIntermediateDirectories: false)
        try FilesUndoOperations.moveEntry(source: source, destination: destination, root: root)
        let items: [ClipboardUndoItem] = [.move(source: source, destination: destination)]

        try ClipboardUndo.performUndo(items, rootURL: root)
        #expect(try String(contentsOf: source, encoding: .utf8) == "payload")
        #expect(!FileManager.default.fileExists(atPath: destination.path))

        try ClipboardUndo.performRedo(items, rootURL: root)
        #expect(!FileManager.default.fileExists(atPath: source.path))
        #expect(try String(contentsOf: destination, encoding: .utf8) == "payload")
    }

    @Test func undoPreflightKeepsEveryClipboardEntryInPlaceWhenOneMoveIsInvalid() throws {
        let root = try TestDirectory.make("clipboard-undo-preflight")
        let firstSource = root.appendingPathComponent("first.txt")
        let firstDestination = root.appendingPathComponent("destination/first.txt")
        try TestDirectory.write("first", to: "destination/first.txt", in: root)
        let missingSource = root.appendingPathComponent("missing.txt")
        let missingDestination = root.appendingPathComponent("destination/missing.txt")
        let items: [ClipboardUndoItem] = [
            .move(source: firstSource, destination: firstDestination),
            .move(source: missingSource, destination: missingDestination),
        ]

        #expect(throws: (any Error).self) {
            try ClipboardUndo.performUndo(items, rootURL: root)
        }
        #expect(try String(contentsOf: firstDestination, encoding: .utf8) == "first")
        #expect(!FileManager.default.fileExists(atPath: firstSource.path))
    }

    @Test func clipboardFolderUndoAndRedoRestoreTheFolderAndEntries() throws {
        let root = try TestDirectory.make("clipboard-undo-folder")
        let folder = root.appendingPathComponent("new folder", isDirectory: true)
        let source = root.appendingPathComponent("item.txt")
        let destination = folder.appendingPathComponent("item.txt")
        try TestDirectory.write("item", to: "new folder/item.txt", in: root)
        let entries = [(source: source, destination: destination)]

        try ClipboardUndo.undoFolder(folderURL: folder, entries: entries, rootURL: root)
        #expect(try String(contentsOf: source, encoding: .utf8) == "item")
        #expect(!FileManager.default.fileExists(atPath: folder.path))

        try ClipboardUndo.redoFolder(folderURL: folder, entries: entries, rootURL: root)
        #expect(!FileManager.default.fileExists(atPath: source.path))
        #expect(try String(contentsOf: destination, encoding: .utf8) == "item")
    }

    @Test func clipboardFolderUndoRollsBackMovesWhenTheFolderCannotBeRemoved() throws {
        let root = try TestDirectory.make("clipboard-undo-folder-rollback")
        let folder = root.appendingPathComponent("new folder", isDirectory: true)
        let source = root.appendingPathComponent("item.txt")
        let destination = folder.appendingPathComponent("item.txt")
        let unrelated = folder.appendingPathComponent("unrelated.txt")
        try TestDirectory.write("item", to: "new folder/item.txt", in: root)
        try TestDirectory.write("keep", to: "new folder/unrelated.txt", in: root)
        let entries = [(source: source, destination: destination)]

        #expect(throws: (any Error).self) {
            try ClipboardUndo.undoFolder(folderURL: folder, entries: entries, rootURL: root)
        }
        #expect(!FileManager.default.fileExists(atPath: source.path))
        #expect(try String(contentsOf: destination, encoding: .utf8) == "item")
        #expect(try String(contentsOf: unrelated, encoding: .utf8) == "keep")
    }
}
