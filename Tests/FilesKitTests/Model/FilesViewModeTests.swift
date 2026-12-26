// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import FilesKit

@Suite("FilesViewMode")
@MainActor
struct FilesViewModeTests {
    @Test(arguments: [
        (FilesViewMode.icons, "square.grid.2x2", "1"),
        (FilesViewMode.list, "list.bullet", "2"),
        (FilesViewMode.columns, "rectangle.split.3x1", "3"),
        (FilesViewMode.gallery, "rectangle.on.rectangle", "4"),
    ])
    func modesExposeTheirLabelKeySymbolAndShortcut(mode: FilesViewMode, symbol: String, shortcut: Character) {
        #expect(mode.id == mode)
        #expect(mode.titleKey == "native.files.view.\(mode.rawValue)")
        #expect(mode.symbol == symbol)
        #expect(mode.shortcut == shortcut)
    }

    @Test func preferredModeDefaultsToListWhenUnsetOrInvalid() throws {
        let defaults = TestDefaults.make()
        let preferences = FilesPreferences(defaults: defaults)

        defaults.removeObject(forKey: preferences.defaultViewKey)
        #expect(FilesViewMode.preferred(preferences: preferences) == .list)
        defaults.set("unknown", forKey: preferences.defaultViewKey)
        #expect(FilesViewMode.preferred(preferences: preferences) == .list)
        defaults.set(FilesViewMode.gallery.rawValue, forKey: preferences.defaultViewKey)
        #expect(FilesViewMode.preferred(preferences: preferences) == .gallery)
    }

    @Test func rememberedModesAreIndependentByRootAndFolder() throws {
        let defaults = TestDefaults.make()
        let preferences = FilesPreferences(defaults: defaults)
        let rootID = "files-view-mode-\(UUID().uuidString)"

        #expect(FilesViewMode.remembered(preferences: preferences, rootID: rootID, folder: "") == nil)
        FilesViewMode.remember(.icons, preferences: preferences, rootID: rootID, folder: "")
        FilesViewMode.remember(.gallery, preferences: preferences, rootID: rootID, folder: "plugins")
        #expect(FilesViewMode.remembered(preferences: preferences, rootID: rootID, folder: "") == .icons)
        #expect(FilesViewMode.remembered(preferences: preferences, rootID: rootID, folder: "plugins") == .gallery)
        #expect(FilesViewMode.remembered(preferences: preferences, rootID: "other-\(rootID)", folder: "plugins") == nil)

        FilesViewMode.forget(preferences: preferences, rootID: rootID, folder: "plugins")
        #expect(FilesViewMode.remembered(preferences: preferences, rootID: rootID, folder: "plugins") == nil)
        #expect(FilesViewMode.remembered(preferences: preferences, rootID: rootID, folder: "") == .icons)
    }

    @Test func unknownStoredModeIsNotRemembered() throws {
        let defaults = TestDefaults.make()
        let preferences = FilesPreferences(defaults: defaults)
        let rootID = "files-view-mode-invalid-\(UUID().uuidString)"
        let key = preferences.viewKey(rootID: rootID, folder: "world")

        defaults.set("unknown", forKey: key)
        #expect(FilesViewMode.remembered(preferences: preferences, rootID: rootID, folder: "world") == nil)
    }
}
