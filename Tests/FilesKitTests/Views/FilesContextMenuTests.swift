// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

/// Which right-click items appear for the chosen entries.
@Suite("FilesContextMenu")
struct FilesContextMenuTests {
    let items = [TestModel.row("plugins", directory: true), TestModel.row("a.yml"), TestModel.row("w.zip")]

    @Test func singleIsOnlyForOneEntry() {
        #expect(FilesContextMenu.single(["a.yml"]) == "a.yml")
        #expect(FilesContextMenu.single(["a.yml", "w.zip"]) == nil)
        #expect(FilesContextMenu.single([]) == nil)
    }

    @Test func openWithIsForFilesAndFavoritesForFolders() {
        #expect(FilesContextMenu.isFile("a.yml", in: items))
        #expect(!FilesContextMenu.isFile("plugins", in: items))
        #expect(FilesContextMenu.isFolder("plugins", in: items))
        #expect(!FilesContextMenu.isFolder("a.yml", in: items))
    }

    @Test func anEntryNotInTheListingIsNeither() {
        #expect(!FilesContextMenu.isFile("gone.txt", in: items))
        #expect(!FilesContextMenu.isFolder("gone", in: items))
    }

    @Test func extractNeedsEveryEntryToBeAZip() {
        #expect(FilesContextMenu.canExtract(["w.zip"]))
        #expect(FilesContextMenu.canExtract(["w.zip", "b.ZIP"]))
        #expect(!FilesContextMenu.canExtract(["w.zip", "a.yml"]))
        #expect(!FilesContextMenu.canExtract([]))
    }

    @Test func revealShowsTheFirstByName() {
        #expect(FilesContextMenu.revealTarget(["a.yml"]) == "a.yml")
        #expect(FilesContextMenu.revealTarget(["w.zip", "b.yml", "plugins"]) == "b.yml")
    }

}
