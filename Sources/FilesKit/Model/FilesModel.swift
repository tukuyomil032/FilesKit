// SPDX-License-Identifier: MIT

import AppKit
import Foundation
import Observation

/// The state of a Files view: the folder, its entries, the selection, history,
/// filter and the running action. Keep one per root, outside the view, so the
/// toolbar and the view share it.
///
/// `WritableFileSystem` adds file changes, and `ArchivingFileSystem` adds zip creation and extraction.
/// Trash, undo, Finder, sharing and Open With need entries with a `localURL`.
@MainActor
@Observable
public final class FilesModel {
    /// The source of the entries shown by this model.
    public let provider: any FileSystemProvider
    /// The root labels, preferences and app-specific behavior for this browser.
    public let configuration: FilesConfiguration
    let strings: FilesStrings
    /// How actions report errors and ask for names and confirmations. Nil uses
    /// macOS alerts and a short notice.
    public var feedback: (any FilesFeedback)?
    /// The alerts and notices of the FilesBrowser on screen, used while
    /// `feedback` is nil.
    @ObservationIgnored weak var standardFeedback: StandardFilesFeedback?
    var messages: (any FilesFeedback)? { feedback ?? standardFeedback }

    // MARK: Folder

    /// Folders below the root.
    public private(set) var path: [String] = []
    /// Entries from the last successful listing; empty before the first listing.
    public private(set) var items: [FileEntry] = []
    /// Whether a folder listing is in progress.
    public private(set) var isLoading = false
    private(set) var folderSizes: [String: FolderSize] = [:]
    /// The selected entry names in the current folder; empty until the user selects entries.
    public var selection: Set<String> = []
    /// The item a ⇧-click or an arrow key starts from.
    @ObservationIgnored var selectionAnchor: String?
    var sortOrder = [KeyPathComparator(\FileEntry.sortName)]

    // MARK: History, filter, hidden files, favorites

    private(set) var backStack: [[String]] = []
    private(set) var forwardStack: [[String]] = []
    /// Text used to filter the current folder's entries by name; empty by default.
    public var filter = ""
    /// Whether the search field is expanded for editing; false by default.
    public var isFiltering = false
    /// Whether dot-prefixed entries are shown; false by default and saved in preferences.
    public var showsHidden: Bool {
        didSet {
            guard showsHidden != oldValue else { return }
            let preferences = configuration.preferences
            preferences.defaults.set(showsHidden, forKey: preferences.showsHiddenKey)
        }
    }
    /// Relative folder paths ("" is the root), in the order added.
    public private(set) var favorites: [String]

    // MARK: Layout

    /// Column view: the rows of the folders above the current one, keyed by
    /// their relative path. The current folder's rows are `visibleRows`.
    var columnListings: [String: [FileEntry]] = [:]

    /// The current folder's view. Changing it remembers it for this folder.
    public var viewMode: FilesViewMode {
        didSet {
            guard viewMode != oldValue, !isOpeningFolder else { return }
            FilesViewMode.remember(
                viewMode, preferences: configuration.preferences, rootID: configuration.rootID, folder: currentPath)
        }
    }
    /// How the icon, list and gallery views divide entries into sections; saved in preferences.
    public var grouping: FilesGrouping {
        didSet {
            let preferences = configuration.preferences
            preferences.defaults.set(grouping.rawValue, forKey: preferences.groupingKey)
        }
    }
    /// Icon view tile size in points.
    var iconSize: Double {
        didSet {
            let preferences = configuration.preferences
            preferences.defaults.set(iconSize, forKey: preferences.iconSizeKey)
        }
    }

    // MARK: Sheets and the running action

