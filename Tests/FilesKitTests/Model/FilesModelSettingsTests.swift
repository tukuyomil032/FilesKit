// SPDX-License-Identifier: MIT

import Foundation
import SwiftUI
import Testing

@testable import FilesKit

/// Settings saved by an app that used the same keys before stay in use.
@Suite("FilesModel settings", .serialized)
@MainActor
struct FilesModelSettingsTests {
    private func makeModel(
        root: URL,
        rootID: String,
        defaults: UserDefaults? = nil,
        icons: FilesIconResolver = FilesIconResolver(),
        extraKinds: [FilesKind] = [],
        onOpenFile: ((FilesOpenRequest) -> Void)? = nil
    ) throws -> FilesModel {
        let store: UserDefaults
        if let defaults {
            store = defaults
        } else {
            store = TestDefaults.make()
        }
        let configuration = FilesConfiguration(
            rootID: rootID,
            rootTitle: { rootID },
            preferences: FilesPreferences(defaults: store),
            icons: icons,
            extraKinds: extraKinds,
            onOpenFile: onOpenFile
        )
        return FilesModel(provider: try LocalFileSystem(root: root), configuration: configuration)
    }

    @Test func showHiddenFollowsAppStorageAndBackgroundDefaultsWrites() async throws {
        let defaults = TestDefaults.make()
        let model = try makeModel(
            root: TestDirectory.make("defaults-observer"), rootID: "defaults-observer", defaults: defaults)
        let preferences = model.configuration.preferences
        let before = defaults.bool(forKey: preferences.showsHiddenKey)
        var setting = AppStorageSettings(preferences: preferences)

        setting.showsHidden = !before
        for _ in 0..<100 where model.showsHidden == before {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.showsHidden == !before)

        await Task.detached {
            preferences.defaults.set(before, forKey: preferences.showsHiddenKey)
        }.value
        for _ in 0..<100 where model.showsHidden != before {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.showsHidden == before)
    }

    @Test func iconSizeDefaultsTo64AndPersistsAcrossModels() throws {
        let defaults = TestDefaults.make()
        let model = try makeModel(
            root: TestDirectory.make("icon-size"), rootID: "icon-size", defaults: defaults)
        let preferences = model.configuration.preferences
        #expect(model.iconSize == 64)
        model.iconSize = 96
        #expect(defaults.double(forKey: preferences.iconSizeKey) == 96)
        let reopened = try makeModel(
            root: TestDirectory.make("icon-size-reopened"), rootID: "icon-size-reopened", defaults: defaults)
        #expect(reopened.iconSize == 96)

        model.iconSize = 0
        let zero = try makeModel(
            root: TestDirectory.make("icon-size-zero"), rootID: "icon-size-zero", defaults: defaults)
        #expect(zero.iconSize == 64)
    }

