// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

/// When the File, Edit, View and Go menu items for the Files view are enabled.
@Suite("FilesCommands")
@MainActor
struct FilesCommandsTests {
    private func model() throws -> FilesModel { try TestModel.make().model }

    @Test(arguments: [
        FilesCommands.Item.newFolderWithSelection, .pasteMove, .back, .forward, .up,
    ])
    func nothingIsEnabledWithoutAFilesView(item: FilesCommands.Item) {
        #expect(!FilesCommands.isEnabled(item, nil))
    }

    @Test func newFolderWithSelectionNeedsASelectionAndNoRunningAction() throws {
        let model = try model()
        #expect(!FilesCommands.isEnabled(.newFolderWithSelection, model))
        model.selection = ["a.yml"]
        #expect(FilesCommands.isEnabled(.newFolderWithSelection, model))
        model.activity = FileActivity(anchor: .folder, message: "", state: .running)
        #expect(!FilesCommands.isEnabled(.newFolderWithSelection, model))
    }

    @Test func pasteMoveWaitsForARunningAction() throws {
        let model = try model()
        #expect(FilesCommands.isEnabled(.pasteMove, model))
        model.activity = FileActivity(anchor: .folder, message: "", state: .running)
        #expect(!FilesCommands.isEnabled(.pasteMove, model))
        model.activity?.state = .done
        #expect(FilesCommands.isEnabled(.pasteMove, model))
    }

    @Test func goFollowsTheHistoryAndThePath() throws {
        let model = try model()
        #expect(!FilesCommands.isEnabled(.back, model))
        #expect(!FilesCommands.isEnabled(.up, model))
        model.navigate(to: ["plugins"])
        #expect(FilesCommands.isEnabled(.back, model))
        #expect(FilesCommands.isEnabled(.up, model))
        #expect(!FilesCommands.isEnabled(.forward, model))
        model.goBack()
        #expect(FilesCommands.isEnabled(.forward, model))
        #expect(!FilesCommands.isEnabled(.up, model))
    }

    @Test func favoritesAreTitledByTheirLastFolder() {
        #expect(FilesCommands.favoriteTitle("plugins/Essentials", root: "Lobby") == "Essentials")
        #expect(FilesCommands.favoriteTitle("logs", root: "Lobby") == "logs")
        #expect(FilesCommands.favoriteTitle("", root: "Lobby") == "Lobby")
    }

}
