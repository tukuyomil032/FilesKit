// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import FilesKit

@Suite("FilesGrouping")
@MainActor
struct FilesGroupingTests {
    private func strings() -> FilesStrings {
        FilesStrings(language: { "en" }, rootName: nil)
    }

    private func row(
        _ name: String,
        directory: Bool = false,
        size: UInt64 = 0,
        modified: Date = Date(timeIntervalSince1970: 1_800_000_000)
    ) -> FileEntry {
        FileEntry(name: name, isDirectory: directory, size: size, modified: modified)
    }

    @Test func noGroupingReturnsOneUntitledSectionEvenForEmptyRows() {
        let rows = [row("a.txt"), row("b.yml")]
        let sections = FilesGrouping.none.sections(rows, strings: strings(), folderSizes: { _ in nil })

        #expect(sections.count == 1)
        #expect(sections[0].id == "all")
        #expect(sections[0].title.isEmpty)
        #expect(sections[0].rows == rows)
        #expect(
            FilesGrouping.none.sections([], strings: strings(), folderSizes: { _ in nil }).map(\.id) == ["all"])
    }

    @Test func kindGroupingUsesTheIconKindAndKeepsRowsWithinEachSectionOrdered() {
        let rows = [
            row("z.txt"),
            row("b.yml"),
            row("a.txt"),
            row("logs", directory: true),
            row("paper.jar"),
        ]
        let sections = FilesGrouping.kind.sections(rows, strings: strings(), folderSizes: { _ in nil })

        #expect(sections.map(\.id) == ["folder", "config", "java", "text"])
        #expect(sections.first(where: { $0.id == "text" })?.rows.map(\.name) == ["z.txt", "a.txt"])
        #expect(sections.flatMap(\.rows).count == rows.count)
        #expect(
            FilesGrouping.kind.sections([], strings: strings(), folderSizes: { _ in nil }).isEmpty)
    }

    @Test func sizeGroupingUsesTheExactSmallAndMediumBoundaries() {
        let rows = [
            row("folder", directory: true),
            row("one-byte.txt", size: 1),
            row("below-medium.txt", size: 999_999),
            row("one-megabyte.txt", size: 1_000_000),
            row("below-large.txt", size: 99_999_999),
            row("one-hundred-megabytes.txt", size: 100_000_000),
        ]
        let sections = FilesGrouping.size.sections(rows, strings: strings(), folderSizes: { _ in nil })

        #expect(sections.map(\.id) == ["folders", "small", "medium", "large"])
        #expect(sections[0].rows.map(\.name) == ["folder"])
        #expect(sections[1].rows.map(\.name) == ["one-byte.txt", "below-medium.txt"])
        #expect(sections[2].rows.map(\.name) == ["one-megabyte.txt", "below-large.txt"])
        #expect(sections[3].rows.map(\.name) == ["one-hundred-megabytes.txt"])
    }

    @Test func modifiedGroupingUsesCalendarDayAndAgeBoundaries() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let calendar = Calendar.current
        // Noon may be after now in some time zones, so use a point between midnight and now.
        let midnight = calendar.startOfDay(for: now)
        let today = midnight.addingTimeInterval(now.timeIntervalSince(midnight) / 2)
        let yesterday = try #require(calendar.date(byAdding: .day, value: -1, to: today))
        let sixDaysAgo = try #require(calendar.date(byAdding: .day, value: -6, to: today))
        let sevenDaysAgo = try #require(calendar.date(byAdding: .day, value: -7, to: today))
        let twentyNineDaysAgo = try #require(calendar.date(byAdding: .day, value: -29, to: today))
        let thirtyDaysAgo = try #require(calendar.date(byAdding: .day, value: -30, to: today))
        let rows = [
            row("older.txt", modified: thirtyDaysAgo),
            row("month.txt", modified: twentyNineDaysAgo),
            row("week.txt", modified: sevenDaysAgo),
            row("yesterday.txt", modified: yesterday),
            row("today.txt", modified: today),
            row("six-days.txt", modified: sixDaysAgo),
        ]

        let sections = FilesGrouping.modified.sections(
            rows, strings: strings(), folderSizes: { _ in nil }, now: now)

        #expect(sections.map(\.id) == ["today", "yesterday", "week", "month", "older"])
        #expect(
            sections.map { $0.rows.map(\.name) } == [
                ["today.txt"], ["yesterday.txt"], ["six-days.txt"], ["month.txt", "week.txt"], ["older.txt"],
            ])
    }

    @Test func kindGroupingCoversEveryKindGroup() {
        struct KindCase {
            let entry: FileEntry
            let expected: FileKindGroup
        }
        let cases: [KindCase] = [
            KindCase(entry: row("folder", directory: true), expected: .folder),
            KindCase(entry: row("paper.yml"), expected: .config),
            KindCase(entry: row("latest.log"), expected: .log),
            KindCase(entry: row("plugin.java"), expected: .java),
            KindCase(entry: row("backup.zip"), expected: .archive),
            KindCase(entry: row("map.png"), expected: .image),
            KindCase(entry: row("run.sh"), expected: .script),
            KindCase(entry: row("readme.md"), expected: .text),
            KindCase(entry: row("source.rs"), expected: .code),
            KindCase(entry: row("level.dat"), expected: .other),
            KindCase(entry: row("data.lock"), expected: .other),
            KindCase(entry: row("data.unknown"), expected: .other),
        ]

        for item in cases {
            #expect(FileKindGroup(item.entry) == item.expected, "\(item.entry.name)")
        }
    }
}
