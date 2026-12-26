// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

// docs:begin views-code
@MainActor
func showPhotos(in model: FilesModel) {
    model.navigate(to: ["Photos"])
    model.viewMode = .gallery
}

@MainActor
func showEverythingByKind(in model: FilesModel) {
    model.navigate(to: [])
    model.viewMode = .icons
    model.grouping = .kind
    model.showsHidden = true
}
// docs:end views-code

// docs:begin views-selection
struct BrowserWithStatus: View {
    let model: FilesModel

    var body: some View {
        VStack(spacing: 0) {
            FilesBrowser(model: model)
            Divider()
            Text(status)
                .foregroundStyle(.secondary)
                .padding(8)
        }
    }

    private var status: String {
        let selected = model.items.filter { model.selection.contains($0.name) }
        guard !selected.isEmpty else { return "\(model.items.count) items" }
        let bytes = selected.reduce(0) { $0 + Int64($1.size) }
        return "\(selected.count) selected, \(bytes.formatted(.byteCount(style: .file)))"
    }
}
// docs:end views-selection

// docs:begin views-controls
struct BrowserWithControls: View {
    @Bindable var model: FilesModel

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Picker("View", selection: $model.viewMode) {
                    ForEach(FilesViewMode.allCases) { mode in
                        Label(mode.rawValue.capitalized, systemImage: mode.symbol).tag(mode)
                    }
                }

                Picker("Group", selection: $model.grouping) {
                    ForEach(FilesGrouping.allCases) { grouping in
                        Text(grouping.rawValue.capitalized).tag(grouping)
                    }
                }
            }

            TextField("Filter this folder", text: $model.filter)
            FilesBrowser(model: model)
        }
    }
}
// docs:end views-controls

// docs:begin views-bad
struct SeparateControlModel: View {
    @Bindable var controlsModel: FilesModel
    let browserModel: FilesModel

    var body: some View {
        VStack {
            Picker("View", selection: $controlsModel.viewMode) {
                ForEach(FilesViewMode.allCases) { mode in
                    Text(mode.rawValue.capitalized).tag(mode)
                }
            }
            FilesBrowser(model: browserModel)
        }
    }
}
// docs:end views-bad

extension Example {
    static let views: [Example] = [
        Example("views-modes", duration: 8.2) { folder in
            FilesBrowser(model: try sampleModel(at: folder, path: ["Photos"], view: .icons))
        } play: { hand in
            await hand.wait(0.3)
            await hand.click("List")
            await hand.wait(0.9)
            await hand.click("Columns", over: 0.3)
            await hand.wait(0.4)
            await hand.click("Night Sky.png")
            await hand.wait(0.9)
            await hand.click("Gallery")
            await hand.wait(1.1)
            await hand.click("Icons", over: 0.4)
            await hand.wait(0.4)
            await hand.rest()
        },
        Example("views-group", duration: 4.4) { folder in
            FilesBrowser(model: try sampleModel(at: folder, view: .icons))
        } play: { hand in
            await hand.wait(0.3)
            await hand.choose("Group by Kind", inMenu: "Group")
            await hand.wait(0.5)
            await hand.rest()
        },
        Example("views-search", duration: 5) { folder in
            FilesBrowser(model: try sampleModel(at: folder, view: .icons))
        } play: { hand in
            await hand.wait(0.3)
            await hand.click("Filter")
            await hand.wait(0.5)
            await hand.clickControl("Filter")
            await hand.wait(0.3)
            await hand.type("task")
            await hand.wait(0.8)
            await hand.rest()
        },
        Example("views-selection", duration: 4.6) { folder in
            BrowserWithStatus(model: try sampleModel(at: folder, path: ["Photos"], view: .list))
        } play: { hand in
            await hand.wait(0.3)
            await hand.select("Aurora.png")
            await hand.wait(0.7)
            await hand.select("Coast.png")
            await hand.wait(0.3)
            await hand.select("Dunes.png")
            await hand.wait(0.7)
            await hand.rest()
        },
    ]
}
