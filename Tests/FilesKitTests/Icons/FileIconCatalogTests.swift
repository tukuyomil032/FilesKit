// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FileIconCatalog")
struct FileIconCatalogTests {
    @Test func everyFolderAliasUsesItsIcon() {
        for (name, icon) in FileIconCatalog.folders {
            #expect(FileIconCatalog.iconName(for: name, isDirectory: true) == icon)
        }
    }

    @Test func everyFileNameAndExtensionAliasUsesItsIcon() {
        for (name, icon) in FileIconCatalog.files {
            #expect(FileIconCatalog.iconName(for: name, isDirectory: false) == icon)
        }
        for (extensionName, icon) in FileIconCatalog.extensions {
            #expect(FileIconCatalog.iconName(for: "sample.\(extensionName)", isDirectory: false) == icon)
        }
    }

    @Test func lookupIsCaseInsensitiveAndChecksWholeNamesFirst() {
        #expect(FileIconCatalog.iconName(for: "PLUGINS", isDirectory: true) == "folder-plugin")
        #expect(FileIconCatalog.iconName(for: "PACKAGE.JSON", isDirectory: false) == "nodejs")
        #expect(FileIconCatalog.iconName(for: "sample.PROPERTIES", isDirectory: false) == "settings")
        #expect(FileIconCatalog.iconName(for: "sample.LOCK", isDirectory: false) == "lock")
    }

    @Test func directoryAndFileFallbacksStaySeparate() {
        #expect(FileIconCatalog.iconName(for: "unknown", isDirectory: true) == FileIconCatalog.plainFolder)
        #expect(FileIconCatalog.iconName(for: "unknown", isDirectory: false) == FileIconCatalog.plainFile)
        #expect(FileIconCatalog.iconName(for: "archive.unrecognized", isDirectory: false) == FileIconCatalog.plainFile)
        #expect(FileIconCatalog.iconName(for: "world", isDirectory: false) != FileIconCatalog.plainFolder)
    }
}
