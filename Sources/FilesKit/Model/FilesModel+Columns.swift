// SPDX-License-Identifier: MIT

/// Column view's moves.
extension FilesModel {
    /// A folder opens to the right; a file is selected in its own column.
    func chooseInColumn(_ row: FileEntry, in folder: [String], isCurrent: Bool) {
        if row.isDirectory {
            navigate(to: folder + [row.name])
        } else if isCurrent {
            click(row.name)
        } else {
            navigate(to: folder)
            selection = [row.name]
            selectionAnchor = row.name
        }
    }

    /// ←: up one folder, with the folder just left selected. False at the root.
    func columnLeft() -> Bool {
        guard let last = path.last else { return false }
        goUp()
        selection = [last]
        selectionAnchor = last
        return true
    }

    /// →: into the one selected folder. False for a file or several entries.
    func columnRight() -> Bool {
        guard selection.count == 1, let name = selection.first,
            visibleRows.contains(where: { $0.name == name && $0.isDirectory })
        else { return false }
        open(name)
        return true
    }

    /// The single selected file of the current folder, for the preview column.
    var columnPreviewRow: FileEntry? {
        guard selection.count == 1, let name = selection.first else { return nil }
        return visibleRows.first { $0.name == name && !$0.isDirectory }
    }
}
