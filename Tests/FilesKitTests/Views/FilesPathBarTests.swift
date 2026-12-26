// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FilesPathBar")
@MainActor
struct FilesPathBarTests {
    @Test func theRootComesFirst() {
        #expect(FilesPathBar.parts(root: "Lobby", path: []) == ["Lobby"])
        #expect(
            FilesPathBar.parts(root: "Lobby", path: ["plugins", "Essentials"]) == [
                "Lobby", "plugins", "Essentials",
            ])
    }

    @Test func eachPartOpensTheFolderItNames() {
        let path = ["plugins", "Essentials", "data"]
        #expect(FilesPathBar.target(of: 0, in: path) == [])
        #expect(FilesPathBar.target(of: 1, in: path) == ["plugins"])
        #expect(FilesPathBar.target(of: 3, in: path) == path)
    }

    @Test func closingTheBubbleClearsAFinishedFolderActivity() {
        let done = FileActivity(anchor: .folder, message: "Moved", state: .done)
        #expect(FilesPathBar.clearsActivity(shown: false, done))
    }

    @Test func aRunningOrRowActivityStays() {
        #expect(
            !FilesPathBar.clearsActivity(shown: false, FileActivity(anchor: .folder, message: "…", state: .running)))
        #expect(!FilesPathBar.clearsActivity(shown: false, FileActivity(anchor: .row("a"), message: "", state: .done)))
        #expect(!FilesPathBar.clearsActivity(shown: true, FileActivity(anchor: .folder, message: "", state: .done)))
        #expect(!FilesPathBar.clearsActivity(shown: false, nil))
    }

    @Test func droppedEntriesBecomePathsFromTheRoot() {
        let payloads = [FileDrag.payload("a.txt"), "plain text", FileDrag.payload("logs")]
        #expect(FilesPathBar.dropEntries(payloads, in: ["plugins", "x"]) == ["plugins/x/a.txt", "plugins/x/logs"])
        #expect(FilesPathBar.dropEntries([FileDrag.payload("a")], in: []) == ["a"])
        #expect(FilesPathBar.dropEntries(["text"], in: ["plugins"]).isEmpty)
    }
}