    /// The toolbar folds by this width; kept here so that a view shown again
    /// does not first draw at another width.
    var browserWidth: CGFloat = 1100
    var isSearchExpanded = false
    /// The ＋ popover in the toolbar.
    public var isShowingNew = false
    /// The toolbar customization sheet is open.
    public var isCustomizingToolbar = false
    /// The browsers on screen that show this model, the newest last: for a moment
    /// there are two while an app cross-fades its screens.
    var browsers: [UUID] = []
    /// Entries waiting for a destination in the move sheet.
    var moveRequest: MoveRequest?
    /// The action in progress or just finished, shown as a popover.
    public var activity: FileActivity?
    /// The entry whose ⌘I info popover is open.
    public var infoTarget: String?
    /// Whether a file action is currently running.
    public var isBusy: Bool { activity?.state == .running }

    /// The undo stack used for reversible file actions.
    @ObservationIgnored public let undoManager = UndoManager()

    private var sizeTask: Task<Void, Never>?
    @ObservationIgnored private var defaultsObserver: DefaultsObservation?

    /// Whether the provider can change entries.
    public var canWrite: Bool { provider is any WritableFileSystem }
    /// Whether the provider can create and extract zip archives.
    public var canArchive: Bool { provider is any ArchivingFileSystem }
    /// Whether entries are files on this Mac.
    public private(set) var hasLocalFiles: Bool

