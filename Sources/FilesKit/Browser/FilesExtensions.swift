// SPDX-License-Identifier: MIT

import SwiftUI

/// One line an app adds to an entry's information: a title and its value.
public struct FilesFact: Hashable, Sendable {
    /// The fact's label.
    public var title: String
    /// The fact's displayed value.
    public var value: String

    /// Creates one line for an entry's information.
    public init(title: String, value: String) {
        self.title = title
        self.value = value
    }
}

/// An app's own action on the selected entries. It is a toolbar button the user
/// can add in Customize Toolbar, and an item of the right-click menu.
@MainActor
public struct FilesAction: Identifiable {
    /// Saved in the user's toolbar layout: keep it the same between versions.
    /// It must differ from FilesKit's own buttons (`FilesAction.reservedIDs`).
    public nonisolated let id: String
    /// The action label shown in the toolbar and context menu.
    public var title: String
    /// An SF Symbol's name.
    public var symbol: String
    /// Whether the action applies to these entries of the current folder. The
    /// toolbar button is dimmed otherwise, and the menu leaves the item out.
    public var isEnabled: ([FileEntry]) -> Bool
    /// Runs with the selected entries when the user chooses the action.
    public var run: ([FileEntry]) -> Void

    /// Creates an action. By default, it is enabled when at least one entry is selected.
    public init(
        id: String, title: String, symbol: String,
        isEnabled: @escaping ([FileEntry]) -> Bool = { !$0.isEmpty },
        run: @escaping ([FileEntry]) -> Void
    ) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.isEnabled = isEnabled
        self.run = run
    }

    /// The ids of FilesKit's own toolbar buttons.
    public nonisolated static let reservedIDs = Set(ToolbarLayout.allItems + ToolbarLayout.finderItems)
}

/// What an app adds to a Files view, handed down to its parts.
struct FilesExtensions {
    var facts: (@MainActor (FileEntry, String) async -> [FilesFact])?
    var actions: [FilesAction] = []
    var overflowMenu: (@MainActor () -> AnyView)?
}

extension EnvironmentValues {
    @Entry var filesExtensions = FilesExtensions()
}
