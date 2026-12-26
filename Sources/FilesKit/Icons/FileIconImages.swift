// SPDX-License-Identifier: MIT

import AppKit

/// The bundled SVG icons, loaded once and kept as vector images.
@MainActor
enum FileIconImages {
    private static var cache: [String: NSImage] = [:]
    private static var missing: Set<String> = []

    static func image(named name: String) -> NSImage? {
        if let cached = cache[name] { return cached }
        if missing.contains(name) { return nil }
        guard
            let url = FilesKitResources.bundle.url(
                forResource: name,
                withExtension: "svg",
                subdirectory: "MaterialIcons"
            ),
            let image = NSImage(contentsOf: url)
        else {
            missing.insert(name)
            return nil
        }
        cache[name] = image
        return image
    }
}
