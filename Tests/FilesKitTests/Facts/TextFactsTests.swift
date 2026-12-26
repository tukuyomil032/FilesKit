// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import FilesKit

@Suite("TextFacts")
struct TextFactsTests {
    @Test(arguments: [
        ("", 0, TextFacts.LineEnding.lf), ("a", 1, .lf), ("a\n", 1, .lf), ("a\nb", 2, .lf), ("\n", 1, .lf),
        ("a\r\nb\r\n", 2, .crlf), ("a\r\nb\nc", 3, .mixed), ("a\rb", 1, .lf), ("日本語\n", 1, .lf),
    ])
    func linesAndEndings(text: String, lines: Int, ending: TextFacts.LineEnding) {
        #expect(TextFacts(Data(text.utf8)) == TextFacts(lines: lines, hasBOM: false, lineEnding: ending))
    }

    @Test func aByteOrderMarkIsNotText() {
        let bom = Data([0xEF, 0xBB, 0xBF])
        #expect(TextFacts(bom + Data("a\r\n".utf8)) == TextFacts(lines: 1, hasBOM: true, lineEnding: .crlf))
        #expect(TextFacts(bom) == TextFacts(lines: 0, hasBOM: true, lineEnding: .lf))
    }

    @Test func otherEncodingsAndBinariesHaveNone() {
        #expect(TextFacts(Data([0xFF, 0xFE, 0x41])) == nil)
        #expect(TextFacts(Data([0x41, 0x00, 0x42])) == nil)
    }

    @Test func aFileIsReadFromItsURL() async throws {
        let root = try TestDirectory.make("text-facts")
        let url = try TestDirectory.write("a\nb\n", to: "a.txt", in: root)
        let facts = await TextFacts.load(url: url, row: TestModel.row("a.txt", size: 4))
        #expect(facts == TextFacts(lines: 2, hasBOM: false, lineEnding: .lf))
    }

    @Test func filesUpToTheLimitAreRead() async throws {
        let root = try TestDirectory.make("text-facts-limit")
        for (extra, isRead) in [(0, true), (1, false)] {
            let size = TextFacts.maxBytes + extra
            let url = root.appending(path: "\(extra).txt")
            try Data(repeating: 0x61, count: size).write(to: url)
            // The listing can be older than the file, so its size is checked again.
            for listed in [1, UInt64(size)] {
                let facts = await TextFacts.load(url: url, row: TestModel.row("x.txt", size: listed))
                #expect((facts != nil) == isRead, "\(size), listed as \(listed)")
            }
        }
    }

    @Test func foldersLinksMissingFilesAndRemoteEntriesHaveNone() async throws {
        let root = try TestDirectory.make("text-facts-none")
        let url = try TestDirectory.write("a", to: "a.txt", in: root)
        let link = root.appending(path: "link.txt")
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: url)
        #expect(await TextFacts.load(url: root, row: TestModel.row("folder", directory: true)) == nil)
        #expect(await TextFacts.load(url: root, row: TestModel.row("folder")) == nil)
        #expect(await TextFacts.load(url: link, row: TestModel.row("link.txt")) == nil)
        #expect(await TextFacts.load(url: root.appending(path: "gone"), row: TestModel.row("gone")) == nil)
        #expect(await TextFacts.load(url: nil, row: TestModel.row("a.txt")) == nil)
    }

    @Test(arguments: [TextFacts.LineEnding.lf, .crlf, .mixed])
    @MainActor func everyLineEndingHasAName(ending: TextFacts.LineEnding) {
        let key = TextFacts(lines: 1, hasBOM: false, lineEnding: ending).lineEndingKey
        #expect(TestModel.strings()(key) != key)
        #expect(TestModel.strings("ja")(key) != key)
    }
}
