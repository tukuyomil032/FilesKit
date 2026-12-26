// SPDX-License-Identifier: MIT

import SwiftUI

/// Loading, empty-folder and no-match states drawn over any Files view, and
/// the highlight while Finder files are dragged in.
struct FilesStateOverlay: View {
    let model: FilesModel
    var isDropTargeted = false

    var body: some View {
        ZStack {
            switch Self.state(
                hasListed: model.hasListed, isLoading: model.isLoading, hasItems: !model.items.isEmpty,
                hasVisibleRows: !model.visibleRows.isEmpty, isFiltering: !model.filter.isEmpty)
            {
            case .loading:
                ProgressView(model.strings("files.loading"))
            case .emptyFolder:
                ContentUnavailableView(model.strings("files.emptyFolder"), systemImage: "folder")
                    .allowsHitTesting(false)
            case .noMatches:
                ContentUnavailableView(model.strings("native.files.noMatches"), systemImage: "magnifyingglass")
                    .allowsHitTesting(false)
            case nil:
                EmptyView()
            }
            if isDropTargeted, model.canWrite {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.accentColor, style: StrokeStyle(lineWidth: 2, dash: [6, 4]))
                    .background(Color.accentColor.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                    .overlay(alignment: .bottom) {
                        Label(model.strings("files.dropHint"), systemImage: "square.and.arrow.down")
                            .padding(10)
                            .background(.regularMaterial, in: Capsule())
                            .padding(16)
                    }
                    .padding(6)
                    .allowsHitTesting(false)
            }
        }
    }

    enum State: Equatable { case loading, emptyFolder, noMatches }

    /// The spinner only while a first load has nothing yet (a reload keeps
    /// the old rows); empty or no-match once loaded; nil when rows show, and
    /// before the first load starts: nothing is known about the folder then.
    nonisolated static func state(
        hasListed: Bool, isLoading: Bool, hasItems: Bool, hasVisibleRows: Bool, isFiltering: Bool
    ) -> State? {
        if isLoading && !hasItems { return .loading }
        guard hasListed, !hasVisibleRows, !isLoading else { return nil }
        return isFiltering ? .noMatches : .emptyFolder
    }
}
