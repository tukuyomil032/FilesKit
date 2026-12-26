// SPDX-License-Identifier: MIT

import Foundation

/// How the Files view sections a folder (icons, list and gallery).
public enum FilesGrouping: String, CaseIterable, Identifiable, Sendable {
    /// Shows entries together without section headings.
    case none
    /// Groups entries by their built-in or app-defined kind.
    case kind
    /// Groups entries by how recently they were modified.
    case modified
    /// Groups files by size and keeps folders in their own section.
    case size

    public var id: Self { self }

    var titleKey: String { "native.files.groupBy.\(rawValue)" }

    static func preferred(preferences: FilesPreferences) -> FilesGrouping {
        preferences.defaults.string(forKey: preferences.groupingKey).flatMap(Self.init(rawValue:)) ?? .none
    }

    /// One section: its heading and rows, in the rows' current order.
    struct Section: Identifiable {
        let id: String
        let title: String
        let rows: [FileEntry]
    }

    /// The rows split into sections in a fixed order; empty sections are left
    /// out, and `.none` is one untitled section.
    @MainActor
    func sections(
        _ rows: [FileEntry], strings: FilesStrings, extraKinds: [FilesKind] = [],
        folderSizes: (String) -> UInt64?, now: Date = .now
    ) -> [Section] {
        guard self != .none else { return [Section(id: "all", title: "", rows: rows)] }
        let kinds = self == .kind ? extraKinds : []
        let keyed = Dictionary(grouping: rows) { row in
            kinds.first(where: { $0.matches(row) })?.id ?? key(for: row, now: now)
        }
        return order(extraKinds: kinds.map(\.id)).compactMap { key in
            guard let rows = keyed[key] else { return nil }
            let title = kinds.first(where: { $0.id == key })?.title() ?? strings("native.files.group.\(key)")
            return Section(id: key, title: title, rows: rows)
        }
    }

    private func order(extraKinds: [String]) -> [String] {
        switch self {
        case .none: []
        case .kind:
            FileKindGroup.allCases.flatMap { kind in
                kind == .image ? [kind.rawValue] + extraKinds : [kind.rawValue]
            }
        case .modified: ["today", "yesterday", "week", "month", "older"]
        case .size: ["folders", "small", "medium", "large"]
        }
    }

    private func key(for row: FileEntry, now: Date) -> String {
        switch self {
        case .none: return "all"
        case .kind: return FileKindGroup(row).rawValue
        case .modified: return Self.age(of: row.modified, now: now)
        case .size:
            guard !row.isDirectory else { return "folders" }
            switch row.size {
            case ..<1_000_000: return "small"
            case ..<100_000_000: return "medium"
            default: return "large"
            }
        }
    }

    private static func age(of date: Date, now: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDate(date, inSameDayAs: now) { return "today" }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
            calendar.isDate(date, inSameDayAs: yesterday)
        {
            return "yesterday"
        }
        let days = calendar.dateComponents([.day], from: date, to: now).day ?? 0
        if days < 7 { return "week" }
        if days < 30 { return "month" }
        return "older"
    }
}

/// The kinds the "kind" grouping uses, decided from the default icon for the name.
enum FileKindGroup: String, CaseIterable, Sendable {
    case folder, config, log, java, archive, image, script, text, code, other

    init(_ row: FileEntry) {
        guard !row.isDirectory else {
            self = .folder
            return
        }
        switch FileIconCatalog.iconName(for: row.name, isDirectory: false) {
        case "settings", "yaml", "toml", "json": self = .config
        case "log": self = .log
        case "java": self = .java
        case "zip": self = .archive
        case "image": self = .image
        case "console": self = .script
        case "document", "markdown": self = .text
        case "lock", FileIconCatalog.plainFile: self = .other
        default: self = .code
        }
    }
}
