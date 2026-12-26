// SPDX-License-Identifier: MIT

import AppKit
import Testing

@testable import FilesKit

@Suite("FilesToolbarCatalog")
@MainActor
struct FilesToolbarCatalogTests {
    private let catalog = FilesToolbarCatalog(strings: TestModel.strings())

    /// Every button either toolbar can hold, and search.
    nonisolated static let buttons = Array(
        Set(ToolbarLayout.allItems + ToolbarLayout.finderItems).subtracting(["flex"])
    ).sorted()

    @Test(arguments: buttons)
    func everyButtonHasARealSymbol(id: String) {
        let symbol = catalog.symbol(id)
        #expect(symbol != "questionmark", "\(id) is not in the catalog")
        #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(id): \(symbol)")
    }

    /// arrow.forward.folder only exists from macOS 26; macOS 15 gets a folder instead of no icon.
    @Test func moveUsesASymbolThisMacHas() {
        let symbol = FilesToolbarCatalog.moveSymbol
        #expect(NSImage(systemSymbolName: symbol, accessibilityDescription: nil) != nil, "\(symbol)")
        #expect(catalog.symbol("move") == symbol)
        if #available(macOS 26, *) {
            #expect(symbol == "arrow.forward.folder")
        } else {
            #expect(symbol == "folder")
        }
    }

    @Test(arguments: buttons)
    func everyButtonHasATranslatedTitle(id: String) {
        let title = catalog.title(id)
        #expect(title != id, "\(id) has no title key")
        #expect(!title.hasPrefix("native.") && !title.hasPrefix("files."), "\(id): \(title) has no text")
    }

    @Test func unknownIDsFallBackToThemselvesAndAQuestionMark() {
        #expect(catalog.title("nope") == "nope")
        #expect(catalog.symbol("nope") == "questionmark")
    }

    @Test func viewModeButtonsShareTheViewModesSymbols() {
        for mode in FilesViewMode.allCases {
            #expect(catalog.symbol(mode.rawValue) == mode.symbol)
        }
    }

    @Test func copyAndCopyPathLookDifferent() {
        #expect(catalog.symbol("copy") != catalog.symbol("copyPath"))
        #expect(catalog.symbol("copy") != catalog.symbol("paste"))
    }

    @Test func symbolsAreDistinctExceptForTheViewMenu() {
        let symbols = Self.buttons.map(catalog.symbol)
        #expect(Set(symbols).count == symbols.count)
    }
}
