// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FilesModel+Capabilities")
@MainActor
struct FilesModelCapabilitiesTests {
    private static let changing = [
        "new", "rename", "duplicate", "move", "paste", "newFolderWithSelection", "trash", "undo", "compress", "extract",
    ]
    private static let local = ["finder", "copy", "share", "quicklook", "openWith"]
    private static let always = ["back", "icons", "group", "favorites", "info", "copyPath", "hidden", "reload"]

    @Test func aLocalFolderCanDoEverything() throws {
        let model = try TestModel.make().model
        for id in Self.changing + Self.local + Self.always { #expect(model.supports(id), "\(id)") }
    }

    @Test func aProviderThatOnlyListsLeavesBrowsing() {
        let model = TestModel.over(ListingOnlyProvider())
        for id in Self.changing + Self.local { #expect(!model.supports(id), "\(id)") }
        for id in Self.always { #expect(model.supports(id), "\(id)") }
    }

    @Test func commandsFollowTheProvider() {
        let model = TestModel.over(ListingOnlyProvider(entries: [TestModel.row("a")]))
        model.selection = ["a"]
        #expect(!FilesCommands.isEnabled(.newFolderWithSelection, model))
        #expect(!FilesCommands.isEnabled(.pasteMove, model))
    }
}
