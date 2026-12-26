// SPDX-License-Identifier: MIT

import AppKit
import Testing

@testable import FilesKit

@Suite("FilesNewPopover")
@MainActor
struct FilesNewPopoverTests {
    @Test func theRowsAreNewFolderNewFileAndImport() {
        #expect(FilesNewPopover.Item.allCases == [.folder, .file, .importFiles])
    }

    @Test(arguments: FilesNewPopover.Item.allCases)
    func eachRowIsTranslatedAndHasItsSymbol(item: FilesNewPopover.Item) {
        #expect(TestModel.strings("ja")(item.titleKey) != item.titleKey, "\(item.titleKey)")
        #expect(NSImage(systemSymbolName: item.symbol, accessibilityDescription: nil) != nil, "\(item.symbol)")
    }

    @Test func eachRowLooksDifferent() {
        let items = FilesNewPopover.Item.allCases
        #expect(Set(items.map(\.titleKey)).count == items.count)
        #expect(Set(items.map(\.symbol)).count == items.count)
    }
}
