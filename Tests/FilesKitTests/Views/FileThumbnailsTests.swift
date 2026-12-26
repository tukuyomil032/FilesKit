// SPDX-License-Identifier: MIT

import AppKit
import Foundation
import Testing

@testable import FilesKit

@Suite("FileThumbnails")
@MainActor
struct FileThumbnailsTests {
    private func key(_ path: String = "a.png", modified: Double = 100) -> FileThumbnails.Key {
        FileThumbnails.Key(rootID: UUID().uuidString, path: path, modified: Date(timeIntervalSince1970: modified))
    }

    @Test func anEditedFileHasAnotherKey() {
        let old = key()
        let edited = FileThumbnails.Key(
            rootID: old.rootID, path: old.path, modified: old.modified.addingTimeInterval(1))
        #expect(old != edited)
    }

    @Test(arguments: [(64, 64), (70, 64), (100, 128), (96, 128), (500, 128), (10, 64)])
    func theClosestSizeIsShownAndTheLargerOfTwoAsClose(size: Int, expected: Int) {
        #expect(FileThumbnails.nearestSize(to: size, among: [128, 64]) == expected)
    }

    @Test func noSizesHaveNoNearest() {
        #expect(FileThumbnails.nearestSize(to: 64, among: []) == nil)
    }

    @Test func aLoadedThumbnailIsNearestForOtherSizes() async throws {
        let root = try TestDirectory.make("thumbnail")
        let url = root.appending(path: "a.png")
        let bitmap = try #require(
            NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: 32, pixelsHigh: 32, bitsPerSample: 8, samplesPerPixel: 4,
                hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0))
        try #require(bitmap.representation(using: .png, properties: [:])).write(to: url)
        let key = key()
        let image = await FileThumbnails.load(key, url: url, size: 64, scale: 1)
        // A machine without Quick Look's image generator has only the icon.
        guard let image else { return #expect(FileThumbnails.hasNone(key)) }
        #expect(FileThumbnails.cached(key, size: 64) === image)
        #expect(FileThumbnails.cached(key, size: 128) == nil)
        #expect(FileThumbnails.nearest(key, size: 128) === image)
    }

    @Test func aFileThatIsNotOnThisMacDoesNotPopulateTheCache() async {
        let key = key()
        #expect(await FileThumbnails.load(key, url: nil, size: 64, scale: 1) == nil)
        #expect(FileThumbnails.nearest(key, size: 64) == nil)
        // The file may arrive later.
        #expect(!FileThumbnails.hasNone(key))
    }
}
