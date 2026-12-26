// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FilesToolbarEditor")
@MainActor
struct FilesToolbarEditorTests {
    private let strings = TestModel.strings()
    private var catalog: FilesToolbarCatalog { FilesToolbarCatalog(strings: strings) }

    @Test func spaceAndTheFlexibleSpaceAreSpaces() {
        #expect(FilesToolbarEditor.isSpace(ToolbarLayout.spaceToken))
        #expect(FilesToolbarEditor.isSpace(ToolbarLayout.flexToken))
        #expect(!FilesToolbarEditor.isSpace("trash"))
        // A placed space ("space-1") is the bar's, not the palette's.
        #expect(!FilesToolbarEditor.isSpace("space-1"))
    }

    @Test func spacesHaveTheirOwnTitles() {
        #expect(
            FilesToolbarEditor.title(ToolbarLayout.spaceToken, catalog: catalog) == strings("native.files.toolbarSpace")
        )
        #expect(
            FilesToolbarEditor.title(ToolbarLayout.flexToken, catalog: catalog)
                == strings("native.files.toolbarFlexibleSpace"))
    }

    @Test func buttonsUseTheCatalogsTitle() {
        #expect(FilesToolbarEditor.title("trash", catalog: catalog) == catalog.title("trash"))
    }

}
