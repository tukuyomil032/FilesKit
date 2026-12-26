// SPDX-License-Identifier: MIT

import AppKit
import Foundation

@MainActor
final class ClipboardCopyUndoState {
    let destination: URL
    var trashedURL: URL?

    init(destination: URL) { self.destination = destination }
}

@MainActor
enum ClipboardUndoItem {
    case copy(ClipboardCopyUndoState)
    case move(source: URL, destination: URL)
}

@MainActor
enum ClipboardUndo {
    static func performUndo(_ items: [ClipboardUndoItem], rootURL: URL) throws {
        try preflightUndo(items)
        var completed: [ClipboardUndoItem] = []
        do {
            for item in items.reversed() {
                switch item {
                case .copy(let state):
                    guard state.trashedURL == nil else { throw destinationChanged() }
                    state.trashedURL = try FilesUndoOperations.trashEntry(at: state.destination, root: rootURL)
                case .move(let source, let destination):
                    try FilesUndoOperations.moveEntry(source: destination, destination: source, root: rootURL)
                }
                completed.append(item)
            }
        } catch {
            let operationError = error
            let rollbackError = rollbackUndo(completed, rootURL: rootURL)
            if let rollbackError {
                throw combinedError(operationError, rollbackError)
            }
            throw operationError
        }
    }

    static func performRedo(_ items: [ClipboardUndoItem], rootURL: URL) throws {
        try preflightRedo(items)
        var completed: [ClipboardUndoItem] = []
        do {
            for item in items {
                switch item {
                case .copy(let state):
                    guard let trashedURL = state.trashedURL else { throw missingEntry() }
                    try FilesUndoOperations.restoreTrashItem(from: trashedURL, to: state.destination, root: rootURL)
                    state.trashedURL = nil
                case .move(let source, let destination):
                    try FilesUndoOperations.moveEntry(source: source, destination: destination, root: rootURL)
                }
                completed.append(item)
            }
        } catch {
            let operationError = error
            let rollbackError = rollbackRedo(completed, rootURL: rootURL)
            if let rollbackError {
                throw combinedError(operationError, rollbackError)
            }
            throw operationError
        }
    }

    static func undoFolder(
        folderURL: URL,
        entries: [(source: URL, destination: URL)],
        rootURL: URL
    ) throws {
        let reverse = entries.map { (source: $0.destination, destination: $0.source) }
        try preflightMoves(reverse)
        try moveEntries(reverse, rootURL: rootURL)
        do {
            let children = try FileManager.default.contentsOfDirectory(atPath: folderURL.path)
            guard children.isEmpty else { throw folderNotEmpty() }
            try FilesUndoOperations.removeEmptyDirectory(at: folderURL, root: rootURL)
        } catch {
            let operationError = error
            do { try moveEntries(entries, rootURL: rootURL) } catch { throw combinedError(operationError, error) }
            throw operationError
        }
    }

    static func redoFolder(
        folderURL: URL,
        entries: [(source: URL, destination: URL)],
        rootURL: URL
    ) throws {
        try preflightMoves(entries)
        try FilesUndoOperations.createDirectory(at: folderURL, root: rootURL)
        do {
            try moveEntries(entries, rootURL: rootURL)
        } catch {
            let operationError = error
            do {
                let children = try FileManager.default.contentsOfDirectory(atPath: folderURL.path)
                if children.isEmpty { try FilesUndoOperations.removeEmptyDirectory(at: folderURL, root: rootURL) }
            } catch {
                throw cleanupError(operationError, error)
            }
            throw operationError
        }
    }

    private static func preflightUndo(_ items: [ClipboardUndoItem]) throws {
        for item in items {
            switch item {
            case .copy(let state):
                guard state.trashedURL == nil, exists(state.destination) else { throw missingEntry() }
            case .move(let source, let destination):
                guard exists(destination), !exists(source) else { throw destinationChanged() }
            }
        }
    }

    private static func preflightRedo(_ items: [ClipboardUndoItem]) throws {
        for item in items {
            switch item {
            case .copy(let state):
                guard let trashedURL = state.trashedURL,
                    exists(trashedURL), !exists(state.destination)
                else { throw destinationChanged() }
            case .move(let source, let destination):
                guard exists(source), !exists(destination) else { throw destinationChanged() }
            }
        }
    }

    private static func rollbackUndo(_ completed: [ClipboardUndoItem], rootURL: URL) -> Error? {
        for item in completed.reversed() {
            do {
                switch item {
                case .copy(let state):
                    guard let trashedURL = state.trashedURL else { throw missingEntry() }
                    try FilesUndoOperations.restoreTrashItem(from: trashedURL, to: state.destination, root: rootURL)
                    state.trashedURL = nil
                case .move(let source, let destination):
                    try FilesUndoOperations.moveEntry(source: source, destination: destination, root: rootURL)
                }
            } catch { return error }
        }
        return nil
    }

    private static func rollbackRedo(_ completed: [ClipboardUndoItem], rootURL: URL) -> Error? {
        for item in completed.reversed() {
            do {
                switch item {
                case .copy(let state):
                    guard state.trashedURL == nil else { throw destinationChanged() }
                    state.trashedURL = try FilesUndoOperations.trashEntry(at: state.destination, root: rootURL)
                case .move(let source, let destination):
                    try FilesUndoOperations.moveEntry(source: destination, destination: source, root: rootURL)
                }
            } catch { return error }
        }
        return nil
    }

    private static func preflightMoves(_ moves: [(source: URL, destination: URL)]) throws {
        for move in moves where !exists(move.source) || exists(move.destination) { throw destinationChanged() }
    }

    private static func moveEntries(_ moves: [(source: URL, destination: URL)], rootURL: URL) throws {
        try preflightMoves(moves)
        var completed: [(source: URL, destination: URL)] = []
        do {
            for move in moves {
                try FilesUndoOperations.moveEntry(source: move.source, destination: move.destination, root: rootURL)
                completed.append(move)
            }
        } catch {
            let operationError = error
            for move in completed.reversed() {
                do {
                    try FilesUndoOperations.moveEntry(source: move.destination, destination: move.source, root: rootURL)
                } catch {
                    throw combinedError(operationError, error)
                }
            }
            throw operationError
        }
    }

    private static func exists(_ url: URL) -> Bool { FileManager.default.fileExists(atPath: url.path) }

    private static func folderNotEmpty() -> FilesUndoError {
        .folderNotEmpty
    }

    private static func missingEntry() -> FilesUndoError {
        .entryMissing
    }

    private static func destinationChanged() -> FilesUndoError {
        .pathChanged
    }

    private static func combinedError(_ operationError: Error, _ rollbackError: Error) -> FilesUndoError {
        .rollback(operation: operationError, rollback: rollbackError)
    }

    private static func cleanupError(_ operationError: Error, _ cleanupError: Error) -> FilesUndoError {
        .folderCleanupFailed(operation: operationError, cleanup: cleanupError)
    }
}
