// SPDX-License-Identifier: MIT

import AppKit
import FilesKit
import SwiftUI

// docs:begin embedding-switch
struct ProjectBrowser: View {
    let folders: [URL]
    @State private var model: FilesModel?
    @State private var folder: URL?

    var body: some View {
        HStack(spacing: 0) {
            List(folders, id: \.self, selection: $folder) { folder in
                Label(folder.lastPathComponent, systemImage: "folder")
            }
            .frame(width: 150)
            if let model {
                // Another model is another browser: without the id it would keep the old one's state.
                FilesBrowser(model: model).id(ObjectIdentifier(model))
            }
        }
        .onAppear { folder = folders.first }
        .onChange(of: folder) { model = folder.flatMap(makeModel) }
    }

    private func makeModel(for folder: URL) -> FilesModel? {
        guard let files = try? LocalFileSystem(root: folder) else { return nil }
        let name = folder.lastPathComponent
        return FilesModel(
            provider: files, configuration: FilesConfiguration(rootID: "project-\(name)", rootTitle: { name }))
    }
}
// docs:end embedding-switch

// docs:begin embedding-sandbox
@MainActor
final class ScopedFolder {
    let url: URL

    init?(url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return nil }
        self.url = url
    }

    deinit {
        url.stopAccessingSecurityScopedResource()
    }
}

struct FolderPickerBrowser: View {
    @State private var access: ScopedFolder?
    @State private var model: FilesModel?

    var body: some View {
        VStack {
            Button("Choose Folder", action: chooseFolder)
            if let model {
                FilesBrowser(model: model).id(ObjectIdentifier(model))
            }
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url, let access = ScopedFolder(url: url) else { return }

        do {
            let provider = try LocalFileSystem(root: url)
            let configuration = FilesConfiguration(
                rootID: url.standardizedFileURL.path,
                rootTitle: { url.lastPathComponent }
            )
            let nextModel = FilesModel(provider: provider, configuration: configuration)
            self.access = access
            model = nextModel
        } catch {
            model = nil
            self.access = nil
        }
    }
}
// docs:end embedding-sandbox

// docs:begin embedding-bad
struct RebuildingFilesView: View {
    let provider: LocalFileSystem
    let configuration: FilesConfiguration

    var body: some View {
        FilesBrowser(model: FilesModel(provider: provider, configuration: configuration))
    }
}
// docs:end embedding-bad

extension Example {
    static let embedding: [Example] = [
        Example("embedding-switch", duration: 4.8) { folder in
            ProjectBrowser(folders: ["Photos", "Sources", "Documents"].map { folder.appending(path: $0) })
        } play: { hand in
            await hand.wait(0.4)
            await hand.select("Sources")
            await hand.wait(0.9)
            await hand.select("Photos")
            await hand.wait(0.9)
            await hand.rest()
        }
    ]
}
