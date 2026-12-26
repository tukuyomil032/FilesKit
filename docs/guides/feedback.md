# Feedback

FilesKit asks for names, asks before it moves something to the Trash, and says when something fails. It does this with alerts, or in your app's own style.

[API reference](../api/feedback.md) · [日本語](../ja/guides/feedback.md)

## What you get without any code

![Rename opens an alert with the name selected](../images/feedback-standard.webp)

Questions and errors are sheets on the browser's window. Short messages show at the bottom and go away by themselves.

![Compressing a folder shows "Created Photos.zip" beside the new file](../images/feedback-activity.webp)

A running action has a small popover beside its file. That is not part of the feedback: it stays when you use your own. `model.activity` tells you about it, and `model.isBusy` whether one is running.

## Use your own dialogs

![The question about the Trash is a card in the middle of the browser](../images/feedback-custom.webp)

<!-- snippet: feedback-custom -->
```swift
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
```

- Set `model.feedback` to an object that conforms to `FilesFeedback`. The model holds on to it. It then gets every message and question.
- Return `false` or `nil` when people cancel. Nothing is changed then.
- `isDanger` marks a question about something that is taken away. Do not let Return confirm that one.
- With `selectsBaseName`, select the name without its extension when the field opens.
- The texts arrive in the browser's [language](preferences.md#follow-the-apps-language).

The files wait for your answer. Every question must be answered exactly once, also when the next one arrives first.

## Good and bad

### Answer every question

<!-- snippet: feedback-bad -->
```swift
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
```

This looks like a way to switch the messages off. But New and Rename get no name, and Trash gets no yes, so none of them does anything. Errors are lost too. If you do not want your own dialogs, leave `feedback` at `nil`.
