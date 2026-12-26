// SPDX-License-Identifier: MIT

import AppKit
import SwiftUI

/// What the Files view can do to entries. Toolbar, menus and keys all call these.
extension FilesModel {
    // MARK: Activity popover

    func begin(_ anchor: FileActivity.Anchor, _ message: String) -> UUID {
        let activity = FileActivity(anchor: anchor, message: message, state: .running)
        self.activity = activity
        return activity.id
    }

    /// Shows the result in the same popover, then closes it.
    func finish(_ id: UUID, anchor: FileActivity.Anchor? = nil, _ message: String) {
        guard activity?.id == id else { return }
        activity?.state = .done
        activity?.message = message
        if let anchor { activity?.anchor = anchor }
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            if self.activity?.id == id { self.activity = nil }
        }
    }

    func fail(_ id: UUID, _ title: String, _ error: any Error) {
        if activity?.id == id { activity = nil }
        messages?.showError(title, message: errorMessage(for: error))
    }

    func anchor(for names: [String]) -> FileActivity.Anchor {
        names.first.map(FileActivity.Anchor.row) ?? .folder
    }

    func subject(_ names: [String]) -> String {
        names.count == 1
            ? strings("native.files.quoted", ["name": names[0]])
            : strings("native.files.itemCount", ["count": names.count])
    }

    /// Refreshes the list and selects `names` when the user is still in `folder`.
    private func select(_ names: Set<String>, in folder: [String]) async {
        guard folder == path else { return }
        await reload()
        if !names.isEmpty { selection = names }
    }

    // MARK: Create, rename, duplicate

    /// Prompts for a name and creates a file or folder in the current folder.
    public func create(isDirectory: Bool) async {
        guard let provider = provider as? any WritableFileSystem else { return }
        guard let feedback = messages else { return }
        guard
            let name = await feedback.ask(
                FilesPrompt(
                    title: strings(isDirectory ? "native.files.newFolder" : "native.files.newFile"),
                    label: strings("files.modal.nameLabel"),
                    placeholder: strings(
                        isDirectory ? "files.modal.newFolderPlaceholder" : "files.modal.newFilePlaceholder"),
                    confirmLabel: strings("native.files.create")
                ))
        else { return }
        let folder = path
        do {
            let nameInStorage = name.trimmingCharacters(in: .whitespaces)
            let rootURL = try provider.localURL("")
            let entryURL =
                rootURL == nil
                ? nil : try provider.localURL((folder + [nameInStorage]).joined(separator: "/"))
            try await provider.create(name, in: folder.joined(separator: "/"), isDirectory: isDirectory)
            if let rootURL, let entryURL {
                recordTrashToggleUndo(
                    actionName: strings(isDirectory ? "native.files.newFolder" : "native.files.newFile"),
                    entry: entryURL, root: rootURL)
            }
            await select([nameInStorage], in: folder)
        } catch {
            feedback.showError(strings("files.toast.createFailed"), message: errorMessage(for: error))
        }
    }

    /// Prompts for a new name and renames the entry in the current folder.
    public func rename(_ name: String) async {
        guard let provider = provider as? any WritableFileSystem else { return }
        guard let feedback = messages else { return }
        guard
            let proposedName = await feedback.ask(
                FilesPrompt(
                    title: strings("files.modal.renameTitle"),
                    label: strings("files.modal.renameLabel"),
                    defaultValue: name,
                    confirmLabel: strings("files.modal.renameButton"),
                    selectsBaseName: true
                ))
        else { return }
        let newName = proposedName.trimmingCharacters(in: .whitespaces)
        guard !newName.isEmpty, newName != name else { return }
        let folder = path
        do {
            let rootURL = try provider.localURL("")
            let sourceURL = rootURL == nil ? nil : try provider.localURL(relative(name))
            let destinationURL =
                rootURL == nil
                ? nil : try provider.localURL((folder + [newName]).joined(separator: "/"))
            try await provider.rename(relative(name), to: newName)
            if let rootURL, let sourceURL, let destinationURL {
                recordFileUndo(
                    actionName: strings("files.modal.renameTitle"),
                    undo: {
                        try FilesUndoOperations.moveEntry(
                            source: destinationURL, destination: sourceURL, root: rootURL)
                    },
                    redo: {
                        try FilesUndoOperations.moveEntry(
                            source: sourceURL, destination: destinationURL, root: rootURL)
                    })
            }
            await select([newName], in: folder)
        } catch {
            feedback.showError(strings("files.toast.renameFailed"), message: errorMessage(for: error))
        }
    }

    /// Duplicates the named entries in the current folder and selects the copies.
    public func duplicate(_ names: Set<String>) async {
        guard let provider = provider as? any WritableFileSystem else { return }
        let sorted = names.sorted()
        guard !sorted.isEmpty, !isBusy else { return }
        let folder = path
        let id = begin(anchor(for: sorted), strings("native.files.activity.duplicating", ["subject": subject(sorted)]))
        do {
            let created = try await provider.duplicate(sorted, in: folder.joined(separator: "/"))
            await select(Set(created), in: folder)
            finish(
                id, anchor: created.first.map(FileActivity.Anchor.row),
                strings("native.files.activity.created", ["subject": subject(created)]))
        } catch {
            fail(id, strings("native.files.duplicateFailed"), error)
        }
    }

    // MARK: Move

    /// Opens the folder browser for these entries (names in the current folder).
    public func requestMove(_ names: Set<String>) {
        guard canWrite else { return }
        guard !names.isEmpty else { return }
        moveRequest = MoveRequest(entries: names.sorted().map(relative), start: path)
    }

    /// The folder being viewed moves somewhere else; the view follows it.
    func requestMoveCurrentFolder() {
        guard canWrite else { return }
        guard !path.isEmpty else { return }
        moveRequest = MoveRequest(entries: [currentPath], start: Array(path.dropLast()))
    }

    /// Moves entries relative to the root into `target`.
    public func move(_ entries: [String], to target: [String]) async {
        guard let provider = provider as? any WritableFileSystem else { return }
        guard !entries.isEmpty else { return }
        let destination = target.joined(separator: "/")
        let followsCurrentFolder = entries == [currentPath]
        var failure: Error?
        var moved: [(source: URL, destination: URL)] = []
        let rootURL: URL?
        do { rootURL = try provider.localURL("") } catch {
            failure = error
            rootURL = nil
        }
        var canUndo = rootURL != nil
        for entry in entries {
            guard failure == nil else { break }
            do {
                let name = entry.split(separator: "/").last.map(String.init) ?? entry
                let sourceURL = rootURL == nil ? nil : try provider.localURL(entry)
                let destinationURL =
                    rootURL == nil
                    ? nil : try provider.localURL((target + [name]).joined(separator: "/"))
                try await provider.move([entry], to: destination)
                if let sourceURL, let destinationURL {
                    moved.append((sourceURL, destinationURL))
                } else {
                    canUndo = false
                }
            } catch {
                failure = error
                break
            }
        }
        if canUndo, !moved.isEmpty, let rootURL {
            let changes = moved
            undoManager.beginUndoGrouping()
            recordFileUndo(
                actionName: strings("native.files.move"),
                undo: {
                    try FilesUndoOperations.moveEntries(
                        changes.map { (source: $0.destination, destination: $0.source) }, root: rootURL)
                },
                redo: { try FilesUndoOperations.moveEntries(changes, root: rootURL) })
            undoManager.endUndoGrouping()
        }
        if let failure {
            messages?.showError(strings("files.toast.moveFailed"), message: errorMessage(for: failure))
            await reload()
        } else if followsCurrentFolder, let name = path.last {
            navigate(to: target + [name])
        } else {
            selection = []
            await reload()
        }
    }

    /// Rows dropped on a folder row move into it.
    func drop(_ names: [String], onto folder: String) async {
        let entries = names.filter { $0 != folder }.map(relative)
        guard !entries.isEmpty else { return }
        await move(entries, to: path + [folder])
    }

    // MARK: Trash

    /// Moves entries to the Mac's Trash; nothing is asked because the Trash can give them back.
    public func trash(_ names: Set<String>) async {
        guard canWrite, hasLocalFiles else { return }
        let sorted = names.sorted()
        guard !sorted.isEmpty, !isBusy, await confirmTrash(sorted) else { return }
        let id = begin(anchor(for: sorted), strings("native.files.activity.trashing", ["subject": subject(sorted)]))
        var failure: Error?
        let rootURL: URL?
        do {
            rootURL = try provider.localURL("")
        } catch {
            failure = error
            rootURL = nil
        }
        guard let rootURL else {
            if activity?.id == id { activity = nil }
            if let failure {
                messages?.showError(strings("native.files.trashFailed"), message: errorMessage(for: failure))
            }
            return
        }

        for name in sorted {
            guard failure == nil else { break }
            do {
                guard let url = try provider.localURL(relative(name)) else {
                    failure = FilesUndoError.entryMissing
                    break
                }
                let trashedURL = try FilesUndoOperations.trashEntry(at: url, root: rootURL)
                recordTrashToggleUndo(
                    actionName: strings("native.files.moveToTrash"),
                    entry: url, root: rootURL, initiallyInTrash: trashedURL)
            } catch {
                failure = error
                break
            }
        }
        selection = []
        await reload()
        if let failure {
            if activity?.id == id { activity = nil }
            messages?.showError(strings("native.files.trashFailed"), message: errorMessage(for: failure))
        } else {
            finish(id, anchor: .folder, strings("native.files.activity.trashed", ["subject": subject(sorted)]))
        }
    }

    /// "Move “libraries” to the Trash?" — folders say their contents go too;
    /// several entries list up to five names.
    private func confirmTrash(_ names: [String]) async -> Bool {
        guard let feedback = messages else { return false }
        let description: String?
        if names.count == 1 {
            let isFolder = items.first { $0.name == names[0] }?.isDirectory == true
            description = isFolder ? strings("native.files.trashFolderNote") : nil
        } else {
            description = names.prefix(5).joined(separator: "\n") + (names.count > 5 ? "\n…" : "")
        }
        return await feedback.ask(
            FilesConfirmation(
                title: strings("native.files.trashConfirm", ["subject": subject(names)]),
                description: description,
                confirmLabel: strings("native.files.moveToTrash"),
                isDanger: true
            ))
    }

    // MARK: Compress and extract

    /// Zips the entries next to them, named like Finder ("name.zip", "Archive.zip",
    /// numbered when taken), then selects the new archive.
    public func compress(_ names: Set<String>) async {
        guard canArchive, let archiveProvider = provider as? any ArchivingFileSystem else { return }
        let sorted = names.sorted()
        guard !sorted.isEmpty, !isBusy else { return }
        let folder = path
        let id = begin(anchor(for: sorted), strings("native.files.activity.compressing", ["subject": subject(sorted)]))
        do {
            let archive = try await archiveProvider.compress(sorted, in: folder.joined(separator: "/"))
            await select([archive], in: folder)
            finish(id, anchor: .row(archive), strings("native.files.activity.created", ["subject": archive]))
        } catch {
            fail(id, strings("files.toast.compressFailed"), error)
        }
    }

    /// Extracts each archive into a new folder named after it; existing files
    /// are never replaced. Selects the new folders.
    public func extract(_ names: Set<String>) async {
        guard canArchive, let archiveProvider = provider as? any ArchivingFileSystem else { return }
        let archives = names.sorted()
        guard !archives.isEmpty, archives.allSatisfy(FileKind.isZip), !isBusy else { return }
        let folder = path
        let id = begin(
            anchor(for: archives), strings("native.files.activity.extracting", ["subject": subject(archives)]))
        var created: [String] = []
        do {
            for archive in archives {
                let relative = (folder + [archive]).joined(separator: "/")
                created.append(try await archiveProvider.extract(relative))
            }
            await select(Set(created), in: folder)
            finish(
                id, anchor: created.first.map(FileActivity.Anchor.row),
                strings("native.files.activity.extracted", ["subject": subject(created)]))
        } catch {
            await select(Set(created), in: folder)
            fail(id, strings("files.toast.extractFailed"), error)
        }
    }

    // MARK: Import, Finder and the pasteboard

    /// Opens a file picker and imports the selected files and folders.
    public func importWithPanel() {
        guard canWrite else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.prompt = strings("files.modal.import")
        guard panel.runModal() == .OK, !panel.urls.isEmpty else { return }
        let urls = panel.urls
        Task { await importFiles(urls) }
    }

    /// Imports the selected URLs into the current folder.
    public func importFiles(_ urls: [URL]) async {
        guard let provider = provider as? any WritableFileSystem else { return }
        let folder = path
        do {
            try await provider.importItems(urls, to: currentPath)
            await select(Set(urls.map(\.lastPathComponent)), in: folder)
        } catch {
            messages?.showError(strings("files.toast.uploadFailed"), message: errorMessage(for: error))
            await reload()
        }
    }

    /// Opens a folder in Finder, or shows a file selected in its folder.
    public func showInFinder(_ name: String? = nil) {
        guard hasLocalFiles,
            let url = try? provider.localURL(finderRelativePath(name))
        else { return }
        if name == nil {
            NSWorkspace.shared.open(url)
        } else {
            NSWorkspace.shared.activateFileViewerSelecting([url])
        }
    }

    /// Resolves the path used by Finder without opening the external app.
    func finderRelativePath(_ name: String?) -> String {
        name.map(relative) ?? currentPath
    }

    /// Copies the paths relative to the root, one per line.
    public func copyPaths(_ names: Set<String>) {
        let paths = names.isEmpty ? [currentPath] : names.sorted().map(relative)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(paths.joined(separator: "\n"), forType: .string)
        let id = begin(names.count == 1 ? anchor(for: names.sorted()) : .folder, "")
        finish(id, strings("native.files.activity.pathCopied"))
    }
}
