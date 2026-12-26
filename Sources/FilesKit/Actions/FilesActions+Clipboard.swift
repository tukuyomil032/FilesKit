// SPDX-License-Identifier: MIT

import AppKit
import Foundation

extension FilesModel {
    /// Whether the general pasteboard contains one or more file URLs.
    public var canPaste: Bool { canWrite && !Self.fileURLs(from: .general).isEmpty }

    /// Copies selected managed entries as file URLs for Finder and other apps.
    /// A newline-separated name list remains available to apps that only read text.
    public func copyItems(_ names: Set<String>) {
        let sorted = names.sorted()
        guard !sorted.isEmpty else { return }
        var urls: [URL] = []
        do {
            guard try provider.localURL("") != nil else { return }
            for name in sorted {
                guard let url = try provider.localURL(relative(name)) else { return }
                urls.append(url)
            }
        } catch {
            messages?.showError(strings("native.files.copyItems"), message: errorMessage(for: error))
            return
        }

        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        let objects: [NSPasteboardWriting] = urls.map { $0 as NSURL }
        let wroteURLs = pasteboard.writeObjects(objects)
        pasteboard.setString(sorted.joined(separator: "\n"), forType: .string)
        guard wroteURLs else {
            messages?.showError(
                strings("native.files.copyItems"),
                message: strings("native.files.copyItemsFailed")
            )
            return
        }
    }

    /// Imports external files or copies/moves managed entries into the
    /// current folder. Internal moves into the same folder are no-ops.
    public func paste(move: Bool) async {
        guard let provider = provider as? any WritableFileSystem else { return }
        let urls = Self.fileURLs(from: .general)
        guard !urls.isEmpty, !isBusy else { return }

        let folder = path
        let destination = folder.joined(separator: "/")
        let activityID = begin(
            .folder,
            strings("native.files.activity.pasting", ["subject": subject(urls.map(\.lastPathComponent))]))

        let rootURL: URL?
        do {
            rootURL = try provider.localURL("")
        } catch {
            fail(activityID, strings("files.toast.uploadFailed"), error)
            return
        }
        guard let rootURL else {
            await importWithoutLocalFiles(
                urls, destination: destination, folder: folder, activityID: activityID, provider: provider)
            return
        }

        let destinationURL: URL
        var existingNames: Set<String>
        do {
            guard let url = try provider.localURL(destination) else {
                await importWithoutLocalFiles(
                    urls, destination: destination, folder: folder, activityID: activityID, provider: provider)
                return
            }
            destinationURL = url
            let listed = try await provider.list(destination)
            existingNames = Set(listed.map(\.name))
        } catch {
            fail(activityID, strings("files.toast.uploadFailed"), error)
            return
        }

        guard !urls.contains(where: { Self.destinationIsInsideSource(destinationURL, sourceURL: $0) }) else {
            if activity?.id == activityID { activity = nil }
            messages?.showError(
                strings("native.files.paste"),
                message: strings("native.files.pasteIntoDescendant")
            )
            return
        }

        let suffix = strings("native.files.copySuffix")
        let internalSources = urls.compactMap { url -> (url: URL, relative: String)? in
            guard let path = Self.relativePath(of: url, inside: rootURL) else { return nil }
            return (url, path)
        }
        let externalURLs = urls.filter { Self.relativePath(of: $0, inside: rootURL) == nil }
        var undoItems: [ClipboardUndoItem] = []
        var selectedNames = Set<String>()
        var firstFailure: (any Error)?

        if move {
            for item in internalSources {
                let moved = await movePasteSource(
                    item.relative, folder: folder, destination: destination, existingNames: &existingNames,
                    suffix: suffix, provider: provider)
                undoItems.append(contentsOf: moved.undoItems)
                if let name = moved.selectedName { selectedNames.insert(name) }
                firstFailure = firstFailure ?? moved.failure
            }
        }

        let copyURLs = move ? externalURLs : urls
        if !copyURLs.isEmpty {
            let result = await copyPasteURLs(
                copyURLs,
                folder: folder,
                destination: destination,
                existingNames: &existingNames,
                suffix: suffix,
                provider: provider
            )
            undoItems.append(contentsOf: result.undoItems)
            selectedNames.formUnion(result.selectedNames)
            firstFailure = firstFailure ?? result.failure
        }

        await finishPaste(
            activityID, move: move, undoItems: undoItems, selectedNames: selectedNames, folder: folder,
            rootURL: rootURL, failure: firstFailure)
    }

