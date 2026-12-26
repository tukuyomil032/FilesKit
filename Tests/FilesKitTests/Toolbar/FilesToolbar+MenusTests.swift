// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FilesToolbar+Menus")
@MainActor
struct FilesToolbarMenusTests {
    @Test func theRootFavoriteIsCalledByTheRootsName() {
        #expect(FilesToolbar.favoriteTitle("", root: "Lobby") == "Lobby")
        #expect(FilesToolbar.favoriteTitle("plugins/Essentials", root: "Lobby") == "plugins/Essentials")
    }

    @Test func theOverflowMenuDropsSpaces() {
        // The flexible space splits the sides, so it never reaches ».
        let overflow = ["trash", ToolbarLayout.spaceToken + "-1", "share"]
        #expect(FilesToolbar.overflowButtons(overflow) == ["trash", "share"])
        #expect(FilesToolbar.overflowButtons([]).isEmpty)
    }
}
