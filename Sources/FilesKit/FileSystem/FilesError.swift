// SPDX-License-Identifier: MIT

import Foundation

/// Why a file operation failed.
public struct FilesError: Error, Hashable, Sendable {
    /// The category of a failed file operation.
    public enum Code: String, CaseIterable, Sendable {
        /// The name is taken.
        case alreadyExists
        /// The name is empty, too long, or has characters that are not allowed.
        case invalidName
        /// Too many files, too many bytes, or too deep.
        case tooLarge
        /// A source is not a plain file or folder, or changed while it was read.
        case invalidSource
        /// The archive is damaged, encrypted, or holds entries that are not allowed.
        case invalidArchive
        /// The path leaves the root or goes through a symbolic link.
        case unsafePath
        /// The requested entry or path does not exist.
        case notFound
        /// The operation exceeded its allowed time.
        case timedOut
        /// The operation was cancelled.
        case cancelled
        /// Anything else, such as a permission or disk error.
        case failed
    }

    /// The operation's failure category.
    public var code: Code
    /// Text for the user that replaces FilesKit's own, already in the app's language.
    public var message: String?
    /// English detail for logs and `errorDescription`; FilesKit's UI localizes `code` instead.
    public var detail: String

    /// Creates an error; by default, FilesKit's UI shows localized code text without custom message or detail.
    public init(_ code: Code, message: String? = nil, detail: String = "") {
        self.code = code
        self.message = message
        self.detail = detail
    }
}

extension FilesError: LocalizedError {
    /// The custom message, or the detail and code when no custom message was supplied.
    public var errorDescription: String? { message ?? (detail.isEmpty ? code.rawValue : detail) }
}