    private func importWithoutLocalFiles(
        _ urls: [URL],
        destination: String,
        folder: [String],
        activityID: UUID,
        provider: any WritableFileSystem
    ) async {
        do {
            try await provider.importItems(urls, to: destination)
            let selectedNames = Set(urls.map(\.lastPathComponent))
            await selectClipboardNames(selectedNames, in: folder)
            finish(
                activityID,
                strings("native.files.activity.created", ["subject": subject(Array(selectedNames).sorted())]))
        } catch {
            fail(activityID, strings("files.toast.uploadFailed"), error)
        }
    }

    /// Moves one managed entry into `folder` for ⌥⌘V, renaming it
    /// first when the name is taken there (and back when the move fails).
    /// From the same folder it only stays selected.
    private func movePasteSource(
        _ relative: String, folder: [String], destination: String, existingNames: inout Set<String>,
        suffix: String,
        provider: any WritableFileSystem
    ) async -> (undoItems: [ClipboardUndoItem], selectedName: String?, failure: (any Error)?) {
        let sourceParts = relative.split(separator: "/").map(String.init)
        guard let sourceName = sourceParts.last else { return ([], nil, nil) }
        let sourceParent = Array(sourceParts.dropLast())
        guard sourceParent != folder else { return ([], sourceName, nil) }
        let targetName = Self.pasteName(for: sourceName, existing: existingNames, suffix: suffix)
        let destinationRelative = (folder + [targetName]).joined(separator: "/")
        let originalURL: URL?
        let finalURL: URL?
        let renamedSourceURL: URL?
        do {
            originalURL = try provider.localURL(relative)
            finalURL = try provider.localURL(destinationRelative)
            renamedSourceURL =
                targetName == sourceName
                ? originalURL : try provider.localURL((sourceParent + [targetName]).joined(separator: "/"))
        } catch {
            return ([], nil, error)
        }
        var sourceRelative = relative
        if targetName != sourceName {
            do {
                try await provider.rename(relative, to: targetName)
                sourceRelative = (sourceParent + [targetName]).joined(separator: "/")
            } catch {
                return ([], nil, error)
            }
        }

        do {
            try await provider.move([sourceRelative], to: destination)
            existingNames.insert(targetName)
            let undoItems: [ClipboardUndoItem]
            if let originalURL, let finalURL {
                undoItems = [.move(source: originalURL, destination: finalURL)]
            } else {
                undoItems = []
            }
            return (undoItems, targetName, nil)
        } catch {
            guard sourceRelative != relative else { return ([], nil, error) }
            do {
                try await provider.rename(sourceRelative, to: sourceName)
                return ([], nil, error)
            } catch let renameError {
                // Left renamed: undo can still put it back under its own name.
                let undoItems: [ClipboardUndoItem]
                if let originalURL, let renamedSourceURL {
                    undoItems = [.move(source: originalURL, destination: renamedSourceURL)]
                } else {
                    undoItems = []
                }
                return (undoItems, nil, renameError)
            }
        }
    }

    /// Ends a paste: registers its undo, selects what landed, and reports
    /// the first failure.
    private func finishPaste(
        _ activityID: UUID, move: Bool, undoItems: [ClipboardUndoItem], selectedNames: Set<String>,
        folder: [String], rootURL: URL, failure: (any Error)?
    ) async {
        let failedTitle = strings(move ? "files.toast.moveFailed" : "files.toast.uploadFailed")
        guard !undoItems.isEmpty else {
            if let failure {
                fail(activityID, failedTitle, failure)
            } else {
                if activity?.id == activityID { activity = nil }
                if !selectedNames.isEmpty { await selectClipboardNames(selectedNames, in: folder) }
            }
            return
        }

        registerPasteUndo(undoItems, rootURL: rootURL)
        await selectClipboardNames(selectedNames, in: folder)
        finish(
            activityID,
            strings("native.files.activity.created", ["subject": subject(Array(selectedNames).sorted())]))
        if let failure { messages?.showError(failedTitle, message: errorMessage(for: failure)) }
    }

