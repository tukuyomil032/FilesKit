// swift-tools-version: 6.0
// SPDX-License-Identifier: MIT
//
// The code shown in docs/, and the app that films it. A package of its own, so
// nothing here reaches apps that use FilesKit.

import PackageDescription

let package = Package(
    name: "FilesKitExamples",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(name: "FilesKit", path: ".."),
        // To play a drag in the films; the examples themselves do not need it.
        .package(url: "https://github.com/tukuyomil032/GlassKit.git", .upToNextMinor(from: "0.2.1")),
    ],
    targets: [
        .executableTarget(
            name: "FilesKitExamples",
            dependencies: ["FilesKit", "GlassKit"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        )
    ]
)
