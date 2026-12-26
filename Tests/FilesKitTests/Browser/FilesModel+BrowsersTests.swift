// SPDX-License-Identifier: MIT

import Foundation
import SwiftUI
import Testing

@testable import FilesKit

/// Two browsers of one model, as while an app cross-fades its screens.
@Suite("FilesModel+Browsers")
@MainActor
struct FilesModelBrowsersTests {
    private let model = TestModel.over(ListingOnlyProvider())
    private let old = UUID()
    private let new = UUID()

    private func editor(_ id: UUID) -> Binding<Bool> {
        model.inFrontBrowser(
            id, Binding(get: { model.isCustomizingToolbar }, set: { model.isCustomizingToolbar = $0 }),
            closed: false)
    }

    @Test func onlyTheNewestBrowserOpensTheEditor() {
        model.browserAppeared(old)
        model.isCustomizingToolbar = true
        #expect(editor(old).wrappedValue)
        model.browserAppeared(new)
        #expect(!editor(old).wrappedValue && editor(new).wrappedValue)
    }

    @Test func theLeavingBrowserDoesNotCloseTheOthersEditor() {
        model.browserAppeared(old)
        model.browserAppeared(new)
        model.isCustomizingToolbar = true
        editor(old).wrappedValue = false
        model.browserDisappeared(old)
        #expect(model.isCustomizingToolbar && editor(new).wrappedValue)
        editor(new).wrappedValue = false
        #expect(!model.isCustomizingToolbar)
    }

    @Test func theEditorClosesWithTheLastBrowser() {
        model.browserAppeared(old)
        model.isCustomizingToolbar = true
        model.browserDisappeared(old)
        #expect(!model.isCustomizingToolbar)
    }

    @Test func theRemainingBrowserTakesOver() {
        model.browserAppeared(old)
        model.browserAppeared(new)
        model.isCustomizingToolbar = true
        model.browserDisappeared(new)
        #expect(editor(old).wrappedValue)
    }
}
