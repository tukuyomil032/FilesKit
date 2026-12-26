// SPDX-License-Identifier: MIT

import Foundation

/// The files every part shows: a small project, made in the temporary
/// directory, so nothing tried out here touches your own files.
enum SampleFolder {
    static let url = FileManager.default.temporaryDirectory.appending(path: "FilesKitPlayground")

    static let files: [String: String] = [
        ".gitignore": ".build/\n",
        "README.md": "# Aurora\n\nA weather app.\n",
        "Package.swift": "// swift-tools-version: 6.0\n",
        "settings.json": "{\n  \"units\": \"metric\"\n}\n",
        "notes.txt": "First line\nSecond line\n",
        "Sources/App.swift": "import SwiftUI\n",
        "Sources/Forecast.swift": "struct Forecast {}\n",
        "Sources/Views/HourlyChart.swift": "import Charts\n",
        "Tests/ForecastTests.swift": "import Testing\n",
        "docs/guide.md": "# Guide\n",
        "docs/release.md": "# Release\n",
        "logs/2026-12-24.log": "[INFO] Started\n[INFO] Ready\n",
        "logs/2026-12-25.log": "[INFO] Started\n",
        "scripts/build.sh": "#!/bin/sh\nswift build\n",
        "images/sun.svg": """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">\
        <rect width="64" height="64" fill="#3b82f6"/><circle cx="32" cy="32" r="16" fill="#fde047"/></svg>
        """,
        "images/cloud.svg": """
        <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">\
        <rect width="64" height="64" fill="#475569"/><ellipse cx="32" cy="36" rx="20" ry="11" fill="#f8fafc"/></svg>
        """,
    ]

    /// Fills the folder the first time; what was changed there stays.
    static func make(at root: URL) throws {
        guard !FileManager.default.fileExists(atPath: root.path) else { return }
        for (path, text) in files {
            let url = root.appending(path: path)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url)
        }
    }
}
