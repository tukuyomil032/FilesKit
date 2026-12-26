// SPDX-License-Identifier: MIT

import AppKit

/// The folder in the pictures: a small project with drawn photos, made anew in
/// the temporary directory for every picture.
enum SampleFolder {
    private static let day = 86_400.0

    private static let texts: [(path: String, text: String, days: Double)] = [
        ("README.md", "# Field Guide\n\nNotes, pictures and the small app that shows them.\n", 0.2),
        ("Package.swift", "// swift-tools-version: 6.0\nimport PackageDescription\n", 5),
        ("settings.json", "{\n  \"theme\": \"system\",\n  \"columns\": 4\n}\n", 1.2),
        ("build.log", String(repeating: "Compiling FieldGuide\n", count: 400), 0.1),
        ("route.task", "Walk the coast\n", 2),
        ("packing.task", "Tripod\nFilters\nWarm gloves\n", 3),
        ("Sources/App.swift", "import SwiftUI\n", 0.4),
        ("Sources/Gallery.swift", "import SwiftUI\n\nstruct Gallery: View {}\n", 0.6),
        ("Documents/route.md", "# Route\n\n1. Coast\n2. Valley\n3. Red Ridge\n", 3),
        ("Documents/packing.txt", "Tripod\nFilters\nWarm gloves\n", 4),
    ]

    private static let photos: [(name: String, sky: [UInt32], hills: [UInt32], days: Double)] = [
        ("Aurora", [0x071330, 0x0D5F6F, 0x4FE0A5], [0x0C3B46, 0x082632, 0x04141D], 0.1),
        ("Coast", [0x3B8FD6, 0x9ED8EF, 0xFDF0D0], [0x4AA7B5, 0x2B7F95, 0xE9CF9C], 1.1),
        ("Dunes", [0xF7B267, 0xF4845F, 0xF27059], [0xD9643F, 0xA94330, 0x702A26], 2.3),
        ("Lagoon", [0x0B4F8A, 0x1FA2B8, 0xA6ECD9], [0x138C94, 0x0C6470, 0x06404D], 4.6),
        ("Meadow", [0x5AB0F2, 0xC0E8FB, 0xF5FBE6], [0x8FCF6A, 0x5AA84A, 0x2F7A3A], 6.4),
        ("Night Sky", [0x05061A, 0x5B3A94, 0xC56AA9], [0x2A1B52, 0x170F33, 0x090619], 8.2),
        ("Red Ridge", [0x2D1B4E, 0xF9705F, 0xFFD08A], [0x7C2752, 0x4C173F, 0x260B28], 12.5),
        ("Sunrise", [0x5562C4, 0xFFB48F, 0xFFE6B3], [0x9A5D9B, 0x643E7C, 0x352458], 16.2),
    ]

    @MainActor
    static func make() throws -> URL {
        let files = FileManager.default
        let root = files.temporaryDirectory.appending(path: "FilesKitExamples/Field Guide", directoryHint: .isDirectory)
        if files.fileExists(atPath: root.path) { try files.removeItem(at: root) }
        func write(_ data: Data, to path: String, days: Double) throws {
            let url = root.appending(path: path)
            try files.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try data.write(to: url)
            try files.setAttributes([.modificationDate: Date.now - days * day], ofItemAtPath: url.path)
        }
        for item in texts { try write(Data(item.text.utf8), to: item.path, days: item.days) }
        for (index, photo) in photos.enumerated() {
            let picture = draw(sky: photo.sky, hills: photo.hills, seed: Double(index) * 1.7)
            guard let data = picture?.representation(using: .png, properties: [:]) else {
                throw CocoaError(.fileWriteUnknown)
            }
            try write(data, to: "Photos/\(photo.name).png", days: photo.days)
        }
        for (folder, days) in [("Photos", 0.1), ("Sources", 0.4), ("Documents", 3)] {
            try files.setAttributes(
                [.modificationDate: Date.now - days * day], ofItemAtPath: root.appending(path: folder).path)
        }
        return root
    }

    /// Layered hills under a graded sky.
    private static func draw(sky: [UInt32], hills: [UInt32], seed: Double) -> NSBitmapImageRep? {
        let (width, height) = (1200.0, 800.0)
        guard
            let bitmap = NSBitmapImageRep(
                bitmapDataPlanes: nil, pixelsWide: Int(width), pixelsHigh: Int(height), bitsPerSample: 8,
                samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0,
                bitsPerPixel: 0),
            let context = NSGraphicsContext(bitmapImageRep: bitmap)
        else { return nil }
        NSGraphicsContext.saveGraphicsState()
        defer { NSGraphicsContext.restoreGraphicsState() }
        NSGraphicsContext.current = context
        NSGradient(colors: sky.map(color))?.draw(in: NSRect(x: 0, y: 0, width: width, height: height), angle: -90)
        for (index, hill) in hills.enumerated() {
            let base = height * (0.42 - 0.13 * Double(index))
            let path = NSBezierPath()
            path.move(to: .zero)
            for x in stride(from: 0.0, through: width, by: 10) {
                let phase = x / width * .pi * 2
                let wave = sin(phase * 1.1 + seed + Double(index) * 2) + 0.4 * sin(phase * 2.7 + seed * 2)
                path.line(to: NSPoint(x: x, y: base + wave * height * 0.07))
            }
            path.line(to: NSPoint(x: width, y: 0))
            path.close()
            color(hill).setFill()
            path.fill()
        }
        return bitmap
    }

    private static func color(_ hex: UInt32) -> NSColor {
        NSColor(
            srgbRed: CGFloat(hex >> 16 & 0xFF) / 255, green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
    }
}
