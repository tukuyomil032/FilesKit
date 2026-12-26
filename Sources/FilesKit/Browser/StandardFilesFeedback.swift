// SPDX-License-Identifier: MIT

import AppKit
import GlassKit
import Observation
import SwiftUI

/// How the Files view talks to the user when the app gives no `FilesFeedback`:
/// macOS alerts on the view's window, and a short notice at its bottom edge.
@MainActor
@Observable
final class StandardFilesFeedback: FilesFeedback {
    /// The notice on screen.
    private(set) var toast: FilesToast?
    @ObservationIgnored weak var window: NSWindow?
    @ObservationIgnored private var hideTask: Task<Void, Never>?
    private let strings: FilesStrings
    private let toastDuration: Duration

    init(strings: FilesStrings, toastDuration: Duration = .seconds(3)) {
        self.strings = strings
        self.toastDuration = toastDuration
    }

    func show(_ toast: FilesToast) {
        hideTask?.cancel()
        self.toast = toast
        let duration = toastDuration
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self?.toast = nil
        }
    }

    func ask(_ confirmation: FilesConfirmation) async -> Bool {
        guard let window else { return false }
        return await alert(for: confirmation).beginSheetModal(for: window) == .alertFirstButtonReturn
    }

    func ask(_ prompt: FilesPrompt) async -> String? {
        guard let window else { return nil }
        let (alert, field) = alert(for: prompt)
        let response = await withCheckedContinuation { continuation in
            alert.beginSheetModal(for: window) { continuation.resume(returning: $0) }
        }
        guard response == .alertFirstButtonReturn else { return nil }
        return field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func showError(_ title: String, message: String?) {
        guard let window else { return }
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = title
        alert.informativeText = message ?? ""
        alert.addButton(withTitle: strings("files.alert.ok"))
        alert.beginSheetModal(for: window)
    }

    // MARK: Alerts

    func alert(for confirmation: FilesConfirmation) -> NSAlert {
        let alert = NSAlert()
        alert.messageText = confirmation.title
        alert.informativeText = confirmation.description ?? ""
        let confirm = alert.addButton(withTitle: confirmation.confirmLabel)
        let cancel = alert.addButton(withTitle: strings("common.cancel"))
        cancel.keyEquivalent = "\u{1b}"
        if confirmation.isDanger {
            alert.alertStyle = .warning
            // Return must not destroy anything.
            confirm.hasDestructiveAction = true
            confirm.keyEquivalent = ""
        }
        return alert
    }

    func alert(for prompt: FilesPrompt) -> (NSAlert, NSTextField) {
        let alert = NSAlert()
        alert.messageText = prompt.title
        alert.informativeText = prompt.label
        let field = prompt.selectsBaseName ? BaseNameField() : NSTextField()
        field.stringValue = prompt.defaultValue
        field.placeholderString = prompt.placeholder
        field.setAccessibilityLabel(prompt.label)
        field.frame = NSRect(x: 0, y: 0, width: 260, height: 24)
        alert.accessoryView = field
        alert.window.initialFirstResponder = field
        alert.addButton(withTitle: prompt.confirmLabel)
        alert.addButton(withTitle: strings("common.cancel")).keyEquivalent = "\u{1b}"
        return (alert, field)
    }

    /// The name without its extension, as Finder selects it for a rename. A name
    /// that is only an extension (.gitignore) is selected whole.
    nonisolated static func baseNameRange(of name: String) -> NSRange {
        let base = (name as NSString).deletingPathExtension
        return NSRange(location: 0, length: (base as NSString).length)
    }
}

/// Selects the name without its extension each time it gets the focus. The system
/// can focus the field again after the alert is up, which selects everything.
private final class BaseNameField: NSTextField {
    override func becomeFirstResponder() -> Bool {
        guard super.becomeFirstResponder() else { return false }
        selectBaseName()
        return true
    }

    override func selectText(_ sender: Any?) {
        super.selectText(sender)
        selectBaseName()
    }

    private func selectBaseName() {
        currentEditor()?.selectedRange = StandardFilesFeedback.baseNameRange(of: stringValue)
    }
}

extension View {
    /// Gives `model` the standard alerts and notices while this view shows.
    func standardFilesFeedback(for model: FilesModel) -> some View {
        modifier(StandardFeedbackModifier(model: model))
    }
}

private struct StandardFeedbackModifier: ViewModifier {
    let model: FilesModel
    @State private var feedback: StandardFilesFeedback?

    func body(content: Content) -> some View {
        content
            .background {
                WindowReader { window in
                    // The reader this one replaces leaves the window last: its nil says nothing.
                    if let window { feedback?.window = window }
                }
                .id(feedback == nil)
            }
            .overlay(alignment: .bottom) {
                if let toast = feedback?.toast {
                    StandardToastView(toast: toast)
                        .padding(.bottom, 44)
                        .transition(.motionRise)
                }
            }
            .animation(Motion.spring, value: feedback?.toast)
            .onAppear {
                let standard = StandardFilesFeedback(strings: model.strings)
                feedback = standard
                model.standardFeedback = standard
            }
            .onDisappear {
                if model.standardFeedback === feedback { model.standardFeedback = nil }
            }
    }
}

private struct StandardToastView: View {
    let toast: FilesToast

    var body: some View {
        Label {
            Text(toast.title)
        } icon: {
            Image(systemName: symbol).foregroundStyle(color)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(.regularMaterial, in: Capsule())
        .overlay { Capsule().strokeBorder(.separator) }
        .allowsHitTesting(false)
    }

    private var symbol: String {
        switch toast.kind {
        case .success: "checkmark.circle.fill"
        case .info: "info.circle.fill"
        case .warning: "exclamationmark.triangle.fill"
        case .error: "xmark.octagon.fill"
        }
    }

    private var color: Color {
        switch toast.kind {
        case .success: .green
        case .info: .accentColor
        case .warning: .orange
        case .error: .red
        }
    }
}

/// Reports the window this view is in.
private struct WindowReader: NSViewRepresentable {
    let onChange: (NSWindow?) -> Void

    func makeNSView(context: Context) -> ReaderView { ReaderView(onChange: onChange) }

    func updateNSView(_ view: ReaderView, context: Context) {
        view.onChange = onChange
        onChange(view.window)
    }

    final class ReaderView: NSView {
        var onChange: (NSWindow?) -> Void

        init(onChange: @escaping (NSWindow?) -> Void) {
            self.onChange = onChange
            super.init(frame: .zero)
        }

        required init?(coder: NSCoder) { nil }

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            onChange(window)
        }
    }
}
