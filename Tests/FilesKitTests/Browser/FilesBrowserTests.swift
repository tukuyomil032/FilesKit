// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FilesBrowser")
struct FilesBrowserTests {
    @Test func hidingDotfilesDeselectsThem() {
        #expect(FilesBrowser.visibleSelection([".env", "a.yml", ".git"], showsHidden: false) == ["a.yml"])
        #expect(FilesBrowser.visibleSelection([".env"], showsHidden: false).isEmpty)
    }

    @Test func showingThemKeepsTheSelection() {
        #expect(FilesBrowser.visibleSelection([".env", "a.yml"], showsHidden: true) == [".env", "a.yml"])
    }

    @Test func aDotInsideANameIsNotHidden() {
        #expect(
            FilesBrowser.visibleSelection(["server.properties", "a.b.c"], showsHidden: false) == [
                "server.properties", "a.b.c",
            ])
    }

}
