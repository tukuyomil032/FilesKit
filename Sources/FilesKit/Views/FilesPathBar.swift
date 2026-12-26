// SPDX-License-Identifier: MIT

import GlassKit
import SwiftUI

/// Finder's path bar under the list: the root, then each folder down to the
/// current one, as glass crumbs (GlassBreadcrumbBar); clicking a part opens
/// it, dropping files on a part moves them there. The current folder carries the
/// result of folder actions (FileActivityBubble).
struct FilesPathBar: View {
    @Bindable var model: FilesModel

    var body: some View {
        let parts = Self.parts(root: model.configuration.rootTitle(), path: model.path)
        HStack(spacing: 0) {
            // Crumbs push in going deeper and are drawn back going up; each
            // one above the current folder takes files dropped on it.
            GlassBreadcrumbBar(
                path: parts, look: .glass,
                open: { model.navigate(to: Self.target(of: $0, in: model.path)) },
                drop: { depth, payloads in
                    let entries = Self.dropEntries(payloads, in: model.path)
                    guard !entries.isEmpty else { return false }
                    Task { await model.move(entries, to: Self.target(of: depth, in: model.path)) }
                    return true
                },
                label: { depth, name in label(name, depth: depth, isCurrent: depth == parts.count - 1) }
            )
            Spacer(minLength: 8)
        }
        .font(.callout)
        .padding(.horizontal, 12)
        .frame(height: 30)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(model.strings("files.breadcrumb.label"))
    }

    @ViewBuilder
    private func label(_ name: String, depth: Int, isCurrent: Bool) -> some View {
        let label = Label(name, systemImage: depth == 0 ? model.configuration.rootSymbol : "folder.fill")
        if isCurrent {
            // The current folder carries the result of folder actions.
            label.popover(isPresented: folderActivityShown, arrowEdge: .top) {
                if let activity = model.activity { FileActivityBubble(activity: activity) }
            }
        } else {
            label
        }
    }

    private var folderActivityShown: Binding<Bool> {
        Binding(
            get: { model.activity?.anchor == .folder },
            set: { shown in
                if Self.clearsActivity(shown: shown, model.activity) { model.activity = nil }
            }
        )
    }

    /// The root, then each folder of the path.
    nonisolated static func parts(root: String, path: [String]) -> [String] {
        [root] + path
    }

    /// Clicking the part at `depth` opens the folder it names (0 = the root).
    nonisolated static func target(of depth: Int, in path: [String]) -> [String] {
        Array(path.prefix(depth))
    }

    /// Entries dragged from the list, relative to the root; other
    /// strings (text dragged in from elsewhere) are ignored.
    nonisolated static func dropEntries(_ payloads: [String], in path: [String]) -> [String] {
        payloads.compactMap(FileDrag.name(from:)).map { (path + [$0]).joined(separator: "/") }
    }

    /// Closing the folder bubble clears a finished folder activity; one still
    /// running, or anchored elsewhere, stays.
    static func clearsActivity(shown: Bool, _ activity: FileActivity?) -> Bool {
        !shown && activity?.anchor == .folder && activity?.state == .done
    }
}
