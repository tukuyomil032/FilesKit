// SPDX-License-Identifier: MIT

import AppKit
import QuickLookThumbnailing
import SwiftUI

/// Quick Look thumbnails of files, made on demand and kept for the session.
/// Folders and files Quick Look only draws a generic icon for fall back to the
/// Files view's own icon.
@MainActor
enum FileThumbnails {
    /// One file as it was at one time, so an edited file gets new thumbnails.
    struct Key: Hashable {
        let rootID: String
        let path: String
        let modified: Date
    }

    /// Images by the size they were made for.
    private static var cache: [Key: [Int: NSImage]] = [:]
    /// Files Quick Look had no real thumbnail for.
    private static var iconOnly: Set<Key> = []

    static func cached(_ key: Key, size: CGFloat) -> NSImage? { cache[key]?[Int(size)] }

    /// The image made for the nearest size, shown while the right one is made
    /// (the icon view's size slider asks for many).
    static func nearest(_ key: Key, size: CGFloat) -> NSImage? {
        guard let images = cache[key], let best = nearestSize(to: Int(size), among: images.keys) else { return nil }
        return images[best]
    }

    /// The closest size; of two as close, the larger, which stays sharp.
    nonisolated static func nearestSize(to size: Int, among sizes: some Sequence<Int>) -> Int? {
        sizes.min { (abs($0 - size), -$0) < (abs($1 - size), -$1) }
    }

    static func hasNone(_ key: Key) -> Bool { iconOnly.contains(key) }

    /// `url` is nil when the provider's entries are not files on this Mac.
    static func load(_ key: Key, url: URL?, size: CGFloat, scale: CGFloat) async -> NSImage? {
        if let image = cached(key, size: size) { return image }
        if iconOnly.contains(key) { return nil }
        guard let url else { return nil }
        let request = QLThumbnailGenerator.Request(
            fileAt: url, size: CGSize(width: size, height: size), scale: scale, representationTypes: .thumbnail)
        let image = await withCheckedContinuation { (continuation: CheckedContinuation<NSImage?, Never>) in
            QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { representation, _ in
                continuation.resume(returning: representation?.type == .thumbnail ? representation?.nsImage : nil)
            }
        }
        if let image { cache[key, default: [:]][Int(size)] = image } else { iconOnly.insert(key) }
        return image
    }
}

/// A file's Quick Look thumbnail at `size`, or its icon while loading and when
/// there is none (folders always show their icon).
struct FileThumbnailView: View {
    let model: FilesModel
    let row: FileEntry
    let size: CGFloat
    @Environment(\.displayScale) private var scale
    /// Bumped when a thumbnail arrives in the cache.
    @State private var loaded = 0

    private var key: FileThumbnails.Key {
        FileThumbnails.Key(
            rootID: model.configuration.rootID, path: model.relative(row.name), modified: row.modified)
    }

    /// Below 128 pt a text file's thumbnail is an unreadable white page, so
    /// only images use one there; everything else shows its colored icon.
    private var usesThumbnail: Bool {
        !row.isDirectory && (size >= 128 || FileKindGroup(row) == .image)
    }

    var body: some View {
        let key = key
        Group {
            if usesThumbnail, loaded >= 0, let image = FileThumbnails.nearest(key, size: size) {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: max(2, size * 0.04), style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 2, y: 1)
            } else {
                FileIconView(model, name: row.name, isDirectory: row.isDirectory, size: size * 0.8)
            }
        }
        .frame(width: size, height: size)
        .task(id: Request(key: key, size: size)) {
            guard usesThumbnail, FileThumbnails.cached(key, size: size) == nil, !FileThumbnails.hasNone(key)
            else { return }
            let url = try? model.provider.localURL(key.path)
            if await FileThumbnails.load(key, url: url, size: size, scale: scale) != nil { loaded += 1 }
        }
    }

    private struct Request: Hashable {
        let key: FileThumbnails.Key
        let size: CGFloat
    }
}
