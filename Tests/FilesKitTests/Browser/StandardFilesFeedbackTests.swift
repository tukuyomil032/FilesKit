// SPDX-License-Identifier: MIT

import AppKit
import SwiftUI
import Testing

@testable import FilesKit

@Suite("StandardFilesFeedback")
@MainActor
struct StandardFilesFeedbackTests {
    private let feedback = StandardFilesFeedback(strings: TestModel.strings(), toastDuration: .milliseconds(50))

    @Test func aNoticeGoesAwayByItself() async throws {
        feedback.show(FilesToast(.info, "Done"))
        #expect(feedback.toast?.title == "Done")
        for _ in 0..<100 where feedback.toast != nil { try await Task.sleep(for: .milliseconds(20)) }
        #expect(feedback.toast == nil)
    }

    @Test func aDangerousConfirmationIsNotTheDefaultButton() {
        let alert = feedback.alert(
            for: FilesConfirmation(title: "Delete?", description: "Gone", confirmLabel: "Delete", isDanger: true))
        #expect(alert.messageText == "Delete?")
        #expect(alert.informativeText == "Gone")
        #expect(alert.buttons.map(\.title) == ["Delete", "Cancel"])
        #expect(alert.buttons[0].keyEquivalent.isEmpty)
        #expect(alert.buttons[0].hasDestructiveAction)
        #expect(alert.buttons[1].keyEquivalent == "\u{1b}")
    }

    @Test func aPlainConfirmationIsTheDefaultButton() {
        let alert = feedback.alert(for: FilesConfirmation(title: "Move?", confirmLabel: "Move"))
        #expect(alert.buttons[0].keyEquivalent == "\r")
    }

    @Test func aPromptStartsWithItsValue() {
        let (alert, field) = feedback.alert(
            for: FilesPrompt(title: "Rename", label: "Name", defaultValue: "a.yml", confirmLabel: "Rename"))
        #expect(alert.accessoryView === field)
        #expect(field.stringValue == "a.yml")
        #expect(alert.buttons.map(\.title) == ["Rename", "Cancel"])
    }

    @Test(arguments: [("a.yml", 1), ("archive.tar.gz", 11), (".env", 4), ("README", 6), ("世界.zip", 2)])
    func aRenameSelectsTheNameWithoutItsExtension(name: String, length: Int) {
        #expect(StandardFilesFeedback.baseNameRange(of: name) == NSRange(location: 0, length: length))
    }

    @Test func withoutAWindowNothingIsAskedOrDone() async {
        #expect(await feedback.ask(FilesConfirmation(title: "", confirmLabel: "")) == false)
        #expect(await feedback.ask(FilesPrompt(title: "", label: "", confirmLabel: "")) == nil)
    }

    @Test(arguments: [NSApplication.ModalResponse.alertFirstButtonReturn, .alertSecondButtonReturn])
    func aPromptIsASheetThatReturnsItsText(response: NSApplication.ModalResponse) async throws {
        let window = Self.hiddenWindow()
        feedback.window = window
        let answer = Task {
            await feedback.ask(
                FilesPrompt(
                    title: "Rename", label: "Name", defaultValue: "a.yml", confirmLabel: "Rename",
                    selectsBaseName: true))
        }
        for _ in 0..<1000 where window.attachedSheet == nil { try await Task.sleep(for: .milliseconds(10)) }
        let sheet = try #require(window.attachedSheet)
        try await Task.sleep(for: .milliseconds(50))
        let editor = try #require(sheet.firstResponder as? NSTextView)
        #expect(editor.selectedRange() == NSRange(location: 0, length: 1))
        editor.insertText(" b", replacementRange: editor.selectedRange())
        window.endSheet(sheet, returnCode: response)
        #expect(await answer.value == (response == .alertFirstButtonReturn ? "b.yml" : nil))
    }

    /// The system can give the field its focus after the sheet is up.
    @Test func thePromptKeepsItsSelectionWhenTheFieldGetsTheFocusAgain() async throws {
        let window = Self.hiddenWindow()
        feedback.window = window
        let answer = Task {
            await feedback.ask(
                FilesPrompt(
                    title: "Rename", label: "Name", defaultValue: "a.yml", confirmLabel: "Rename",
                    selectsBaseName: true))
        }
        while window.attachedSheet == nil { try await Task.sleep(for: .milliseconds(10)) }
        let sheet = try #require(window.attachedSheet)
        let field = try #require((sheet.firstResponder as? NSTextView)?.delegate as? NSTextField)
        sheet.makeFirstResponder(nil)
        sheet.makeFirstResponder(field)
        #expect(field.currentEditor()?.selectedRange == NSRange(location: 0, length: 1))
        field.selectText(nil)
        #expect(field.currentEditor()?.selectedRange == NSRange(location: 0, length: 1))
        window.endSheet(sheet, returnCode: .alertSecondButtonReturn)
        #expect(await answer.value == nil)
    }

    /// Not on screen, so the test takes no focus.
    private static func hiddenWindow() -> NSWindow {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 700, height: 400), styleMask: [.titled], backing: .buffered,
            defer: false)
        window.isReleasedWhenClosed = false
        window.alphaValue = 0
        return window
    }

    /// Without its window the browser would ask nothing, and Rename would do nothing.
    @Test func aBrowserInAWindowKnowsIt() async throws {
        let model = TestModel.over(ListingOnlyProvider())
        let window = Self.hiddenWindow()
        let content = NSHostingController(rootView: FilesBrowser(model: model))
        content.sceneBridgingOptions = [.all]
        window.contentViewController = content
        window.layoutIfNeeded()
        // Long enough for the views to settle: the window was forgotten again after a moment.
        try await Task.sleep(for: .milliseconds(300))
        let standard = try #require(model.standardFeedback)
        #expect(standard.window === window)
    }

    @Test func theAppsOwnFeedbackComesFirst() throws {
        let model = TestModel.over(ListingOnlyProvider())
        #expect(model.messages == nil)
        model.standardFeedback = feedback
        #expect(model.messages === feedback)
        let own = RecordingFilesFeedback()
        model.feedback = own
        #expect(model.messages === own)
    }
}
