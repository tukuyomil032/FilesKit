// SPDX-License-Identifier: MIT

import SwiftUI

extension FocusedValues {
    /// Set while the Files view is active so its commands follow the focused window.
    @Entry var filesModel: FilesModel?
}

/// The menu commands of the Files view in the focused window: New Folder with
/// Selection, Move Item Here, the View menu's items and the Go menu.
public struct FilesCommands: Commands {
    @FocusedValue(\.filesModel) private var model
    private let strings: FilesStrings
    private let rootTitle: (() -> String)?

    /// `language` is "en" or "ja", as in `FilesConfiguration`. `rootTitle` is
    /// what the Go menu calls a favorite that is the root itself; nil uses the
    /// root's own name.
    public init(
        language: @escaping () -> String = { FilesConfiguration.systemLanguage }, rootTitle: (() -> String)? = nil
    ) {
        strings = FilesStrings(language: language, rootName: nil)
        self.rootTitle = rootTitle
    }

    public var body: some Commands {
        CommandGroup(after: .newItem) {
            Button(strings("native.files.toolbarNewFolderWithSelection")) {
                guard let model else { return }
                Task { await model.newFolderWithSelection(model.selection) }
            }
            .keyboardShortcut("n", modifiers: [.command, .control])
            .disabled(!Self.isEnabled(.newFolderWithSelection, model))
        }

        // ⌘C and ⌘V are the standard items: the file list answers them
        // (FilesBrowser's onCommand), a text field keeps its own.
        CommandGroup(after: .pasteboard) {
            Button(strings("native.files.pasteMove")) {
                guard let model else { return }
                Task { await model.paste(move: true) }
            }
            .keyboardShortcut("v", modifiers: [.command, .option])
            .disabled(!Self.isEnabled(.pasteMove, model))
        }

        CommandGroup(after: .toolbar) {
            Group {
                ForEach(FilesViewMode.allCases) { mode in
                    Toggle(isOn: viewModeBinding(mode)) {
                        Label(strings("native.files.menu.view.\(mode.rawValue)"), systemImage: mode.symbol)
                    }
                    .keyboardShortcut(KeyEquivalent(mode.shortcut), modifiers: .command)
                }

                Divider()

                Menu(strings("native.files.menu.groupBy")) {
                    ForEach(FilesGrouping.allCases) { grouping in
                        Toggle(isOn: groupingBinding(grouping)) {
                            Text(strings(grouping.titleKey))
                        }
                    }
                }

                Divider()

                Toggle(isOn: hiddenFilesBinding) {
                    Label(strings("native.files.showHidden"), systemImage: "eye")
                }
                .keyboardShortcut(".", modifiers: [.command, .shift])

                Button(strings("native.files.menu.customizeToolbar")) {
                    model?.isCustomizingToolbar = true
                }
            }
            .disabled(model == nil)
        }

        CommandMenu(strings("native.files.menu.go")) {
            Group {
                Button(strings("native.files.back")) { model?.goBack() }
                    .keyboardShortcut("[", modifiers: .command)
                    .disabled(!Self.isEnabled(.back, model))
                Button(strings("native.files.forward")) { model?.goForward() }
                    .keyboardShortcut("]", modifiers: .command)
                    .disabled(!Self.isEnabled(.forward, model))
                Button(strings("native.files.menu.up")) { model?.goUp() }
                    .keyboardShortcut(.upArrow, modifiers: .command)
                    .disabled(!Self.isEnabled(.up, model))

                Divider()

                Section(strings("native.files.favorites")) {
                    ForEach(model?.favorites ?? [], id: \.self) { favorite in
                        Button(favoriteTitle(favorite)) { model?.openFavorite(favorite) }
                    }
                }
            }
            .disabled(model == nil)
        }
    }

    private var hiddenFilesBinding: Binding<Bool> {
        Binding(
            get: { model?.showsHidden ?? false },
            set: { model?.showsHidden = $0 }
        )
    }

    private func viewModeBinding(_ mode: FilesViewMode) -> Binding<Bool> {
        Binding(
            get: { model?.viewMode == mode },
            set: { if $0 { model?.viewMode = mode } }
        )
    }

    private func groupingBinding(_ grouping: FilesGrouping) -> Binding<Bool> {
        Binding(
            get: { model?.grouping == grouping },
            set: { if $0 { model?.grouping = grouping } }
        )
    }

    private func favoriteTitle(_ path: String) -> String {
        Self.favoriteTitle(path, root: rootTitle?() ?? model?.configuration.rootTitle() ?? "")
    }

    /// A favorite's last folder; the root has none.
    nonisolated static func favoriteTitle(_ path: String, root: String) -> String {
        path.split(separator: "/").last.map(String.init) ?? root
    }

    enum Item { case newFolderWithSelection, pasteMove, back, forward, up }

    /// Every item needs a focused Files view; then its own condition.
    static func isEnabled(_ item: Item, _ model: FilesModel?) -> Bool {
        guard let model else { return false }
        switch item {
        case .newFolderWithSelection:
            return model.supports("newFolderWithSelection") && !model.selection.isEmpty && !model.isBusy
        case .pasteMove: return model.supports("paste") && !model.isBusy
        case .back: return !model.backStack.isEmpty
        case .forward: return !model.forwardStack.isEmpty
        case .up: return !model.path.isEmpty
        }
    }
}
