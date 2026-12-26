// SPDX-License-Identifier: MIT

extension FilesModel {
    /// Whether the provider can do what a toolbar button or menu item is for.
    /// The ids are the toolbar's.
    func supports(_ id: String) -> Bool {
        switch id {
        case "new", "rename", "duplicate", "move", "paste", "newFolderWithSelection": canWrite
        case "trash", "undo": canWrite && hasLocalFiles
        case "compress", "extract": canArchive
        case "finder", "copy", "share", "quicklook", "openWith": hasLocalFiles
        default: true
        }
    }
}
