// SPDX-License-Identifier: MIT

import FilesKit
import GlassKit
import SwiftUI

// docs:begin toolbar-action
struct WordCountBrowser: View {
    let model: FilesModel
    @State private var result = ""
    @State private var isShowingResult = false

    var body: some View {
        FilesBrowser(model: model)
            .filesActions([
                FilesAction(
                    id: "count-words", title: "Count Words", symbol: "textformat.123",
                    isEnabled: { entries in !entries.isEmpty && entries.allSatisfy { !$0.isDirectory } },
                    run: count)
            ])
            .alert(result, isPresented: $isShowingResult) {}
    }

    private func count(_ entries: [FileEntry]) {
        let words = entries.reduce(0) { total, entry in
            guard let url = try? model.provider.localURL(model.relative(entry.name)),
                let text = try? String(contentsOf: url, encoding: .utf8)
            else { return total }
            return total + text.split(whereSeparator: \.isWhitespace).count
        }
        result = "\(words) words"
        isShowingResult = true
    }
}
// docs:end toolbar-action

// docs:begin toolbar-facts
struct BrowserWithFacts: View {
    let model: FilesModel

    var body: some View {
        FilesBrowser(model: model)
            .filesFacts { entry, path in
                guard entry.name.hasSuffix(".png") else { return [] }
                return [
                    FilesFact(title: "Camera", value: "Field Camera 2"),
                    FilesFact(title: "Album", value: path.components(separatedBy: "/").first ?? "None"),
                ]
            }
    }
}
// docs:end toolbar-facts

// docs:begin toolbar-overflow
struct BrowserWithMenu: View {
    let model: FilesModel
    let sync: () -> Void

    var body: some View {
        FilesBrowser(model: model)
            .filesOverflowMenu {
                Button("Sync Now", systemImage: "arrow.triangle.2.circlepath", action: sync)
                Button("Refresh", systemImage: "arrow.clockwise") { Task { await model.reload() } }
            }
    }
}
// docs:end toolbar-overflow

// docs:begin toolbar-bad
@MainActor
func conflictingTrashAction() -> FilesAction {
    FilesAction(id: "trash", title: "Review", symbol: "checkmark.seal") { _ in
        print("Review selection")
    }
}
// docs:end toolbar-bad

/// Opens the customize sheet once the window knows its width.
private struct CustomizingBrowser: View {
    let model: FilesModel

    var body: some View {
        WordCountBrowser(model: model)
            .task {
                try? await Task.sleep(for: .seconds(1))
                model.isCustomizingToolbar = true
            }
    }
}

extension Example {
    static let toolbar: [Example] = [
        Example("toolbar-action", duration: 5.6) { folder in
            // As if Count Words had been dragged onto the toolbar.
            UserDefaults.standard.set(
                ["back", "forward", "flex", "icons", "list", "columns", "gallery", "space-1", "count-words"],
                forKey: "files.toolbar.layout")
            UserDefaults.standard.set(true, forKey: "files.toolbar.layout.flexAdded")
            return WordCountBrowser(model: try sampleModel(at: folder))
        } play: { hand in
            await hand.wait(0.3)
            await hand.select("README.md")
            await hand.wait(0.5)
            await hand.click("Count Words")
            await hand.wait(1.4)
            await hand.clickControl("OK")
            await hand.wait(0.4)
            await hand.rest()
        },
        Example("toolbar-facts", duration: 4.8) { folder in
            BrowserWithFacts(
                model: try sampleModel(at: folder, path: ["Photos"], view: .columns))
        } play: { hand in
            await hand.wait(0.3)
            await hand.click("Coast.png")
            await hand.wait(1.2)
            await hand.click("Dunes.png")
            await hand.wait(1)
            await hand.rest()
        },
        Example("toolbar-overflow", width: 700, duration: 3.8, margin: 66) { folder in
            BrowserWithMenu(model: try sampleModel(at: folder), sync: {})
        } play: { hand in
            await hand.wait(0.3)
            await hand.choose("Sync Now", inMenu: "»", stay: 1.2)
            await hand.rest()
        },
        Example("toolbar-customize", width: 1000, height: 560, duration: 7) { folder in
            CustomizingBrowser(model: try sampleModel(at: folder))
        } play: { hand in
            await hand.wait(0.3)
            await hand.drag(
                "Count Words", as: "count-words", over: [("Move to Trash", 12)],
                image: GlassBarDragPreview { Image(systemName: "textformat.123") }.offset(x: -22, y: -22),
                each: { _ = GlassBarDrag.shared.begin("count-words") })
            await hand.wait(0.9)
            await hand.clickControl("Done")
            await hand.wait(0.8)
            await hand.rest()
        },
    ]
}
