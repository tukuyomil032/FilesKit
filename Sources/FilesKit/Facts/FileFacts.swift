// SPDX-License-Identifier: MIT

import AppKit
import GlassKit
import SwiftUI

/// What the Files view tells about one entry: kind, size, item count, dates
/// and its path (click to copy), plus lines, encoding and line endings for
/// text files. Shared by the column/gallery side pane and the ⌘I popover.
struct FileFacts: View {
    let model: FilesModel
    let row: FileEntry
    @State private var text: TextFacts?
    /// The app's own (FilesBrowser.filesFacts).
    @State private var added: [FilesFact] = []
    @State private var copied = false
    @Environment(\.filesExtensions) private var extensions

    private var locale: Locale { Locale(identifier: model.configuration.language()) }
    private var relativePath: String { model.relative(row.name) }

    var body: some View {
        Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 6) {
            fact("native.files.kind", model.kindTitle(for: row))
            fact("native.files.size", sizeText)
            if let count = row.childCount {
                fact("native.files.items", count.formatted(.number.locale(locale)))
            }
            if let created = row.created { fact("native.files.created", dateText(created)) }
            fact("native.files.modified", dateText(row.modified))
            if let text {
                fact("native.files.lines", text.lines.formatted(.number.locale(locale)))
                fact(
                    "native.files.encoding",
                    model.strings(text.hasBOM ? "native.files.encoding.utf8bom" : "native.files.encoding.utf8"))
                fact("native.files.lineEndings", model.strings(text.lineEndingKey))
            }
            ForEach(added, id: \.self) { fact(title: $0.title, $0.value) }
            GridRow {
                Text(model.strings("native.files.where"))
                    .foregroundStyle(.secondary)
                    .gridColumnAlignment(.trailing)
                pathButton
            }
        }
        .font(.callout)
        .animation(Motion.standard, value: text)
        .animation(Motion.standard, value: added)
        .task(id: "\(relativePath)@\(row.modified.timeIntervalSince1970)@\(locale.identifier)") {
            text = await TextFacts.load(url: try? model.provider.localURL(relativePath), row: row)
            added = await extensions.facts?(row, relativePath) ?? []
        }
    }

    private var pathButton: some View {
        Button {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(relativePath, forType: .string)
            withAnimation(Motion.snappy) { copied = true }
            Task {
                try? await Task.sleep(for: .seconds(1.5))
                withAnimation(Motion.snappy) { copied = false }
            }
        } label: {
            HStack(spacing: 4) {
                Text(relativePath)
                    .lineLimit(2)
                    .truncationMode(.middle)
                    .multilineTextAlignment(.leading)
                Image(systemName: copied ? "checkmark" : "doc.on.doc")
                    .foregroundStyle(copied ? Color.green : .secondary)
                    .contentTransition(.symbolEffect(.replace))
            }
        }
        .buttonStyle(.plain)
        .help(model.strings("native.files.copyPath"))
    }

    private func fact(_ key: String, _ value: String) -> some View {
        fact(title: model.strings(key), value)
    }

    private func fact(title: String, _ value: String) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
                .gridColumnAlignment(.trailing)
            Text(value)
                .monospacedDigit()
                .textSelection(.enabled)
        }
    }

    private var sizeText: String {
        guard row.isDirectory else { return FilesListView.bytes(row.size, language: model.configuration.language()) }
        guard let size = model.folderSizes[relativePath] else { return "…" }
        return FilesListView.bytes(size.bytes, language: model.configuration.language()) + (size.complete ? "" : "+")
    }

    private func dateText(_ date: Date) -> String {
        date.formatted(.dateTime.year().month(.twoDigits).day(.twoDigits).hour().minute().locale(locale))
    }
}
