// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FileDrag")
struct FileDragTests {
    @Test func payloadsRoundTripFileNames() {
        for name in ["world.dat", "folder with spaces", "日本語.txt"] {
            #expect(FileDrag.name(from: FileDrag.payload(name)) == name)
        }
    }

    @Test func payloadUsesTheFilesKitPrefixAndKeepsEmptyNames() {
        #expect(FileDrag.payload("README.md") == "fileskit-entry:README.md")
        #expect(FileDrag.payload("") == "fileskit-entry:")
        #expect(FileDrag.name(from: "fileskit-entry:") == "")
    }

    @Test func textFromOutsideTheFilesViewIsNotAFileEntry() {
        #expect(FileDrag.name(from: "world.dat") == nil)
        #expect(FileDrag.name(from: "mcvector-file-entry:world.dat") == nil)
        #expect(FileDrag.name(from: "fileskit-entry-other:world.dat") == nil)
    }
}
