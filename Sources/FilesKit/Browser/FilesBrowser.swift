// SPDX-License-Identifier: MIT

import AppKit
import GlassKit
import SwiftUI

/// The Files view: a toolbar in the window's toolbar row, the current folder in
/// one of four views, and Finder's path bar under it.
///
/// Put it in a window, and `FilesCommands` in the app's commands. An app adds
/// what it knows with `filesFacts`, `filesActions` and `filesOverflowMenu`,
/// called right on this view.
public struct FilesBrowser: View {
    private let model: FilesModel
    private var extensions = FilesExtensions()
    /// Tells this browser from another one of the same model.
    @State private var id = UUID()

    /// Creates a browser backed by `model`; keep that model alive outside this view.
    public init(model: FilesModel) {
        self.model = model
    }

    /// Adds lines to an entry's information (Get Info, and the side pane of the
    /// column and gallery views). Called with the entry and its path below the
    /// root, each time an entry is shown.
    public func filesFacts(
        _ facts: @escaping @MainActor (_ entry: FileEntry, _ path: String) async -> [FilesFact]
    ) -> FilesBrowser {
        var copy = self
        copy.extensions.facts = facts
        return copy
    }

    /// Adds buttons to Customize Toolbar and items to the right-click menu.
    public func filesActions(_ actions: [FilesAction]) -> FilesBrowser {
        var copy = self
        copy.extensions.actions = actions
        return copy
    }

    /// Adds items to the toolbar's » menu, which is then always shown.
    public func filesOverflowMenu(@ViewBuilder _ menu: @escaping @MainActor () -> some View) -> FilesBrowser {
        var copy = self
        copy.extensions.overflowMenu = { AnyView(menu()) }
        return copy
    }

    public var body: some View {
        @Bindable var model = model
        browser
            .toolbar { toolbarContent }
            .toolbar(removing: .title)
            // A right-click in the toolbar row offers Customize Toolbar…, as Finder does.
            .background {
                ToolbarCustomizeMenuHost(title: model.strings("native.files.menu.customizeToolbar")) {
                    model.isCustomizingToolbar = true
                }
            }
            // Not a sheet: the toolbar stays live, so buttons can be dropped on it.
            .toolbarEditorPopover(isPresented: model.inFrontBrowser(id, $model.isCustomizingToolbar, closed: false)) {
                FilesToolbarEditor(layout: toolbarLayout, catalog: catalog) { model.isCustomizingToolbar = false }
            }
            // The right side folds by the window's width, as Finder's does. The new width is
            // applied after the current layout pass: changing the toolbar's items while AppKit
            // lays the toolbar out (a panel opening beside this column narrows it) made
            // NSToolbarItemViewer throw and the app crash.
            .onGeometryChange(for: CGFloat.self) {
                $0.size.width
            } action: { width in
                Task { @MainActor in
                    if model.browserWidth != width { model.browserWidth = width }
                }
            }
            .onAppear { model.browserAppeared(id) }
            .onDisappear { model.browserDisappeared(id) }
            .task(id: model.path) { await model.reload() }
            .onChange(of: model.showsHidden, initial: true) {
                let visible = Self.visibleSelection(model.selection, showsHidden: model.showsHidden)
                if visible != model.selection { model.selection = visible }
            }
            .sheet(item: model.inFrontBrowser(id, $model.moveRequest, closed: nil)) { request in
                MoveDestinationSheet(model: model, request: request) { target in
                    Task { await model.move(request.entries, to: target) }
                }
            }
            .environment(\.filesExtensions, extensions)
            .standardFilesFeedback(for: model)
    }

    // MARK: Toolbar

    private var catalog: FilesToolbarCatalog {
        FilesToolbarCatalog(strings: model.strings, actions: extensions.actions)
    }

    private var toolbarLayout: ToolbarLayout {
        .shared(preferences: model.configuration.preferences, actionIDs: extensions.actions.map(\.id))
    }

    /// The two sides of the flexible space, each a bar of its own.
    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        let left = bar(.left)
        let right = bar(.right)
        if #available(macOS 26, *) {
            ToolbarItem(placement: .navigation) { left }.sharedBackgroundVisibility(.hidden)
            ToolbarSpacer(.flexible)
            ToolbarItem(placement: .primaryAction) { right }.sharedBackgroundVisibility(.hidden)
        } else {
            ToolbarItem(placement: .navigation) { left }
            ToolbarItem(placement: .primaryAction) { right }
        }
    }

    private func bar(_ side: FilesToolbar.Side) -> FilesToolbar {
        FilesToolbar(side: side, model: model, layout: toolbarLayout, extensions: extensions, catalog: catalog)
    }

    // MARK: Folder

    /// The folder in its view and the path bar. Search is always on the
    /// toolbar (⌘F widens it); ⌘C, ⌘V and ⌘Z act on files here and on text
    /// in a field.
    private var browser: some View {
        VStack(spacing: 0) {
            // Not animated: an animation that reaches the AppKit table keeps it re-measuring.
            layout
            FilesPathBar(model: model)
        }
        .background { FilesShortcuts(model: model) }
        .onCommand(#selector(NSText.copy(_:))) { model.copyItems(model.selection) }
        .onCommand(#selector(NSText.paste(_:))) { Task { await model.paste(move: false) } }
        .onCommand(Selector(("undo:"))) { model.undo() }
        .onCommand(Selector(("redo:"))) { model.redo() }
        // The View and Go menus act on this model while the browser shows.
        .focusedSceneValue(\.filesModel, model)
    }

    /// The current folder in its view, cross-fading when the view changes.
    private var layout: some View {
        ZStack {
            switch model.viewMode {
            case .icons: FilesIconGridView(model: model).transition(.motionFade)
            case .list: FilesListView(model: model).transition(.motionFade)
            case .columns: FilesColumnView(model: model).transition(.motionFade)
            case .gallery: FilesGalleryView(model: model).transition(.motionFade)
            }
        }
        .animation(Motion.standard, value: model.viewMode)
    }

    /// Hiding dotfiles also deselects them, so actions never reach rows the
    /// user cannot see.
    nonisolated static func visibleSelection(_ selection: Set<String>, showsHidden: Bool) -> Set<String> {
        showsHidden ? selection : selection.filter { !$0.hasPrefix(".") }
    }
}
