// SPDX-License-Identifier: MIT

import FilesKit
import Foundation

/// Files that exist only in memory, as a provider for a server would keep them
/// elsewhere. `localURL` is nil, so the Trash, undo, Finder, sharing, Quick
/// Look and Open With are off, and deleting is for good.
actor MemoryFileSystem: WritableFileSystem {
    private enum Node {
        case folder
        case file(Data)
    }

    /// Every entry by its path; the root is not listed.
    private var nodes: [String: Node] = [:]
    private let modified = Date()

    init(files: [String: String]) {
        for (path, text) in files {
            var parent = Self.parent(of: path)
            while !parent.isEmpty {
                nodes[parent] = .folder
                parent = Self.parent(of: parent)
            }
            nodes[path] = .file(Data(text.utf8))
        }
    }

    func contents(of path: String) -> Data? {
        guard case .file(let data) = nodes[path] else { return nil }
        return data
    }

    // MARK: FileSystemProvider

    nonisolated func localURL(_ path: String) throws -> URL? { nil }

    func list(_ folder: String) throws -> [FileEntry] {
        try requireFolder(folder)
        return children(of: folder).map { path in
            let name = Self.name(of: path)
            switch nodes[path] {
            case .file(let data):
                return FileEntry(name: name, isDirectory: false, size: UInt64(data.count), modified: modified)
            default:
                return FileEntry(
                    name: name, isDirectory: true, size: 0, modified: modified, childCount: children(of: path).count)
            }
        }
    }

    func folderSize(_ folder: String) throws -> FolderSize {
        try requireFolder(folder)
        let bytes = nodes.reduce(UInt64(0)) { sum, entry in
            guard entry.key.hasPrefix(folder.isEmpty ? "" : folder + "/"), case .file(let data) = entry.value
            else { return sum }
            return sum + UInt64(data.count)
        }
        return FolderSize(bytes: bytes, complete: true)
    }

    // MARK: WritableFileSystem

    func create(_ name: String, in folder: String, isDirectory: Bool) throws {
        try requireFolder(folder)
        nodes[try free(name, in: folder)] = isDirectory ? .folder : .file(Data())
    }

    func rename(_ path: String, to name: String) throws {
        let parent = Self.parent(of: path)
        guard nodes[path] != nil else { throw FilesError(.notFound) }
        guard Self.join(parent, name) != path else { return }
        relocate(path, to: try free(name, in: parent))
    }

    func move(_ paths: [String], to folder: String) throws {
        try requireFolder(folder)
        let targets = try paths.map { path in
            guard nodes[path] != nil else { throw FilesError(.notFound) }
            guard folder != path, !folder.hasPrefix(path + "/") else { throw FilesError(.invalidSource) }
            return try free(Self.name(of: path), in: folder)
        }
        guard Set(targets).count == targets.count else { throw FilesError(.alreadyExists) }
        for (path, target) in zip(paths, targets) { relocate(path, to: target) }
    }

    func duplicate(_ names: [String], in folder: String) throws -> [String] {
        try names.map { name in
            let source = Self.join(folder, name)
            guard nodes[source] != nil else { throw FilesError(.notFound) }
            let copy = freeName(like: name, in: folder)
            for path in tree(source) { nodes[Self.join(folder, copy) + path.dropFirst(source.count)] = nodes[path] }
            return copy
        }
    }

    func delete(_ paths: [String]) {
        for path in paths.flatMap(tree) { nodes[path] = nil }
    }

    func importItems(_ sources: [URL], to folder: String) throws {
        try requireFolder(folder)
        for source in sources {
            let target = try free(source.lastPathComponent, in: folder)
            for (path, node) in try Self.read(source) { nodes[target + path] = node }
        }
    }

    // MARK: Paths

    private static func parent(of path: String) -> String {
        path.lastIndex(of: "/").map { String(path[..<$0]) } ?? ""
    }

    private static func name(of path: String) -> String {
        path.lastIndex(of: "/").map { String(path[path.index(after: $0)...]) } ?? path
    }

    private static func join(_ folder: String, _ name: String) -> String {
        folder.isEmpty ? name : folder + "/" + name
    }

    private func children(of folder: String) -> [String] {
        nodes.keys.filter { Self.parent(of: $0) == folder }
    }

    /// The entry and everything inside it.
    private func tree(_ path: String) -> [String] {
        nodes.keys.filter { $0 == path || $0.hasPrefix(path + "/") }
    }

    private func requireFolder(_ path: String) throws {
        if path.isEmpty { return }
        guard case .folder = nodes[path] else { throw FilesError(.notFound) }
    }

    /// The path of a name nothing has yet.
    private func free(_ name: String, in folder: String) throws -> String {
        guard !name.isEmpty, name != ".", name != "..", !name.contains("/") else { throw FilesError(.invalidName) }
        let path = Self.join(folder, name)
        guard nodes[path] == nil else { throw FilesError(.alreadyExists) }
        return path
    }

    private func freeName(like name: String, in folder: String) -> String {
        let file = name as NSString
        let suffix = file.pathExtension.isEmpty ? "" : "." + file.pathExtension
        for number in 1... {
            let copy = file.deletingPathExtension + (number == 1 ? " copy" : " copy \(number)") + suffix
            if nodes[Self.join(folder, copy)] == nil { return copy }
        }
        return name
    }

    private func relocate(_ path: String, to target: String) {
        for old in tree(path) { nodes[target + old.dropFirst(path.count)] = nodes.removeValue(forKey: old) }
    }

    /// A file or folder on disk, by paths below it ("" is the item itself).
    private static func read(_ url: URL) throws -> [String: Node] {
        let values = try url.resourceValues(forKeys: [.isDirectoryKey, .isRegularFileKey])
        if values.isRegularFile == true { return ["": .file(try Data(contentsOf: url))] }
        guard values.isDirectory == true else { throw FilesError(.invalidSource) }
        var result: [String: Node] = ["": .folder]
        for child in try FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil) {
            for (path, node) in try read(child) { result["/" + child.lastPathComponent + path] = node }
        }
        return result
    }
}
