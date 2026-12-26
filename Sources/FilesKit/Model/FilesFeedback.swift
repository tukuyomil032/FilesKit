// SPDX-License-Identifier: MIT

/// How the Files view talks to the user. Implement it to show messages in the
/// app's own style.
@MainActor
public protocol FilesFeedback: AnyObject {
    /// A short message that goes away by itself.
    func show(_ toast: FilesToast)

    /// Returns true when the user agrees, false when they cancel.
    func ask(_ confirmation: FilesConfirmation) async -> Bool

    /// Returns the text without surrounding spaces, or nil when the user cancels.
    func ask(_ prompt: FilesPrompt) async -> String?

    /// A failure the user should read. Does not wait for them.
    func showError(_ title: String, message: String?)
}

/// A short status message shown by a `FilesFeedback` implementation.
public struct FilesToast: Hashable, Sendable {
    /// The kind of status message.
    public enum Kind: Hashable, Sendable {
        /// The action completed successfully.
        case success
        /// The message is informational.
        case info
        /// The action needs the user's attention.
        case warning
        /// The action failed.
        case error
    }

    /// How the message is presented.
    public var kind: Kind
    /// The short text shown to the user.
    public var title: String

    /// Creates a status message with the given kind and title.
    public init(_ kind: Kind, _ title: String) {
        self.kind = kind
        self.title = title
    }
}

/// A question that must be confirmed before a file action continues.
public struct FilesConfirmation: Hashable, Sendable {
    /// The question shown above the optional description.
    public var title: String
    /// Optional details about the action.
    public var description: String?
    /// The label on the button that proceeds.
    public var confirmLabel: String
    /// The action destroys something, so Cancel should be the default button.
    public var isDanger: Bool

    /// Creates a confirmation; `isDanger` is false by default and makes Cancel the default when true.
    public init(title: String, description: String? = nil, confirmLabel: String, isDanger: Bool = false) {
        self.title = title
        self.description = description
        self.confirmLabel = confirmLabel
        self.isDanger = isDanger
    }
}

/// A text question used for names and other short values.
public struct FilesPrompt: Hashable, Sendable {
    /// The prompt heading.
    public var title: String
    /// What the text field is for.
    public var label: String
    /// The initial text in the field.
    public var defaultValue: String
    /// Optional hint shown when the field is empty.
    public var placeholder: String?
    /// The label on the button that submits the value.
    public var confirmLabel: String
    /// Select the name without its extension when the prompt opens.
    public var selectsBaseName: Bool

    /// Creates a prompt, with an empty initial value and no base-name selection by default.
    public init(
        title: String, label: String, defaultValue: String = "", placeholder: String? = nil,
        confirmLabel: String, selectsBaseName: Bool = false
    ) {
        self.title = title
        self.label = label
        self.defaultValue = defaultValue
        self.placeholder = placeholder
        self.confirmLabel = confirmLabel
        self.selectsBaseName = selectsBaseName
    }
}
