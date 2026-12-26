// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

// docs:begin feedback-custom
@MainActor
@Observable
final class CardFeedback: FilesFeedback {
    struct Question {
        let title: String
        let button: String
        let hasField: Bool
        /// Called once, with nil for Cancel.
        let answer: (String?) -> Void
    }

    private(set) var question: Question?
    private(set) var notice: FilesToast?
    var text = ""

    func show(_ toast: FilesToast) { notice = toast }

    func showError(_ title: String, message: String?) {
        notice = FilesToast(.error, [title, message].compactMap(\.self).joined(separator: ": "))
    }

    func ask(_ confirmation: FilesConfirmation) async -> Bool {
        await ask(confirmation.title, button: confirmation.confirmLabel, hasField: false) != nil
    }

    func ask(_ prompt: FilesPrompt) async -> String? {
        text = prompt.defaultValue
        return await ask(prompt.title, button: prompt.confirmLabel, hasField: true)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func ask(_ title: String, button: String, hasField: Bool) async -> String? {
        // A second question cancels the first: every question must be answered.
        question?.answer(nil)
        return await withCheckedContinuation { continuation in
            question = Question(title: title, button: button, hasField: hasField) { answer in
                self.question = nil
                continuation.resume(returning: answer)
            }
        }
    }
}

struct CardFeedbackBrowser: View {
    let model: FilesModel
    @State private var feedback = CardFeedback()

    var body: some View {
        FilesBrowser(model: model)
            .onAppear { model.feedback = feedback }
            .overlay {
                if let question = feedback.question {
                    card(question).transition(.scale(scale: 0.9).combined(with: .opacity))
                }
            }
            .overlay(alignment: .top) {
                if let notice = feedback.notice { Text(notice.title).padding() }
            }
            .animation(.snappy, value: feedback.question != nil)
    }

    private func card(_ question: CardFeedback.Question) -> some View {
        VStack(spacing: 14) {
            Text(question.title).font(.headline)
            if question.hasField { TextField("Name", text: $feedback.text) }
            HStack {
                Button("Cancel") { question.answer(nil) }
                Button(question.button) { question.answer(feedback.text) }.buttonStyle(.borderedProminent)
            }
        }
        .padding(20)
        .frame(width: 300)
        .background(.regularMaterial, in: .rect(cornerRadius: 18))
        .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(.separator) }
        .shadow(radius: 24, y: 8)
    }
}
// docs:end feedback-custom

// docs:begin feedback-bad
@MainActor
final class SilentFilesFeedback: FilesFeedback {
    func show(_ toast: FilesToast) {}
    func ask(_ request: FilesConfirmation) async -> Bool { false }
    func ask(_ request: FilesPrompt) async -> String? { nil }
    func showError(_ title: String, message: String?) {}
}

@MainActor
func hideEveryFileMessage(on model: FilesModel) {
    model.feedback = SilentFilesFeedback()
}
// docs:end feedback-bad

extension Example {
    static let feedback: [Example] = [
        Example("feedback-standard", duration: 6) { folder in
            FilesBrowser(model: try sampleModel(at: folder))
        } play: { hand in
            await hand.wait(0.3)
            await hand.select("route.task")
            await hand.wait(0.3)
            await hand.click("Rename")
            await hand.wait(0.9)
            await hand.type("coast")
            await hand.wait(0.4)
            await hand.clickControl("Rename")
            await hand.wait(0.8)
            await hand.rest()
        },
        Example("feedback-activity", duration: 5) { folder in
            FilesBrowser(model: try sampleModel(at: folder))
        } play: { hand in
            await hand.wait(0.3)
            await hand.select("Photos")
            await hand.wait(0.3)
            await hand.click("Compress")
            await hand.wait(1.8)
            await hand.rest()
        },
        Example("feedback-custom", duration: 4.6) { folder in
            CardFeedbackBrowser(model: try sampleModel(at: folder))
        } play: { hand in
            await hand.wait(0.3)
            await hand.select("Documents")
            await hand.wait(0.3)
            await hand.click("Move to Trash")
            await hand.wait(1.1)
            await hand.click("Cancel")
            await hand.wait(0.6)
            await hand.rest()
        },
    ]
}
