// SPDX-License-Identifier: MIT

import FilesKit
import Testing

@testable import FilesKitPlayground

@Suite("PlaygroundOptions")
struct PlaygroundOptionsTests {
    @Test func readsTheCommandLine() {
        let options = PlaygroundOptions(arguments: [
            "app", "--part", "inMemory", "--view", "icons", "--language", "ja", "--light", "--fallback",
        ])
        #expect(options.part == .inMemory)
        #expect(options.viewMode == .icons)
        #expect(options.language == .ja)
        #expect(options.isLight && options.forcesFallback)
    }

    @Test func ignoresWhatItDoesNotKnow() {
        #expect(PlaygroundOptions(arguments: ["app", "--part", "nothing", "--view"]) == PlaygroundOptions())
    }
}
