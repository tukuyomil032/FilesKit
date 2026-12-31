// SPDX-License-Identifier: MIT

import SwiftUI
import Testing

@testable import FilesKit

@Suite("File clicks", .serialized)
@MainActor
struct FileClicksTests {
    @MainActor private final class Log { var events: [String] = [] }

    private func stage(_ log: Log) -> ClickStage {
        ClickStage(
            size: CGSize(width: 100, height: 40),
            Color.gray.contentShape(Rectangle())
                .fileClicks(select: { log.events.append("select") }, open: { log.events.append("open") }))
    }

    @Test func aClickSelects() async {
        let log = Log()
        let stage = stage(log)
        defer { stage.close() }
        stage.click(at: CGPoint(x: 50, y: 20))
        #expect(await stage.wait { log.events == ["select"] })
    }

    /// The selection comes first: a click does not wait to see whether a second one follows.
    @Test func aDoubleClickSelectsAndThenOpensOnce() async {
        let log = Log()
        let stage = stage(log)
        defer { stage.close() }
        stage.click(at: CGPoint(x: 50, y: 20))
        stage.click(at: CGPoint(x: 50, y: 20), count: 2)
        #expect(await stage.wait { log.events.contains("open") })
        #expect(log.events.first == "select")
        #expect(log.events.filter { $0 == "open" }.count == 1)
    }

    /// A click on a file of a folder further up makes that folder the current one.
    @Test func columnsSelectOnAClickAndOpenOnADoubleClick() async throws {
        let root = try TestDirectory.make("clicks")
        let log = Log()
        try FileManager.default.createDirectory(at: root.appending(path: "a"), withIntermediateDirectories: true)
        try Data("text".utf8).write(to: root.appending(path: "b.txt"))
        let model = FilesModel(
            provider: try LocalFileSystem(root: root),
            configuration: FilesConfiguration(
                rootID: "clicks", rootTitle: { "Lobby" }, preferences: FilesPreferences(defaults: TestDefaults.make()),
                onOpenFile: { log.events.append($0.path) }))
        await model.reload()
        model.navigate(to: ["a"])
        await model.reload()
        await model.loadColumn([])
        let stage = ClickStage(size: CGSize(width: 900, height: 300), FilesColumnView(model: model))
        defer { stage.close() }
        try? await Task.sleep(for: .milliseconds(300))
        let row = CGPoint(x: 100, y: 6 + 25 + 12)
        stage.click(at: row)
        #expect(
            await stage.wait { model.path.isEmpty && model.selection == ["b.txt"] })
        await model.reload()
        try? await Task.sleep(for: .milliseconds(100))
        stage.click(at: row)
        stage.click(at: row, count: 2)
        #expect(await stage.wait { log.events == ["b.txt"] })
    }
}