    /// Creates a model with the provider and configuration for one root.
    public init(provider: any FileSystemProvider, configuration: FilesConfiguration) {
        self.provider = provider
        self.configuration = configuration
        hasLocalFiles = (try? provider.localURL("")) != nil
        strings = FilesStrings(language: configuration.language, rootName: configuration.rootName)
        let preferences = configuration.preferences
        let rootID = configuration.rootID
        let defaults = preferences.defaults
        showsHidden = defaults.bool(forKey: preferences.showsHiddenKey)
        favorites = defaults.stringArray(forKey: preferences.favoritesKey(rootID: rootID)) ?? []
        viewMode =
            FilesViewMode.remembered(preferences: preferences, rootID: rootID, folder: "")
            ?? FilesViewMode.preferred(preferences: preferences)
        grouping = FilesGrouping.preferred(preferences: preferences)
        let size = defaults.double(forKey: preferences.iconSizeKey)
        iconSize = size == 0 ? 64 : size
        let token = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification, object: nil, queue: nil
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                let showsHidden = preferences.defaults.bool(forKey: preferences.showsHiddenKey)
                guard self.showsHidden != showsHidden else { return }
                self.showsHidden = showsHidden
            }
        }
        defaultsObserver = DefaultsObservation(token: token)
    }

    /// The view a folder opens in: its own, or the default from App Settings.
    /// Column view stays while browsing, as in Finder.
    private func viewMode(for newPath: [String]) -> FilesViewMode {
        if viewMode == .columns { return .columns }
        let preferences = configuration.preferences
        return FilesViewMode.remembered(
            preferences: preferences, rootID: configuration.rootID, folder: newPath.joined(separator: "/"))
            ?? FilesViewMode.preferred(preferences: preferences)
    }

    /// Sections of the visible rows for the icon, list and gallery views.
    var sections: [FilesGrouping.Section] {
        grouping.sections(
            visibleRows, strings: strings, extraKinds: configuration.extraKinds,
            folderSizes: { name in
                folderSizes[relative(name)]?.bytes
            })
    }

    /// The entry's kind as "group by kind" names it.
    func kindTitle(for entry: FileEntry) -> String {
        if let kind = configuration.extraKinds.first(where: { $0.matches(entry) }) {
            return kind.title()
        }
        return strings("native.files.group.\(FileKindGroup(entry).rawValue)")
    }

    /// An error as text for people, in the configured language.
    func errorMessage(for error: any Error) -> String {
        guard let undoError = error as? FilesUndoError else { return strings.message(for: error) }
        switch undoError {
        case .rollback(let operation, let rollback):
            return strings(
                undoError.key, ["operation": errorMessage(for: operation), "rollback": errorMessage(for: rollback)])
        case .folderCleanupFailed(let operation, let cleanup):
            return strings(
                undoError.key, ["operation": errorMessage(for: operation), "cleanup": errorMessage(for: cleanup)])
        default:
            return strings(undoError.key)
        }
    }

    /// The current folder path below the root, with components separated by `/`; empty at the root.
    public var currentPath: String { path.joined(separator: "/") }

    /// The path below the root of an entry of the current folder.
    public func relative(_ name: String) -> String { (path + [name]).joined(separator: "/") }

    /// Rows as shown: hidden files and the filter applied, folders first.
    var visibleRows: [FileEntry] {
        let query = filter.trimmingCharacters(in: .whitespaces)
        let shown = items.filter { row in
            (showsHidden || !row.isHidden) && (query.isEmpty || row.name.localizedCaseInsensitiveContains(query))
        }
        let sorted = shown.sorted(using: sortOrder)
        return sorted.filter(\.isDirectory) + sorted.filter { !$0.isDirectory }
    }

    var selectedRows: [FileEntry] { visibleRows.filter { selection.contains($0.name) } }

    // MARK: Navigation

    /// Opens a folder; `recordHistory` is false for back and forward themselves.
    public func navigate(to newPath: [String], recordHistory: Bool = true) {
        guard newPath != path else { return }
        if recordHistory {
            backStack.append(path)
            forwardStack = []
        }
        // The folder being left stays on screen as a column: keep its rows. Left
        // before it was listed, `items` is not its rows, and the column loads them.
        if itemsPath == path { columnListings[currentPath] = columnRows(items) }
        columnListings[newPath.joined(separator: "/")] = nil
        selection = []
        infoTarget = nil
        filter = ""
        let mode = viewMode(for: newPath)
        path = newPath
        // Opening a folder is not choosing its view, so nothing is remembered.
        isOpeningFolder = true
        viewMode = mode
        isOpeningFolder = false
    }

    @ObservationIgnored private var isOpeningFolder = false
    /// The folder `items` lists; nil before the first listing and after a failed one.
    @ObservationIgnored private var itemsPath: [String]?
    /// Whether a listing has ended, well or not.
    private(set) var hasListed = false
    /// Reloads under way; they can overlap.
    @ObservationIgnored private var reloads = 0

    /// A column's rows: hidden files as set, folders first, then by name.
    func columnRows(_ rows: [FileEntry]) -> [FileEntry] {
        let shown = rows.filter { showsHidden || !$0.isHidden }.sorted { $0.sortName < $1.sortName }
        return shown.filter(\.isDirectory) + shown.filter { !$0.isDirectory }
    }

    /// Lists a column that is not kept yet (opening column view deep inside a
    /// folder, or after the hidden-files setting changed).
    func loadColumn(_ folder: [String]) async {
        let key = folder.joined(separator: "/")
        guard columnListings[key] == nil, folder != path,
            let listed = try? await provider.list(key)
        else { return }
        columnListings[key] = columnRows(listed)
    }

    /// Opens the parent folder when the current folder is below the root.
    public func goUp() {
        guard !path.isEmpty else { return }
        navigate(to: Array(path.dropLast()))
    }

    /// Opens the previous folder in navigation history, when one is available.
    public func goBack() {
        guard let previous = backStack.popLast() else { return }
        forwardStack.append(path)
        navigate(to: previous, recordHistory: false)
    }

    /// Opens the next folder in navigation history, when one is available.
    public func goForward() {
        guard let next = forwardStack.popLast() else { return }
        backStack.append(path)
        navigate(to: next, recordHistory: false)
    }

    /// Opens a folder here; a file goes to `onOpenFile`, or to its default app.
    public func open(_ name: String, atLine line: Int? = nil) {
        guard let row = items.first(where: { $0.name == name }) else { return }
        if row.isDirectory {
            navigate(to: path + [name])
        } else if let onOpenFile = configuration.onOpenFile {
            onOpenFile(FilesOpenRequest(path: relative(name), name: name, size: row.size, line: line))
        } else if let url = try? provider.localURL(relative(name)) {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: Loading

    /// Lists the folder. Folder sizes are measured afterwards in the background,
    /// so actions never wait for them.
    public func reload() async {
        reloads += 1
        isLoading = true
        defer {
            reloads -= 1
            isLoading = reloads > 0
        }
        let listedPath = path
        do {
            let rows = try await provider.list(listedPath.joined(separator: "/"))
            guard listedPath == path else { return }
            items = rows
            itemsPath = listedPath
            hasListed = true
            // The root can appear or go away while the app runs.
            let isLocal = (try? provider.localURL("")) != nil
            if hasLocalFiles != isLocal { hasLocalFiles = isLocal }
            // Trim the selection on the next turn, not inside the table's update.
            let names = Set(rows.map(\.name))
            Task { @MainActor in
                guard self.path == listedPath else { return }
                self.selection = self.selection.filter(names.contains)
            }
        } catch {
            guard listedPath == path else { return }
            items = []
            itemsPath = nil
            hasListed = true
            messages?.show(FilesToast(.error, strings("files.toast.loadFailed")))
            return
        }
        measureFolders()
    }

    /// Measure four folders at a time and keep earlier sizes until refreshed.
    private func measureFolders() {
        sizeTask?.cancel()
        let folders = items.filter(\.isDirectory).map { relative($0.name) }
        let provider = provider
        sizeTask = Task { [weak self] in
            await withTaskGroup(of: (String, FolderSize?).self) { group in
                var pending = folders[...]
                func addNext() {
                    guard let key = pending.popFirst() else { return }
                    group.addTask { (key, try? await provider.folderSize(key)) }
                }
                for _ in 0..<4 { addNext() }
                while let (key, size) = await group.next() {
                    if Task.isCancelled {
                        group.cancelAll()
                        return
                    }
                    if let size { self?.folderSizes[key] = size }
                    addNext()
                }
            }
        }
    }

    // MARK: Selection

    var allSelected: Bool {
        let rows = visibleRows
        return !rows.isEmpty && rows.allSatisfy { selection.contains($0.name) }
    }

    func toggleSelectAll() {
        selection = allSelected ? [] : Set(visibleRows.map(\.name))
    }

    func toggle(_ name: String) {
        if selection.contains(name) { selection.remove(name) } else { selection.insert(name) }
    }

    // MARK: Favorites

    var isFavorite: Bool { favorites.contains(currentPath) }

    func toggleFavorite(_ relativePath: String? = nil) {
        let target = relativePath ?? currentPath
        if let index = favorites.firstIndex(of: target) {
            favorites.remove(at: index)
        } else {
            favorites.append(target)
        }
        let preferences = configuration.preferences
        preferences.defaults.set(favorites, forKey: preferences.favoritesKey(rootID: configuration.rootID))
    }

    func openFavorite(_ relativePath: String) {
        navigate(to: relativePath.split(separator: "/").map(String.init))
    }
}

private final class DefaultsObservation {
    let token: any NSObjectProtocol

    init(token: any NSObjectProtocol) {
        self.token = token
    }

    deinit {
        NotificationCenter.default.removeObserver(token)
    }
}

/// Entries the move sheet is choosing a folder for.
struct MoveRequest: Identifiable {
    let id = UUID()
    /// Paths relative to the root.
    let entries: [String]
    /// The folder the sheet opens in.
    let start: [String]

    init(entries: [String], start: [String]) {
        self.entries = entries
        self.start = start
    }
}

/// A running or finished action, shown next to the entry it acts on.
public struct FileActivity: Equatable {
    /// Whether an action is still running or has just finished.
    public enum State: Equatable {
        /// The action has not finished yet.
        case running
        /// The action succeeded and its result is being shown.
        case done
    }

    /// Where the activity popover is attached.
    public enum Anchor: Equatable {
        /// The row with this name in the current folder.
        case row(String)
        /// The folder itself (the path bar), for entries that are gone.
        case folder
    }

    /// A unique identity for this activity instance.
    public let id = UUID()
    /// The row or folder where the activity is shown.
    public var anchor: Anchor
    /// The status text shown in the popover.
    public var message: String
    /// Whether the action is still running.
    public var state: State

    /// Creates an activity with its anchor, status text and state.
    public init(anchor: Anchor, message: String, state: State) {
        self.anchor = anchor
        self.message = message
        self.state = state
    }
}
