// SPDX-License-Identifier: MIT

import AppKit
import Testing

@testable import FilesKit

@Suite("FilesQuickLook")
@MainActor
struct FilesQuickLookTests {
    @Test func initialStateIsEmptyAndInvalidIndicesReturnNil() {
        let preview = FilesQuickLook()
        #expect(preview.itemCount == 0)
        #expect(preview.numberOfPreviewItems(in: nil) == 0)
        #expect(preview.previewPanel(nil, previewItemAt: -1) == nil)
        #expect(preview.previewPanel(nil, previewItemAt: 0) == nil)
    }

    @Test func refreshRequiresTheSameModelAndUsesVisibleSelectionOrder() async throws {
        let (model, root) = try TestModel.make("quicklook")
        let firstURL = try TestDirectory.write("a", to: "a.txt", in: root)
        let secondURL = try TestDirectory.write("b", to: "b.txt", in: root)
        await model.reload()
        model.selection = ["b.txt", "a.txt", "missing.txt"]
        let preview = FilesQuickLook()
        preview.refresh(model)
        #expect(preview.itemCount == 0)
        preview.model = model
        preview.refresh(model)
        #expect(preview.urls == [firstURL, secondURL])
        #expect(preview.numberOfPreviewItems(in: nil) == 2)
        #expect((preview.previewPanel(nil, previewItemAt: 1) as? NSURL) == secondURL as NSURL)
        #expect(preview.previewPanel(nil, previewItemAt: 2) == nil)
        let other = try TestModel.make("quicklook-other").model
        preview.refresh(other)
        #expect(preview.urls == [firstURL, secondURL])
        model.selection = []
        preview.refresh(model)
        #expect(preview.itemCount == 0)
    }

    @Test func arrowEventsMoveSelectionAndOtherEventsAreIgnored() async throws {
        let (model, root) = try TestModel.make("quicklook-keys")
        try TestDirectory.write("a", to: "a.txt", in: root)
        try TestDirectory.write("b", to: "b.txt", in: root)
        await model.reload()
        model.selection = ["a.txt"]
        model.selectionAnchor = "a.txt"
        let preview = FilesQuickLook()
        preview.model = model
        func event(_ code: UInt16, type: NSEvent.EventType = .keyDown) throws -> NSEvent {
            try #require(
                NSEvent.keyEvent(
                    with: type, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0, context: nil,
                    characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: code))
        }
        #expect(preview.previewPanel(nil, handle: try event(125)))
        #expect(model.selection == ["b.txt"])
        #expect(preview.previewPanel(nil, handle: try event(126)))
        #expect(model.selection == ["a.txt"])
        #expect(preview.previewPanel(nil, handle: try event(124)))
        #expect(model.selection == ["b.txt"])
        #expect(preview.previewPanel(nil, handle: try event(123)))
        #expect(model.selection == ["a.txt"])
        #expect(!preview.previewPanel(nil, handle: try event(49)))
        #expect(!preview.previewPanel(nil, handle: try event(125, type: .keyUp)))
        preview.model = nil
        #expect(!preview.previewPanel(nil, handle: try event(125)))
    }
}