    /// Creates a uniquely named folder, moves the current selection into it,
    /// selects it, then opens the same prompt used by the existing rename action.
    public func newFolderWithSelection(_ names: Set<String>) async {
        guard let provider = provider as? any WritableFileSystem else { return }
        let selected = names.sorted()
        guard !selected.isEmpty, !isBusy else { return }

        let folder = path
        let parent = folder.joined(separator: "/")
        let folderTitle = strings("native.files.newFolderWithItems")
        let folderName: String
        let rootURL: URL?
        let folderURL: URL?
        do {
            let listed = try await provider.list(parent)
            folderName = Self.uniqueFolderName(for: folderTitle, existing: Set(listed.map(\.name)))
            rootURL = try provider.localURL("")
            folderURL =
                rootURL == nil
                ? nil : try provider.localURL((folder + [folderName]).joined(separator: "/"))
            try await provider.create(folderName, in: parent, isDirectory: true)
        } catch {
            messages?.showError(strings("files.toast.createFailed"), message: errorMessage(for: error))
            return
        }

        let destination = (folder + [folderName]).joined(separator: "/")
        var moved: [(source: URL, destination: URL)] = []
        var canUndo = rootURL != nil && folderURL != nil
        var movedCount = 0
        var firstFailure: (any Error)?
        for name in selected {
            let relativeSource = (folder + [name]).joined(separator: "/")
            do {
                let sourceURL = rootURL == nil ? nil : try provider.localURL(relativeSource)
                let destinationURL =
                    rootURL == nil
                    ? nil : try provider.localURL((folder + [folderName, name]).joined(separator: "/"))
                try await provider.move([relativeSource], to: destination)
                movedCount += 1
                if let sourceURL, let destinationURL {
                    moved.append((sourceURL, destinationURL))
                } else {
                    canUndo = false
                }
            } catch {
                firstFailure = firstFailure ?? error
            }
        }

        guard movedCount > 0 else {
            if let rootURL, let folderURL {
                do {
                    try FilesUndoOperations.removeEmptyDirectory(at: folderURL, root: rootURL)
                } catch {
                    recordEmptyFolderUndo(folderURL: folderURL, rootURL: rootURL)
                    await selectClipboardNames([folderName], in: folder)
                    messages?.showError(strings("files.toast.createFailed"), message: errorMessage(for: error))
                    return
                }
            } else {
                await removeUnusedFolder(folderName, in: folder, provider: provider)
            }
            messages?.showError(
                strings("files.toast.moveFailed"),
                message: firstFailure.map { errorMessage(for: $0) } ?? strings("files.toast.moveFailed")
            )
            return
        }

        if canUndo, let rootURL, let folderURL {
            registerFolderUndo(folderURL: folderURL, entries: moved, rootURL: rootURL)
        }
        await selectClipboardNames([folderName], in: folder)
        await rename(folderName)
        if let firstFailure {
            messages?.showError(strings("files.toast.moveFailed"), message: errorMessage(for: firstFailure))
        }
    }

    /// Deletes the new folder nothing could be moved into. Without local files
    /// the provider has to do it, so it is listed again first: one that has
    /// something in it, or cannot be listed or deleted, stays and is selected.
    private func removeUnusedFolder(
        _ name: String, in folder: [String], provider: any WritableFileSystem
    ) async {
        let unused = (folder + [name]).joined(separator: "/")
        if let entries = try? await provider.list(unused), entries.isEmpty,
            (try? await provider.delete([unused])) != nil
        {
            await reload()
        } else {
            await selectClipboardNames([name], in: folder)
        }
    }

    /// Returns `name` unchanged when it is available; otherwise adds Finder's
    /// localized copy suffix before the extension and numbers later collisions.
    nonisolated static func pasteName(
        for name: String, existing: Set<String>, suffix: String
    ) -> String {
        guard existing.contains(name) else { return name }

        let pathName = name as NSString
        let pathExtension = pathName.pathExtension
        let isSingleDotfile = name.hasPrefix(".") && !name.dropFirst().contains(".")
        let hasExtension = !pathExtension.isEmpty && !isSingleDotfile && !pathName.deletingPathExtension.isEmpty
        let base = hasExtension ? pathName.deletingPathExtension : name
        let extensionSuffix = hasExtension ? ".\(pathExtension)" : ""

        var number = 1
        while true {
            let copyLabel = number == 1 ? suffix : "\(suffix) \(number)"
            let candidate = "\(base) \(copyLabel)\(extensionSuffix)"
            if !existing.contains(candidate) { return candidate }
            number += 1
        }
    }

    nonisolated private static func uniqueFolderName(for name: String, existing: Set<String>) -> String {
        guard existing.contains(name) else { return name }
        var number = 2
        while existing.contains("\(name) \(number)") { number += 1 }
        return "\(name) \(number)"
    }

