// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import FilesKit

@Suite("FilesShare")
@MainActor
struct FilesShareTests {
    @Test func fileURLsAreSortedAndResolveInsideTheCurrentFolder() throws {
        let (model, root) = try TestModel.make("share")
        let first = try TestDirectory.write("a", to: "a.txt", in: root)
        let last = try TestDirectory.write("z", to: "z.txt", in: root)
        #expect(model.fileURLs(["z.txt", "a.txt"]) == [first, last])
        #expect(model.fileURLs([]).isEmpty)
    }

    @Test func safeMissingEntriesResolveWhileEscapingEntriesAreOmitted() throws {
        let (model, root) = try TestModel.make("share-invalid")
        let valid = try TestDirectory.write("ok", to: "valid.txt", in: root)
        let missing = root.appendingPathComponent("missing.txt")
        let outside = try TestDirectory.make("share-outside")
        try FileManager.default.createSymbolicLink(
            at: root.appendingPathComponent("link"), withDestinationURL: outside)
        #expect(model.fileURLs(["valid.txt", "missing.txt", "../../escape", "link"]) == [missing, valid])
        #expect(TestModel.over(ListingOnlyProvider()).fileURLs(["valid.txt"]).isEmpty)
    }
}
