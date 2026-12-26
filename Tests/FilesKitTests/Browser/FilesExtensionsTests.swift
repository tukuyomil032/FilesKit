// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FilesExtensions")
@MainActor
struct FilesExtensionsTests {
    @Test func anActionNeedsASelectionUnlessToldOtherwise() {
        let action = FilesAction(id: "check", title: "Check", symbol: "checkmark", run: { _ in })
        #expect(!action.isEnabled([]))
        #expect(action.isEnabled([TestModel.row("a.yml")]))
    }

    @Test func reservedIDsAreFilesKitsButtons() {
        #expect(FilesAction.reservedIDs.contains("trash"))
        #expect(FilesAction.reservedIDs.contains("flex"))
        #expect(!FilesAction.reservedIDs.contains("validate"))
    }

    @Test func theCatalogKnowsAddedActions() {
        let action = FilesAction(id: "check", title: "Check", symbol: "checkmark", run: { _ in })
        let catalog = FilesToolbarCatalog(strings: TestModel.strings(), actions: [action])
        #expect(catalog.title("check") == "Check")
        #expect(catalog.symbol("check") == "checkmark")
        #expect(catalog.action("check")?.id == "check")
        #expect(catalog.action("trash") == nil)
        #expect(FilesToolbarCatalog(strings: TestModel.strings()).title("check") == "check")
    }
}
