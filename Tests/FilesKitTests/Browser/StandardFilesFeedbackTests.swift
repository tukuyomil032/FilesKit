// SPDX-License-Identifier: MIT

import AppKit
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
