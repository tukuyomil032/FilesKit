// SPDX-License-Identifier: MIT

import Foundation
import SwiftUI
import Testing

@testable import FilesKit

@Suite("FilesModel", .serialized)
@MainActor
struct FilesModelTests {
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

    private func openWorkspace(_ name: String) async throws -> (model: FilesModel, url: URL, path: [String]) {
        let url = try TestDirectory.make(name)
        try FileManager.default.createDirectory(
            at: url.appendingPathComponent("alpha"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(
            at: url.appendingPathComponent("beta/inner"), withIntermediateDirectories: true)
        try TestDirectory.write("b\n", to: "b.txt", in: url)
        try TestDirectory.write("a: 1\n", to: "A.yml", in: url)
        let model = try makeModel(root: url, rootID: name)
        await model.reload()
        return (model, url, [])
    }

    private func emptyModel(
        _ name: String,
        defaults: UserDefaults? = nil,
        onOpenFile: ((FilesOpenRequest) -> Void)? = nil
    ) throws -> FilesModel {
        let root = try TestDirectory.make(name)
        return try makeModel(root: root, rootID: name, defaults: defaults, onOpenFile: onOpenFile)
    }

    // MARK: Listing

    @Test func reloadListsTheFolderFoldersFirst() async throws {
        let (model, _, _) = try await openWorkspace("list")
        #expect(model.visibleRows.map(\.name) == ["alpha", "beta", "A.yml", "b.txt"])
        #expect(!model.isLoading)
    }

    @Test func hiddenFilesShowOnlyWhenAsked() async throws {
        let defaults = TestDefaults.make()
        let url = try TestDirectory.make("hidden")
        try TestDirectory.write("secret\n", to: ".hidden", in: url)
        try TestDirectory.write("visible\n", to: "visible.txt", in: url)
        let model = try makeModel(root: url, rootID: "hidden", defaults: defaults)
        model.showsHidden = false
        await model.reload()
        #expect(!model.visibleRows.contains { $0.name == ".hidden" })
        model.showsHidden = true
        #expect(model.visibleRows.contains { $0.name == ".hidden" })
        #expect(defaults.bool(forKey: "files.showHidden"))
    }

    @Test func theFilterMatchesNamesIgnoringCaseAndSpaces() async throws {
        let (model, _, _) = try await openWorkspace("filter")
        model.filter = "  a  "
        #expect(Set(model.visibleRows.map(\.name)) == ["alpha", "beta", "A.yml"])
        model.filter = "YML"
        #expect(model.visibleRows.map(\.name) == ["A.yml"])
        model.filter = "nothing"
        #expect(model.visibleRows.isEmpty)
    }

    @Test func aMissingFolderListsNothingAndSaysSo() async throws {
        let model = try emptyModel("missing")
        let feedback = RecordingFilesFeedback()
        model.feedback = feedback
        model.navigate(to: ["no-such-folder-\(UUID().uuidString)"])
        await model.reload()
        #expect(model.items.isEmpty)
        #expect(feedback.toasts.last?.kind == .error)
    }

    @Test func reloadKeepsOnlySelectedNamesThatStillExist() async throws {
        let (model, url, _) = try await openWorkspace("trim")
        model.selection = ["b.txt", "A.yml"]
        try FileManager.default.removeItem(at: url.appendingPathComponent("b.txt"))
        await model.reload()
        await Task.yield()
        try await Task.sleep(for: .milliseconds(50))
        #expect(model.selection == ["A.yml"])
    }

    @Test func folderSizesArriveAfterTheList() async throws {
        let (model, _, path) = try await openWorkspace("sizes")
        for _ in 0..<100 where model.folderSizes[(path + ["alpha"]).joined(separator: "/")] == nil {
            try await Task.sleep(for: .milliseconds(20))
        }
        #expect(model.folderSizes[(path + ["alpha"]).joined(separator: "/")] != nil)
    }

    // MARK: Navigation and history

    @Test func navigatingRecordsHistoryAndClearsTheFolderState() async throws {
        let (model, _, path) = try await openWorkspace("nav")
        model.selection = ["b.txt"]
        model.filter = "b"
        model.infoTarget = "b.txt"
        model.navigate(to: path + ["alpha"])
        #expect(model.path == path + ["alpha"])
        #expect(model.backStack.last == path)
        #expect(model.forwardStack.isEmpty)
        #expect(model.selection.isEmpty)
        #expect(model.filter.isEmpty)
        #expect(model.infoTarget == nil)
    }

    @Test func navigatingToTheSameFolderDoesNothing() async throws {
        let (model, _, path) = try await openWorkspace("same")
        let back = model.backStack
        model.selection = ["b.txt"]
        model.navigate(to: path)
        #expect(model.backStack == back)
        #expect(model.selection == ["b.txt"])
    }

    @Test func backAndForwardWalkTheHistory() async throws {
        let (model, _, path) = try await openWorkspace("history")
        model.navigate(to: path + ["beta"])
        model.navigate(to: path + ["beta", "inner"])
        model.goBack()
        #expect(model.path == path + ["beta"])
        #expect(model.forwardStack == [path + ["beta", "inner"]])
        model.goBack()
        #expect(model.path == path)
        model.goForward()
        #expect(model.path == path + ["beta"])
        model.navigate(to: path + ["alpha"])
        #expect(model.forwardStack.isEmpty)
    }

    @Test func backAndForwardWithNoHistoryStayPut() throws {
        let model = try emptyModel("empty-history")
        model.goBack()
        model.goForward()
        #expect(model.path.isEmpty)
    }

    @Test func upGoesToTheEnclosingFolderButNotAboveTheRoot() async throws {
        let (model, _, path) = try await openWorkspace("up")
        model.navigate(to: path + ["beta", "inner"])
        model.goUp()
        #expect(model.path == path + ["beta"])
        model.navigate(to: [])
        model.goUp()
        #expect(model.path.isEmpty)
    }

    @Test func relativeAndCurrentPathJoinWithSlashes() async throws {
        let (model, _, path) = try await openWorkspace("relative")
        #expect(model.currentPath == path.joined(separator: "/"))
        #expect(model.relative("b.txt") == (path + ["b.txt"]).joined(separator: "/"))
        model.navigate(to: [])
        #expect(model.relative("b.txt") == "b.txt")
    }

    // MARK: Opening

    @Test func openingAFolderNavigatesIntoIt() async throws {
        let (model, _, path) = try await openWorkspace("open-folder")
        model.open("alpha")
        #expect(model.path == path + ["alpha"])
    }

    @Test func openingAFileCallsTheConfiguredHandlerWithItsDetails() async throws {
        let root = try TestDirectory.make("open-file")
        try TestDirectory.write("a: 1\n", to: "A.yml", in: root)
        let recorder = OpenRequestRecorder()
        let model = try makeModel(root: root, rootID: "open-file", onOpenFile: { recorder.requests.append($0) })
        await model.reload()

        model.open("A.yml", atLine: 7)

        #expect(
            recorder.requests == [
                FilesOpenRequest(path: "A.yml", name: "A.yml", size: 5, line: 7)
            ])
    }

    @Test func openingAnUnknownNameDoesNothing() async throws {
        let (model, _, path) = try await openWorkspace("open-none")
        model.open("missing")
        #expect(model.path == path)
    }

    // MARK: Selection

    @Test func selectAllTogglesEveryVisibleRow() async throws {
        let (model, _, _) = try await openWorkspace("select-all")
        #expect(!model.allSelected)
        model.toggleSelectAll()
        #expect(model.allSelected)
        #expect(model.selection == Set(model.visibleRows.map(\.name)))
        model.toggleSelectAll()
        #expect(model.selection.isEmpty)
    }

    @Test func selectAllWithAFilterSelectsOnlyWhatShows() async throws {
        let (model, _, _) = try await openWorkspace("select-filter")
        model.filter = "txt"
        model.toggleSelectAll()
        #expect(model.selection == ["b.txt"])
    }

    @Test func anEmptyFolderIsNeverAllSelected() throws {
        let model = try emptyModel("empty")
        #expect(!model.allSelected)
    }

    @Test func toggleAddsAndRemovesOneName() async throws {
        let (model, _, _) = try await openWorkspace("toggle")
        model.toggle("b.txt")
        #expect(model.selection == ["b.txt"])
        model.toggle("A.yml")
        model.toggle("b.txt")
        #expect(model.selection == ["A.yml"])
        #expect(model.selectedRows.map(\.name) == ["A.yml"])
    }

    // MARK: Favorites

    @Test func favoritesToggleAndPersistPerRoot() throws {
        let defaults = TestDefaults.make()
        let root = try TestDirectory.make("favorites")
        let model = try makeModel(root: root, rootID: "favorites", defaults: defaults)
        #expect(!model.isFavorite)
        model.toggleFavorite()
        #expect(model.isFavorite)
        #expect(model.favorites == [""])
        model.toggleFavorite("plugins/Essentials")
        let sameRoot = try makeModel(root: root, rootID: "favorites", defaults: defaults)
        #expect(sameRoot.favorites == ["", "plugins/Essentials"])
        model.toggleFavorite("plugins/Essentials")
        #expect(model.favorites == [""])
        let otherRoot = try makeModel(root: root, rootID: "other-favorites", defaults: defaults)
        #expect(otherRoot.favorites.isEmpty)
    }

    @Test func openingAFavoriteNavigatesThere() throws {
        let model = try emptyModel("open-favorite")
        model.openFavorite("plugins/Essentials")
        #expect(model.path == ["plugins", "Essentials"])
        model.openFavorite("")
        #expect(model.path.isEmpty)
    }

    // MARK: Columns and grouping

    @Test func columnRowsHideHiddenAndPutFoldersFirstByName() async throws {
        let defaults = TestDefaults.make()
        let url = try TestDirectory.make("columns")
        try FileManager.default.createDirectory(
            at: url.appendingPathComponent("alpha"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(
            at: url.appendingPathComponent("beta"), withIntermediateDirectories: true)
        try TestDirectory.write("a: 1\n", to: "A.yml", in: url)
        try TestDirectory.write("b\n", to: "b.txt", in: url)
        let model = try makeModel(root: url, rootID: "columns", defaults: defaults)
        try TestDirectory.write("secret\n", to: ".hidden", in: url)
        model.showsHidden = false
        await model.reload()
        let names = model.columnRows(model.items).map(\.name)
        #expect(names == ["alpha", "beta", "A.yml", "b.txt"])
        model.showsHidden = true
        #expect(model.columnRows(model.items).map(\.name) == ["alpha", "beta", ".hidden", "A.yml", "b.txt"])
    }

    @Test func sortOrderChangesNamesWithinFoldersAndFiles() async throws {
        let (model, _, _) = try await openWorkspace("sort-order")
        model.sortOrder = [KeyPathComparator(\.sortName, order: .reverse)]
        #expect(model.visibleRows.map(\.name) == ["beta", "alpha", "b.txt", "A.yml"])
    }

    @Test func sectionsReflectTheSelectedGrouping() async throws {
        let (model, _, _) = try await openWorkspace("sections")
        model.grouping = .none
        #expect(model.sections.count == 1)
        #expect(model.sections[0].rows.map(\.name) == model.visibleRows.map(\.name))

        model.grouping = .kind
        #expect(model.sections.map(\.id) == ["folder", "config", "text"])
        #expect(model.sections.flatMap(\.rows).count == model.visibleRows.count)
    }

    @Test func groupingLoadsAndPersistsItsAppWidePreference() throws {
        let defaults = TestDefaults.make()
        let model = try emptyModel("grouping", defaults: defaults)
        let preferences = model.configuration.preferences
        #expect(model.grouping == .none)
        model.grouping = .modified
        #expect(defaults.string(forKey: preferences.groupingKey) == FilesGrouping.modified.rawValue)
        let reopened = try emptyModel("grouping-reopened", defaults: defaults)
        #expect(reopened.grouping == .modified)

        defaults.set("invalid", forKey: preferences.groupingKey)
        let invalid = try emptyModel("grouping-invalid", defaults: defaults)
        #expect(invalid.grouping == .none)
    }

    @Test func viewModeIsRememberedPerFolderAndColumnsStayWhileBrowsing() throws {
        let defaults = TestDefaults.make()
        let rootID = "view-mode-\(UUID().uuidString)"
        let root = try TestDirectory.make("view-mode")
        let model = try makeModel(root: root, rootID: rootID, defaults: defaults)
        let preferences = model.configuration.preferences
        let preferred = FilesViewMode.preferred(preferences: preferences)
        #expect(model.viewMode == preferred)
        model.viewMode = .gallery
        model.navigate(to: ["one"])
        #expect(model.viewMode == preferred)
        model.viewMode = .list
        model.navigate(to: [])
        #expect(model.viewMode == .gallery)
        model.navigate(to: ["one"])
        #expect(model.viewMode == .list)

        model.viewMode = .columns
        model.navigate(to: ["two"])
        #expect(model.viewMode == .columns)
        #expect(FilesViewMode.remembered(preferences: preferences, rootID: rootID, folder: "two") == nil)
    }

    @Test func extraKindsWinInOrderAndProvideTheirTitles() async throws {
        let root = try TestDirectory.make("extra-kinds")
        for name in [
            "map.png", "first.extra", "overlap.extra", "second.extra", "run.sh", "readme.md", "data.lock",
        ] {
            try TestDirectory.write("content", to: name, in: root)
        }
        let first = FilesKind(
            id: "first-kind",
            title: { "First kind" },
            matches: { $0.name == "first.extra" || $0.name == "overlap.extra" }
        )
        let second = FilesKind(
            id: "second-kind",
            title: { "Second kind" },
            matches: { $0.name == "overlap.extra" || $0.name == "second.extra" }
        )
        let icons = FilesIconResolver(iconName: { _, _ in "zip" })
        let model = try makeModel(
            root: root, rootID: "extra-kinds", icons: icons, extraKinds: [first, second])
        await model.reload()
        model.grouping = .kind

        #expect(model.sections.map(\.id) == ["image", "first-kind", "second-kind", "script", "text", "other"])
        #expect(model.sections.map(\.title).contains("First kind"))
        #expect(model.sections.map(\.title).contains("Second kind"))
        let entry = try #require(model.items.first(where: { $0.name == "overlap.extra" }))
        #expect(model.kindTitle(for: entry) == "First kind")
        let secondEntry = try #require(model.items.first(where: { $0.name == "second.extra" }))
        #expect(model.kindTitle(for: secondEntry) == "Second kind")
        let script = try #require(model.items.first(where: { $0.name == "run.sh" }))
        #expect(model.kindTitle(for: script) != "First kind")
    }

    @Test func leavingAFolderKeepsItsRowsAsAColumn() async throws {
        let (model, _, path) = try await openWorkspace("column-keep")
        model.navigate(to: path + ["alpha"])
        #expect(model.columnListings[path.joined(separator: "/")]?.map(\.name) == ["alpha", "beta", "A.yml", "b.txt"])
    }

    @Test func loadColumnListsAFolderOnce() async throws {
        let (model, _, path) = try await openWorkspace("column-load")
        let key = (path + ["beta"]).joined(separator: "/")
        await model.loadColumn(path + ["beta"])
        #expect(model.columnListings[key]?.map(\.name) == ["inner"])
        // The current folder is never loaded as a column.
        await model.loadColumn(path)
        #expect(model.columnListings[path.joined(separator: "/")] == nil)
    }

    @Test func busyFollowsTheRunningActivity() throws {
        let model = try emptyModel("busy")
        #expect(!model.isBusy)
        model.activity = FileActivity(anchor: .folder, message: "m", state: .running)
        #expect(model.isBusy)
        model.activity?.state = .done
        #expect(!model.isBusy)
    }
}

@MainActor
private final class OpenRequestRecorder {
    var requests: [FilesOpenRequest] = []
}

@Suite("FilesModel while folders load")
@MainActor
struct FilesModelLoadingTests {
    /// Lists a folder only once the test lets it.
    private actor SlowProvider: FileSystemProvider {
        private var waiting: [String: [CheckedContinuation<Void, Never>]] = [:]
        /// Listings allowed before they were asked for.
        private var allowed: [String: Int] = [:]
        private let folders: [String: [String]]

        init(_ folders: [String: [String]]) { self.folders = folders }

        func list(_ folder: String) async throws -> [FileEntry] {
            if allowed[folder, default: 0] > 0 {
                allowed[folder, default: 0] -= 1
            } else {
                await withCheckedContinuation { waiting[folder, default: []].append($0) }
            }
            return (folders[folder] ?? []).map {
                FileEntry(name: $0, isDirectory: false, size: 1, modified: .distantPast)
            }
        }

        /// Lets one listing end, now or when it comes.
        func finishOne(_ folder: String) {
            if waiting[folder]?.isEmpty == false {
                waiting[folder]?.removeFirst().resume()
            } else {
                allowed[folder, default: 0] += 1
            }
        }

        func folderSize(_ folder: String) async throws -> FolderSize { FolderSize(bytes: 0, complete: true) }

        nonisolated func localURL(_ path: String) throws -> URL? { nil }
    }

    @Test func aFolderLeftBeforeItIsListedIsNotKeptAsAnEmptyColumn() async {
        let provider = SlowProvider(["": ["root.txt"]])
        let model = TestModel.over(provider)
        model.navigate(to: ["Photos"])
        #expect(model.columnListings[""] == nil)

        async let column: Void = model.loadColumn([])
        await provider.finishOne("")
        await column
        #expect(model.columnListings[""]?.map(\.name) == ["root.txt"])
    }

    @Test func theRowsOfOneFolderAreNotKeptAsThoseOfAnother() async {
        let provider = SlowProvider(["": ["root.txt"]])
        let model = TestModel.over(provider)
        async let first: Void = model.reload()
        await provider.finishOne("")
        await first
        model.navigate(to: ["a"])
        model.navigate(to: ["a", "b"])
        #expect(model.columnListings[""]?.map(\.name) == ["root.txt"])
        #expect(model.columnListings["a"] == nil)
    }

    @Test func loadingLastsUntilTheLastReloadEnds() async {
        let provider = SlowProvider(["": ["root.txt"]])
        let model = TestModel.over(provider)
        async let first: Void = model.reload()
        async let second: Void = model.reload()
        await provider.finishOne("")
        while model.items.isEmpty { try? await Task.sleep(for: .milliseconds(5)) }
        // The first reload is over soon after its rows are in.
        try? await Task.sleep(for: .milliseconds(20))
        #expect(model.isLoading)
        await provider.finishOne("")
        _ = await (first, second)
        #expect(!model.isLoading)
    }
}
