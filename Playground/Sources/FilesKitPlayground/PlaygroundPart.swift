// SPDX-License-Identifier: MIT

/// The parts listed on the left of the Playground.
enum PlaygroundPart: String, CaseIterable, Identifiable {
    case browser, toolbar, additions, readOnly, inMemory, icons

    var id: Self { self }

    @MainActor var title: String { text("part.\(rawValue)") }
    @MainActor var summary: String { text("part.\(rawValue).summary") }

    var symbol: String {
        switch self {
        case .browser: "folder"
        case .toolbar: "slider.horizontal.3"
        case .additions: "puzzlepiece.extension"
        case .readOnly: "lock"
        case .inMemory: "memorychip"
        case .icons: "photo.on.rectangle"
        }
    }
}
