// SPDX-License-Identifier: MIT

import AppKit
import Testing

@testable import FilesKit

@Suite("FileIconImages")
@MainActor
struct FileIconImagesTests {
    static var catalogNames: Set<String> {
        Set(FileIconCatalog.folders.values)
            .union(FileIconCatalog.files.values)
            .union(FileIconCatalog.extensions.values)
            .union([FileIconCatalog.plainFolder, FileIconCatalog.plainFile])
    }

    @Test func everyCatalogIconLoadsFromTheFilesKitBundle() {
        let missing = Self.catalogNames.filter { FileIconImages.image(named: $0) == nil }
        #expect(missing.isEmpty, "missing SVGs: \(missing.sorted())")
    }

    @Test func everyBundledSVGIsReadable() throws {
        let folder = try #require(
            FilesKitResources.bundle.resourceURL?.appendingPathComponent("MaterialIcons", isDirectory: true)
        )
        let files = try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "svg" }
        #expect(!files.isEmpty)
        for file in files {
            #expect(NSImage(contentsOf: file) != nil, "\(file.lastPathComponent)")
        }
    }

    @Test func aMissingIconIsNilEveryTime() {
        #expect(FileIconImages.image(named: "no-such-icon") == nil)
        #expect(FileIconImages.image(named: "no-such-icon") == nil)
    }
}
