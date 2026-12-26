// SPDX-License-Identifier: MIT

import FilesKit

/// What the window opens with, from the command line, for screenshots and
/// recordings: `--part additions --view icons --language ja --light --fallback`.
struct PlaygroundOptions: Equatable {
    var part: PlaygroundPart?
    var viewMode: FilesViewMode?
    var language: PlaygroundLanguage?
    var isLight = false
    var forcesFallback = false

    init(arguments: [String] = []) {
        func value(after flag: String) -> String? {
            guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
            return arguments[index + 1]
        }
        part = value(after: "--part").flatMap(PlaygroundPart.init(rawValue:))
        viewMode = value(after: "--view").flatMap(FilesViewMode.init(rawValue:))
        language = value(after: "--language").flatMap(PlaygroundLanguage.init(rawValue:))
        isLight = arguments.contains("--light")
        forcesFallback = arguments.contains("--fallback")
    }
}
