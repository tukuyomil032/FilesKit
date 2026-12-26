// SPDX-License-Identifier: MIT

import FilesKit
import Foundation
import GlassKit
import Observation

/// The look every part shares, and one Files model per part, kept while
/// switching between them.
@MainActor
@Observable
final class PlaygroundState {
    var part: PlaygroundPart = .browser

    var isDark = true
    var reducesMotion = false
    var forcesFallback = false

    var iconSize = 32.0
    /// The file opened from the in-memory folder.
    var openedFile: OpenedFile?
    /// What the added action was last run on.
    var checkedNames: [String] = []

    @ObservationIgnored private var models: [PlaygroundPart: FilesModel] = [:]
    @ObservationIgnored private let sampleFolder: URL
    @ObservationIgnored private let viewMode: FilesViewMode?

    var appearance: GlassAppearance {
        GlassAppearance(forcesFallback: forcesFallback, slowdown: 1, reducesMotion: reducesMotion)
    }

    init(options: PlaygroundOptions = PlaygroundOptions(), sampleFolder: URL = SampleFolder.url) {
        if let part = options.part { self.part = part }
        isDark = !options.isLight
        forcesFallback = options.forcesFallback
        viewMode = options.viewMode
        self.sampleFolder = sampleFolder
    }

    /// The part's model, made the first time it is shown; nil when the sample
    /// folder cannot be written.
    func model(for part: PlaygroundPart) -> FilesModel? {
        if let model = models[part] { return model }
        guard let provider = provider(for: part) else { return nil }
        let model = FilesModel(provider: provider, configuration: configuration(for: part))
        if let viewMode { model.viewMode = viewMode }
        models[part] = model
        return model
    }

    private func provider(for part: PlaygroundPart) -> (any FileSystemProvider)? {
        if part == .inMemory { return MemoryFileSystem(files: SampleFolder.files) }
        do {
            try SampleFolder.make(at: sampleFolder)
            let folder = try LocalFileSystem(root: sampleFolder)
            return part == .readOnly ? ReadOnlyFileSystem(folder: folder) : folder
        } catch {
            return nil
        }
    }

    private func configuration(for part: PlaygroundPart) -> FilesConfiguration {
        FilesConfiguration(
            rootID: part.rawValue, rootTitle: { text("sample.root") },
            // The parts keep separate settings, so a changed toolbar stays where it was changed.
            preferences: FilesPreferences(prefix: "playground.\(part.rawValue)."),
            language: { PlaygroundStrings.shared.language.code() },
            onOpenFile: part == .inMemory ? { [weak self] in self?.openInMemory($0) } : nil)
    }

    private func openInMemory(_ request: FilesOpenRequest) {
        guard let provider = models[.inMemory]?.provider as? MemoryFileSystem else { return }
        Task {
            let data = await provider.contents(of: request.path) ?? Data()
            openedFile = OpenedFile(name: request.name, text: String(bytes: data, encoding: .utf8))
        }
    }
}

struct OpenedFile: Identifiable, Equatable {
    let name: String
    /// Nil when the file is not text.
    let text: String?

    var id: String { name }
}
