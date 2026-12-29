// SPDX-License-Identifier: MIT

import GlassKit
import SwiftUI

/// Chooses where entries move to by browsing folders instead of typing a
/// path: the path as buttons from the root down, then the folders
/// inside the one being browsed.
struct MoveDestinationSheet: View {
    let model: FilesModel
    let request: MoveRequest
    let move: ([String]) -> Void
    @Environment(\.dismiss) private var dismiss

    @State private var browsed: [String]
    @State private var folders: [String] = []
    @State private var isLoading = false
    @State private var loadError: String?

    init(model: FilesModel, request: MoveRequest, move: @escaping ([String]) -> Void) {
        self.model = model
        self.request = request
        self.move = move
        _browsed = State(initialValue: request.start)
    }

    private var browsedPath: String { browsed.joined(separator: "/") }

    private func isInsideMoved(_ path: String) -> Bool { Self.isInside(path, entries: request.entries) }

    private var isCurrentLocation: Bool { Self.isCurrentLocation(browsedPath, entries: request.entries) }

    /// Entries cannot go into themselves or anything inside them.
    nonisolated static func isInside(_ path: String, entries: [String]) -> Bool {
        entries.contains { path == $0 || path.hasPrefix($0 + "/") }
    }

    /// Moving into the folder the entries are already in does nothing.
    nonisolated static func isCurrentLocation(_ path: String, entries: [String]) -> Bool {
        entries.allSatisfy { entry in
            entry.split(separator: "/").dropLast().joined(separator: "/") == path
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(model.strings("native.files.moveTitle", ["subject": subject]))
                .font(.headline)
            pathBar
            list
            if let loadError {
                Text(loadError)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            HStack {
                if isCurrentLocation {
                    Text(model.strings("native.files.currentLocation"))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(model.strings("common.cancel")) { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button(model.strings("native.files.moveHere")) {
                    move(browsed)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(isCurrentLocation || isInsideMoved(browsedPath))
                .glassButtonStyle(prominent: true)
            }
            .glassButtonStyle()
        }
        .padding(20)
        .frame(width: 460, height: 420)
        .task(id: browsed) { await load() }
    }

    private var subject: String { Self.subject(request.entries, strings: model.strings) }

    /// "“config.yml”" for one entry, "3 items" for several.
    static func subject(_ entries: [String], strings: FilesStrings) -> String {
        entries.count == 1
            ? strings("native.files.quoted", ["name": entries[0].split(separator: "/").last.map(String.init) ?? ""])
            : strings("native.files.itemCount", ["count": entries.count])
    }

    private var pathBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 2) {
                crumb(model.configuration.rootTitle(), depth: 0, symbol: model.configuration.rootSymbol)
                ForEach(Array(browsed.enumerated()), id: \.offset) { index, name in
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                    crumb(name, depth: index + 1, symbol: nil)
                }
            }
        }
    }

    private func crumb(_ title: String, depth: Int, symbol: String?) -> some View {
        Button {
            browsed = Array(browsed.prefix(depth))
        } label: {
            if let symbol { Label(title, systemImage: symbol) } else { Text(title) }
        }
        .buttonStyle(.borderless)
        .fontWeight(depth == browsed.count ? .semibold : .regular)
        .foregroundStyle(depth == browsed.count ? .primary : .secondary)
        .lineLimit(1)
    }

    private var list: some View {
        List {
            if !browsed.isEmpty {
                Button {
                    browsed.removeLast()
                } label: {
                    Label(model.strings("files.toolbar.goUp"), systemImage: "arrow.turn.left.up")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            ForEach(folders, id: \.self) { name in
                let path = (browsed + [name]).joined(separator: "/")
                let blocked = isInsideMoved(path)
                Button {
                    browsed.append(name)
                } label: {
                    HStack {
                        Label {
                            Text(name)
                        } icon: {
                            FileIconView(model, name: name, isDirectory: true)
                        }
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(blocked)
                .opacity(blocked ? 0.4 : 1)
            }
        }
        .listStyle(.bordered)
        .alternatingRowBackgrounds()
        .overlay {
            if isLoading && folders.isEmpty {
                ProgressView()
            } else if !isLoading && folders.isEmpty && loadError == nil {
                Text(model.strings("native.files.noFolders"))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func load() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let items = try await model.provider.list(browsedPath)
            folders = items.filter(\.isDirectory).map(\.name).sorted {
                $0.localizedStandardCompare($1) == .orderedAscending
            }
            loadError = nil
        } catch {
            folders = []
            loadError = model.errorMessage(for: error)
        }
    }
}
