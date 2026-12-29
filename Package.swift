// swift-tools-version: 6.0
// SPDX-License-Identifier: MIT

import PackageDescription

let package = Package(
    name: "FilesKit",
    defaultLocalization: "en",
    platforms: [.macOS(.v15)],
    products: [
        .library(name: "FilesKit", targets: ["FilesKit"])
    ],
    dependencies: [
        .package(url: "https://github.com/tukuyomil032/GlassKit.git", .upToNextMinor(from: "0.2.3"))
    ],
    targets: [
        .target(
            name: "FilesKit",
            dependencies: [.product(name: "GlassKit", package: "GlassKit")],
            resources: [.process("Resources/Strings"), .copy("Resources/MaterialIcons")],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "FilesKitTests",
            dependencies: ["FilesKit"],
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
    ]
)
