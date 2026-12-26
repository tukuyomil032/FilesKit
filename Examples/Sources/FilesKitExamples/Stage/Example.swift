// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

/// One picture or film in docs/images: a view from the guides, and what the
/// pointer does to it.
@MainActor
struct Example {
    let name: String
    /// The size of the window in the picture.
    let size: CGSize
    /// Length of the film in seconds; nil for a still picture.
    let duration: Double?
    /// The room around the window.
    let margin: CGFloat
    /// Makes the view for the sample folder at the URL.
    let view: @MainActor (URL) throws -> AnyView
    let play: @MainActor (Hand) async -> Void

    init(
        _ name: String, width: CGFloat = 780, height: CGFloat = 460, duration: Double? = nil,
        margin: CGFloat = 26, @ViewBuilder view: @escaping @MainActor (URL) throws -> some View,
        play: @escaping @MainActor (Hand) async -> Void = { _ in }
    ) {
        self.name = name
        size = CGSize(width: width, height: height)
        self.duration = duration
        self.margin = margin
        self.view = { AnyView(try view($0)) }
        self.play = play
    }

    static let all: [Example] =
        start + embedding + views + toolbar + opening + icons + feedback + preferences + fileSources + operations
}

/// A model of the sample folder, for the examples that show a view of one,
/// opened at `path` once the root has been listed.
@MainActor
func sampleModel(
    at folder: URL, path: [String] = [], view: FilesViewMode = .list, prepare: (FilesModel) -> Void = { _ in }
) throws -> FilesModel {
    let configuration = FilesConfiguration(rootID: "sample", rootTitle: { folder.lastPathComponent })
    let model = FilesModel(provider: try LocalFileSystem(root: folder), configuration: configuration)
    UserDefaults.standard.set(view.rawValue, forKey: FilesPreferences().defaultViewKey)
    prepare(model)
    if !path.isEmpty {
        Task {
            await model.reload()
            model.navigate(to: path)
        }
    }
    return model
}
