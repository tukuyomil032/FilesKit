// SPDX-License-Identifier: MIT

import FilesKit
import SwiftUI

@main
struct FilesKitPlaygroundApp: App {
    var body: some Scene {
        Window("FilesKit Playground", id: "playground") {
            PlaygroundWindow(options: PlaygroundOptions(arguments: CommandLine.arguments))
        }
        .defaultSize(width: 1240, height: 780)
        .commands {
            FilesCommands(language: { PlaygroundStrings.shared.language.code() })
        }
    }
}
