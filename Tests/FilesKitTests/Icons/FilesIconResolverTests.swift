// SPDX-License-Identifier: MIT

import AppKit
import Testing

@testable import FilesKit

@Suite("FilesIconResolver")
@MainActor
struct FilesIconResolverTests {
    @Test func appNamesTakePrecedenceOverCatalogNames() {
        let resolver = FilesIconResolver(iconName: { name, isDirectory in
            name == "custom" && !isDirectory ? "app-file" : nil
        })

        #expect(resolver.resolvedName(for: "custom", isDirectory: false) == "app-file")
        #expect(resolver.resolvedName(for: "sample.txt", isDirectory: false) == "document")
        #expect(resolver.resolvedName(for: "plugins", isDirectory: true) == "folder-plugin")
    }

    @Test func appImagesTakePrecedenceOverBundledImages() {
        let appImage = NSImage(size: NSSize(width: 16, height: 16))
        let resolver = FilesIconResolver(
            iconName: { _, _ in "document" },
            image: { $0 == "document" ? appImage : nil }
        )

        #expect(resolver.resolvedImage(for: "sample.txt", isDirectory: false) === appImage)
    }

    @Test func bundledImagesAreUsedWhenTheAppHasNoImage() {
        let resolver = FilesIconResolver()
        let expected = FileIconImages.image(named: "document")

        #expect(resolver.resolvedImage(for: "sample.txt", isDirectory: false) === expected)
    }
}