    private func copyPasteURLs(
        _ urls: [URL],
        folder: [String],
        destination: String,
        existingNames: inout Set<String>,
        suffix: String,
        provider: any WritableFileSystem
    ) async -> (undoItems: [ClipboardUndoItem], selectedNames: Set<String>, failure: (any Error)?) {
        let stagingName = ".fileskit-paste-\(UUID().uuidString)"
        let staging = (folder + [stagingName]).joined(separator: "/")
        do {
            try await provider.create(stagingName, in: folder.joined(separator: "/"), isDirectory: true)
        } catch {
            return ([], [], error)
        }

        var undoItems: [ClipboardUndoItem] = []
        var selectedNames = Set<String>()
        var firstFailure: (any Error)?
        for url in urls {
            let sourceName = url.lastPathComponent
            let targetName = Self.pasteName(for: sourceName, existing: existingNames, suffix: suffix)
            var stagedRelative = (folder + [stagingName, sourceName]).joined(separator: "/")
            do {
                try await provider.importItems([url], to: staging)
                if targetName != sourceName {
                    try await provider.rename(stagedRelative, to: targetName)
                    stagedRelative = (folder + [stagingName, targetName]).joined(separator: "/")
                }
                let targetRelative = (folder + [targetName]).joined(separator: "/")
                let targetURL = try provider.localURL(targetRelative)
                try await provider.move([stagedRelative], to: destination)
                if let targetURL {
                    undoItems.append(.copy(ClipboardCopyUndoState(destination: targetURL)))
                }
                selectedNames.insert(targetName)
                existingNames.insert(targetName)
            } catch {
                firstFailure = firstFailure ?? error
            }
        }

        do {
            try await provider.delete([staging])
        } catch {
            firstFailure = firstFailure ?? error
        }
        return (undoItems, selectedNames, firstFailure)
    }

    private func registerPasteUndo(_ items: [ClipboardUndoItem], rootURL: URL) {
        guard !items.isEmpty else { return }
        recordFileUndo(
            actionName: strings("native.files.paste"),
            undo: { try ClipboardUndo.performUndo(items, rootURL: rootURL) },
            redo: { try ClipboardUndo.performRedo(items, rootURL: rootURL) }
        )
    }

    private func registerFolderUndo(
        folderURL: URL,
        entries: [(source: URL, destination: URL)],
        rootURL: URL
    ) {
        recordFileUndo(
            actionName: strings("native.files.newFolderWithItems"),
            undo: { try ClipboardUndo.undoFolder(folderURL: folderURL, entries: entries, rootURL: rootURL) },
            redo: { try ClipboardUndo.redoFolder(folderURL: folderURL, entries: entries, rootURL: rootURL) }
        )
    }

    private func recordEmptyFolderUndo(folderURL: URL, rootURL: URL) {
        recordFileUndo(
            actionName: strings("native.files.newFolderWithItems"),
            undo: { try FilesUndoOperations.removeEmptyDirectory(at: folderURL, root: rootURL) },
            redo: { try FilesUndoOperations.createDirectory(at: folderURL, root: rootURL) }
        )
    }

    private func selectClipboardNames(_ names: Set<String>, in folder: [String]) async {
        guard folder == path else { return }
        await reload()
        guard folder == path else { return }
        selection = names
    }

    private static func fileURLs(from pasteboard: NSPasteboard) -> [URL] {
        let objects =
            pasteboard.readObjects(
                forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [NSURL] ?? []
        var seen = Set<String>()
        return objects.map { $0 as URL }.filter { seen.insert($0.standardizedFileURL.path).inserted }
    }

    private static func relativePath(of url: URL, inside rootURL: URL) -> String? {
        guard url.isFileURL, rootURL.isFileURL else { return nil }
        let root = rootURL.standardizedFileURL.pathComponents
        let candidate = url.standardizedFileURL.pathComponents
        guard candidate.count > root.count, candidate.prefix(root.count).elementsEqual(root) else { return nil }
        let parts = candidate.dropFirst(root.count)
        guard !parts.isEmpty, parts.allSatisfy({ !$0.isEmpty && $0 != "." && $0 != ".." }) else { return nil }
        return parts.joined(separator: "/")
    }

    private static func destinationIsInsideSource(_ destinationURL: URL, sourceURL: URL) -> Bool {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: sourceURL.path, isDirectory: &isDirectory), isDirectory.boolValue
        else { return false }
        let source = sourceURL.standardizedFileURL.pathComponents
        let destination = destinationURL.standardizedFileURL.pathComponents
        return destination.count >= source.count && destination.prefix(source.count).elementsEqual(source)
    }
}
