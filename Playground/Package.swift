// swift-tools-version: 6.0
// SPDX-License-Identifier: MIT
//
// A package of its own, so nothing here reaches apps that use FilesKit. It
// builds against the FilesKit in this checkout.

import PackageDescription

let package = Package(
    name: "FilesKitPlayground",
    defaultLocalization: "en",
    platforms: [.macOS(.v15)],
    dependencies: [
        .package(name: "FilesKit", path: ".."),
        .package(url: "https://github.com/tukuyomil032/GlassKit.git", .upToNextMinor(from: "0.2.2")),
    ],
    targets: [
        .executableTarget(
            name: "FilesKitPlayground",
            dependencies: ["FilesKit", "GlassKit"],
            resources: [.process("Resources")],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "FilesKitPlaygroundTests",
            dependencies: ["FilesKitPlayground"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
    ]
)
