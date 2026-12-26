// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

// docs:begin shortcuts-commands
@MainActor
struct FilesWindowScene: Scene {
    let model: FilesModel

    var body: some Scene {
        WindowGroup {
            FilesBrowser(model: model)
        }
        .commands {
            FilesCommands(
                language: model.configuration.language,
                rootTitle: model.configuration.rootTitle)
        }
    }
}
// docs:end shortcuts-commands

// docs:begin shortcuts-bad
@MainActor
struct CommandsWithoutFilesWindow: Scene {
    var body: some Scene {
        WindowGroup {
            Text("This window has no Files browser")
        }
        .commands {
            FilesCommands()
        }
    }
}
// docs:end shortcuts-bad
