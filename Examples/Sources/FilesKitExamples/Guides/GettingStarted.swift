// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

// docs:begin start-view
struct FolderView: View {
    let folder: URL
    @State private var model: FilesModel?

    var body: some View {
        Group {
            if let model {
                FilesBrowser(model: model)
            } else {
                ContentUnavailableView("Cannot Open the Folder", systemImage: "folder.badge.questionmark")
            }
        }
        .onAppear(perform: open)
    }

    private func open() {
        guard model == nil, let files = try? LocalFileSystem(root: folder) else { return }
        model = FilesModel(
            provider: files,
            configuration: FilesConfiguration(rootID: "documents", rootTitle: { folder.lastPathComponent }))
    }
}
// docs:end start-view

// docs:begin start-app
struct FolderApp: App {
    var body: some Scene {
        WindowGroup {
            FolderView(folder: .documentsDirectory)
                .frame(minWidth: 640, minHeight: 400)
        }
        .commands { FilesCommands() }
    }
}
// docs:end start-app

extension Example {
    static let start: [Example] = [
        Example("start-view", duration: 6.2) { folder in
            FolderView(folder: folder)
        } play: { hand in
            await hand.wait(0.2)
            await hand.doubleClick("Photos")
            await hand.wait(1.2)
            await hand.select("Coast.png")
            await hand.wait(0.6)
            await hand.click("Back")
            await hand.wait(0.7)
            await hand.rest()
        }
    ]
}
