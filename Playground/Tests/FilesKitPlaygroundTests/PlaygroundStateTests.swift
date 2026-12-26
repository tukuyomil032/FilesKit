// SPDX-License-Identifier: MIT

import FilesKit
import Foundation
import Testing

@testable import FilesKitPlayground

@Suite("PlaygroundState")
@MainActor
struct PlaygroundStateTests {
    private func state(_ arguments: [String] = []) -> PlaygroundState {
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appending(path: "../../../.build/test-data/playground-\(UUID().uuidString)").standardizedFileURL
        return PlaygroundState(options: PlaygroundOptions(arguments: arguments), sampleFolder: folder)
    }

    @Test func startsFromTheOptions() {
        #expect(state().part == .browser && state().isDark)
        let state = state(["--part", "icons", "--light"])
        #expect(state.part == .icons && !state.isDark)
    }

    @Test func eachPartHasTheProviderItIsAbout() throws {
        let state = state()
        let browser = try #require(state.model(for: .browser))
        #expect(browser.canWrite && browser.canArchive && browser.hasLocalFiles)
        let readOnly = try #require(state.model(for: .readOnly))
        #expect(!readOnly.canWrite && readOnly.hasLocalFiles)
        let inMemory = try #require(state.model(for: .inMemory))
        #expect(inMemory.canWrite && !inMemory.canArchive && !inMemory.hasLocalFiles)
        #expect(state.model(for: .browser) === browser)
    }

    @Test func theSameFilesShowInEveryPart() async throws {
        let state = state()
        for part in [PlaygroundPart.browser, .readOnly, .inMemory] {
            let model = try #require(state.model(for: part))
            await model.reload()
            #expect(Set(model.items.map(\.name)).isSuperset(of: ["Sources", "docs", "README.md"]), "\(part)")
        }
    }
}
