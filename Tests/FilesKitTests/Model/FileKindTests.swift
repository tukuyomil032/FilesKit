// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FileKind")
struct FileKindTests {
    @Test(arguments: [
        ("archive.zip", true),
        ("ARCHIVE.ZIP", true),
        ("archive.zip.old", false),
        ("archive.tar", false),
        ("folder", false),
    ])
    func zipDetectionUsesTheFinalExtension(name: String, expected: Bool) {
        #expect(FileKind.isZip(name) == expected)
    }

    @Test(arguments: [
        ("plugin.jar", "doc.zipper"),
        ("backup.zip", "doc.zipper"),
        ("backup.gz", "doc.zipper"),
        ("map.PNG", "photo"),
        ("latest.log", "doc.text.magnifyingglass"),
        ("paper.yml", "doc.badge.gearshape"),
        ("settings.properties", "doc.badge.gearshape"),
        ("run.sh", "terminal"),
        ("program.exe", "doc"),
        ("library.dll", "doc"),
        ("compiled.class", "doc"),
        ("world.nbt", "doc.text"),
        ("level.dat", "doc.text"),
        ("region.mca", "doc.text"),
        ("readme.md", "doc.text"),
    ])
    func symbolsFollowTheFilesKitKinds(name: String, expected: String) {
        #expect(FileKind.symbol(for: name) == expected)
    }
}
