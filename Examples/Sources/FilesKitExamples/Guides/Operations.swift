// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

// docs:begin operations-undo
struct FileOperationControls: View {
    let model: FilesModel

    var body: some View {
        HStack {
            Button("Rename") {
                guard let name = model.selection.first else { return }
                Task { await model.rename(name) }
            }
            Button("Move to Trash") {
                Task { await model.trash(model.selection) }
            }
            Button("Undo", action: model.undo)
            Button("Redo", action: model.redo)
        }
    }
}
// docs:end operations-undo

// docs:begin operations-bad
func permanentlyDelete(
    _ path: String,
    using provider: any WritableFileSystem
) async throws {
    try await provider.delete([path])
}
// docs:end operations-bad

extension Example {
    static let operations: [Example] = [
        Example("operations-undo", duration: 7, margin: 60) { folder in
            let model = try sampleModel(at: folder)
            return VStack(spacing: 0) {
                FilesBrowser(model: model)
                Divider()
                FileOperationControls(model: model).padding(10)
            }
        } play: { hand in
            await hand.wait(0.3)
            await hand.select("build.log")
            await hand.wait(0.3)
            await hand.click("Move to Trash")
            await hand.wait(0.8)
            await hand.clickControl("Move to Trash")
            await hand.wait(1.3)
            await hand.click("Undo")
            await hand.wait(0.9)
            await hand.rest()
        }
    ]
}
