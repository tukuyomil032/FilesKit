// SPDX-License-Identifier: MIT

import Foundation

@testable import FilesKit

@MainActor
final class RecordingFilesFeedback: FilesFeedback {
    private(set) var toasts: [FilesToast] = []
    private(set) var errors: [(title: String, message: String?)] = []
    private(set) var prompts: [FilesPrompt] = []
    private(set) var confirmations: [FilesConfirmation] = []
    var promptResponse: String?
    var confirmationResponse = false
    var promptHandler: ((FilesPrompt) async -> String?)?
    var confirmationHandler: ((FilesConfirmation) async -> Bool)?

    func show(_ toast: FilesToast) {
        toasts.append(toast)
    }

    func ask(_ confirmation: FilesConfirmation) async -> Bool {
        confirmations.append(confirmation)
        if let confirmationHandler { return await confirmationHandler(confirmation) }
        return confirmationResponse
    }

    func ask(_ prompt: FilesPrompt) async -> String? {
        prompts.append(prompt)
        let response: String?
        if let promptHandler {
            response = await promptHandler(prompt)
        } else {
            response = promptResponse
        }
        return response?.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func showError(_ title: String, message: String?) {
        errors.append((title, message))
    }
}
