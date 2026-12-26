# 通知と確認

FilesKitは、名前を聞き、ゴミ箱へ移す前に確認し、失敗したら知らせます。表示には、アラートか、アプリに合わせた自作のダイアログを使います。

[APIリファレンス（英語）](../../api/feedback.md) · [English](../../guides/feedback.md)

## 何も書かないときの表示

![名前の変更でアラートが開き、名前が選ばれている](../../images/feedback-standard.webp)

質問とエラーは、ブラウザのウィンドウにシートで出ます。短い通知は下に出て、自然に消えます。

![フォルダを圧縮すると、新しいファイルの横に「Created Photos.zip」と出る](../../images/feedback-activity.webp)

実行中の処理は、ファイルの横に小さく出ます。これは`FilesFeedback`とは別の表示なので、自作のダイアログを使っても残ります。内容は`model.activity`で、実行中かどうかは`model.isBusy`で分かります。

## 自作のダイアログを使う

![ゴミ箱への移動の確認が、ブラウザの中央にカードで出る](../../images/feedback-custom.webp)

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

- `FilesFeedback`に準拠したオブジェクトを`model.feedback`に入れます。モデルがそのオブジェクトを保持し、すべての通知と質問を渡します。
- キャンセルされたら、`false`か`nil`を返します。何も変わりません。
- `isDanger`は、何かがなくなる操作の印です。Returnキーで実行できないようにしてください。
- `selectsBaseName`のときは、入力欄を開いたときに拡張子を除いた名前を選択します。
- 文章は、ブラウザの[言語](preferences.md#アプリの言語に合わせる)で届きます。

ファイル操作は、答えが返るまで待ちます。先に次の質問が来たときも含めて、どの質問にもちょうど1回だけ答えてください。

## 良い例と悪い例

### すべての質問に答える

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

通知を消す方法のように見えます。しかし、新規作成と名前の変更には名前が届かず、ゴミ箱には許可が届かないので、どれも動きません。エラーも表示されなくなります。自作のダイアログが要らなければ、`feedback`は`nil`のままにしてください。
