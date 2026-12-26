// SPDX-License-Identifier: MIT

import GlassKit
import SwiftUI

/// The Files toolbar's menu and popover buttons, and its » menu.
extension FilesToolbar {
    func menuLabel(_ symbol: String) -> some View {
        HStack(spacing: 3) {
            Image(systemName: symbol).font(.system(size: 16))
            Image(systemName: "chevron.down").font(.system(size: 9, weight: .bold)).foregroundStyle(.secondary)
        }
    }

    func groupSlot(width: CGFloat) -> GlassBarSlot {
        GlassBarSlot(
            id: "group", width: width, help: model.strings("native.files.groupBy"),
            isEnabled: model.viewMode != .columns,
            menu: {
                Picker(model.strings("native.files.groupBy"), selection: $model.grouping) {
                    ForEach(FilesGrouping.allCases) { Text(model.strings($0.titleKey)).tag($0) }
                }
                .pickerStyle(.inline)
            },
            label: { menuLabel(catalog.symbol("group")) })
    }

    func newSlot(width: CGFloat) -> GlassBarSlot {
        GlassBarSlot(
            id: "new", width: width, help: model.strings("native.files.new"), isEnabled: model.supports("new"),
            popover: GlassBarPopover(isPresented: $model.isShowingNew) {
                FilesNewPopover(model: model) { model.isShowingNew = false }
            },
            label: { menuLabel(catalog.symbol("new")) })
    }

    /// The four views folded into one menu when the window is narrow.
    func viewMenuSlot(width: CGFloat) -> GlassBarSlot {
        GlassBarSlot(
            id: "viewMenu", width: width, help: model.strings("native.files.menu.view"),
            menu: {
                Picker(model.strings("native.files.menu.view"), selection: $model.viewMode) {
                    ForEach(FilesViewMode.allCases) { mode in
                        Label(model.strings(mode.titleKey), systemImage: mode.symbol).tag(mode)
                    }
                }
                .pickerStyle(.inline)
            },
            label: { menuLabel(model.viewMode.symbol) })
    }

    /// The star: marks this folder, and lists the marked folders to jump to.
    func favoritesSlot(width: CGFloat) -> GlassBarSlot {
        GlassBarSlot(
            id: "favorites", width: width, help: model.strings("native.files.favorites"),
            menu: {
                Button(
                    model.strings(model.isFavorite ? "native.files.removeFavorite" : "native.files.addFavorite"),
                    systemImage: model.isFavorite ? "star.slash" : "star"
                ) {
                    model.toggleFavorite()
                }
                if !model.favorites.isEmpty {
                    Section(model.strings("native.files.favorites")) {
                        ForEach(model.favorites, id: \.self) { favorite in
                            Button(
                                Self.favoriteTitle(favorite, root: model.configuration.rootTitle()),
                                systemImage: "folder"
                            ) {
                                model.openFavorite(favorite)
                            }
                        }
                    }
                }
            },
            label: {
                Image(systemName: model.isFavorite ? "star.fill" : "star")
                    .font(.system(size: 16))
                    .foregroundStyle(model.isFavorite ? AnyShapeStyle(Color.yellow) : AnyShapeStyle(.primary))
            })
    }

    /// Share: the macOS share picker, opened under this button.
    func shareSlot(width: CGFloat) -> GlassBarSlot {
        let model = model
        let selection = selection
        let requests = shareRequests
        return GlassBarSlot(
            id: "share", width: width, help: catalog.title("share"),
            isEnabled: model.supports("share") && canActOnSelection,
            action: { shareRequests += 1 },
            label: {
                catalog.icon("share")
                    .font(.system(size: 16))
                    .background {
                        SharePickerAnchor(trigger: requests) { model.fileURLs(selection) }
                    }
            })
    }

    /// The buttons that did not fit, then the app's menu items.
    @ViewBuilder var overflowMenu: some View {
        let overflow = Self.overflowButtons(fitting.overflow)
        ForEach(overflow, id: \.self) { id in
            Button(catalog.title(id), systemImage: catalog.symbol(id)) { act(id) }
                .disabled(!isEnabled(id))
        }
        if let menu = extensions.overflowMenu {
            if !overflow.isEmpty { Divider() }
            menu()
        }
    }

    /// The favorites menu calls the root by its name.
    nonisolated static func favoriteTitle(_ favorite: String, root: String) -> String {
        favorite.isEmpty ? root : favorite
    }

    /// » lists the buttons that did not fit; spaces that did not fit are dropped.
    static func overflowButtons(_ overflow: [String]) -> [String] {
        overflow.filter { !ToolbarLayout.isSpace($0) }
    }
}