    @Test func currentAppSettingsCarryOverAndWriteBackToTheirOriginalKeys() throws {
        let defaults = TestDefaults.make()
        let preferences = FilesPreferences(defaults: defaults)
        let rootID = "carry-over-\(UUID().uuidString)"
        let root = try TestDirectory.make("settings-carry-over")

        defaults.set(true, forKey: "files.showHidden")
        defaults.set(96.0, forKey: "files.iconSize")
        defaults.set(FilesViewMode.gallery.rawValue, forKey: "files.view.default")
        defaults.set(FilesGrouping.size.rawValue, forKey: "files.groupBy")
        defaults.set("simple", forKey: "files.icons.files")
        defaults.set("color", forKey: "files.icons.folders")
        defaults.set(["icons", "list"], forKey: "files.toolbar.layout")
        defaults.set(true, forKey: "files.toolbar.layout.flexAdded")
        defaults.set(["plugins"], forKey: "files.favorites:\(rootID)")
        defaults.set(FilesViewMode.columns.rawValue, forKey: "files.view:\(rootID):plugins")

        var appSettings = AppStorageSettings(preferences: preferences)
        #expect(appSettings.defaultView == FilesViewMode.gallery.rawValue)
        #expect(FileIconStyle(rawValue: appSettings.fileIconStyle) == .simple)
        #expect(FileIconStyle(rawValue: appSettings.folderIconStyle) == .color)

        let model = try makeModel(root: root, rootID: rootID, defaults: defaults)
        #expect(model.showsHidden)
        #expect(model.iconSize == 96)
        #expect(model.viewMode == .gallery)
        #expect(model.grouping == .size)
        #expect(model.favorites == ["plugins"])
        model.navigate(to: ["plugins"])
        #expect(model.viewMode == .columns)
        appSettings.defaultView = FilesViewMode.list.rawValue
        let preferredFromAppSetting = try makeModel(root: root, rootID: "new-root-\(rootID)", defaults: defaults)
        #expect(preferredFromAppSetting.viewMode == .list)

        let layout = ToolbarLayout(
            key: preferences.toolbarLayoutKey,
            defaults: ToolbarLayout.finderDefaults,
            allItems: ToolbarLayout.finderItems,
            store: defaults
        )
        #expect(layout.tokens == ["icons", "list"])
        layout.remove("list")
        #expect(defaults.stringArray(forKey: "files.toolbar.layout") == ["icons"])

        model.showsHidden = false
        model.iconSize = 80
        model.grouping = .modified
        model.toggleFavorite("world")
        model.viewMode = .icons
        appSettings.fileIconStyle = FileIconStyle.color.rawValue
        appSettings.folderIconStyle = FileIconStyle.simple.rawValue
        appSettings.defaultView = FilesViewMode.gallery.rawValue
        #expect(defaults.bool(forKey: "files.showHidden") == false)
        #expect(defaults.double(forKey: "files.iconSize") == 80)
        #expect(defaults.string(forKey: "files.groupBy") == "modified")
        #expect(defaults.stringArray(forKey: "files.favorites:\(rootID)") == ["plugins", "world"])
        #expect(defaults.string(forKey: "files.view:\(rootID):plugins") == "icons")
        #expect(defaults.bool(forKey: "files.toolbar.layout.flexAdded"))
        #expect(defaults.string(forKey: "files.icons.files") == FileIconStyle.color.rawValue)
        #expect(defaults.string(forKey: "files.icons.folders") == FileIconStyle.simple.rawValue)
        #expect(defaults.string(forKey: "files.view.default") == FilesViewMode.gallery.rawValue)
    }

    @Test func toolbarLayoutAddsItsFlexibleSpaceOnlyOnce() throws {
        let defaults = TestDefaults.make()
        let preferences = FilesPreferences(defaults: defaults)
        let layoutKey = preferences.toolbarLayoutKey
        let flexKey = layoutKey + ".flexAdded"
        defaults.set(["back", "forward", "icons"], forKey: layoutKey)
        defaults.set(false, forKey: flexKey)

        let layout = ToolbarLayout(
            key: layoutKey,
            defaults: ToolbarLayout.finderDefaults,
            allItems: ToolbarLayout.finderItems,
            store: defaults
        )

        #expect(layout.tokens == ["back", "forward", "flex", "icons"])
        #expect(defaults.bool(forKey: flexKey))
        #expect(defaults.stringArray(forKey: layoutKey) == layout.tokens)
    }
}

@MainActor
private struct AppStorageSettings {
    @AppStorage var showsHidden: Bool
    @AppStorage var defaultView: String
    @AppStorage var fileIconStyle: String
    @AppStorage var folderIconStyle: String

    init(preferences: FilesPreferences) {
        let defaults = preferences.defaults
        _showsHidden = AppStorage(wrappedValue: false, preferences.showsHiddenKey, store: defaults)
        _defaultView = AppStorage(
            wrappedValue: FilesViewMode.list.rawValue, preferences.defaultViewKey, store: defaults)
        _fileIconStyle = AppStorage(
            wrappedValue: FileIconStyle.color.rawValue, preferences.fileIconStyleKey, store: defaults)
        _folderIconStyle = AppStorage(
            wrappedValue: FileIconStyle.color.rawValue, preferences.folderIconStyleKey, store: defaults)
    }
}
