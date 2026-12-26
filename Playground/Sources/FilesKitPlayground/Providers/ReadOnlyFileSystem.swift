// SPDX-License-Identifier: MIT

import FilesKit
import Foundation

/// The same folder without `WritableFileSystem`: files open, preview and copy
/// out, but nothing can be changed.
struct ReadOnlyFileSystem: FileSystemProvider {
    let folder: LocalFileSystem

    func list(_ path: String) async throws -> [FileEntry] { try await folder.list(path) }
    func folderSize(_ path: String) async throws -> FolderSize { try await folder.folderSize(path) }
    func localURL(_ path: String) throws -> URL? { try folder.localURL(path) }
}
