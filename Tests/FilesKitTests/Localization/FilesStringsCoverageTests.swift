// SPDX-License-Identifier: MIT

import Foundation
import Testing

@testable import FilesKit

/// Every text key in the sources has an English and a Japanese text.
@Suite("FilesStrings coverage")
@MainActor
struct FilesStringsCoverageTests {
    @Test func everyKeyInTheSourcesIsTranslated() throws {
        let sources = TestDirectory.package.appending(path: "Sources/FilesKit")
        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
        var keys: Set<String> = []
        for case let url as URL in files where url.pathExtension == "swift" {
            let text = try String(contentsOf: url, encoding: .utf8)
            for match in text.matches(of: /"((?:native|files|common)\.[A-Za-z0-9.]+)"/) {
                keys.insert(String(match.1))
            }
        }
        // The list's saved column layout, not a text.
        keys.remove("files.columns")
        keys.formUnion(FilesViewMode.allCases.flatMap { [$0.titleKey, "native.files.menu.view.\($0.rawValue)"] })
        keys.formUnion(FilesGrouping.allCases.map(\.titleKey))
        #expect(keys.count > 100)
        for language in ["en", "ja"] {
            let texts = try texts(language)
            #expect(keys.subtracting(texts.keys).sorted() == [], "\(language)")
            #expect(texts.filter { $0.value.isEmpty }.isEmpty, "\(language)")
        }
        #expect(Set(try texts("en").keys) == Set(try texts("ja").keys))
    }

    private func texts(_ language: String) throws -> [String: String] {
        let directory = try #require(FilesKitResources.bundle.url(forResource: language, withExtension: "lproj"))
        let data = try Data(contentsOf: directory.appending(path: "Localizable.strings"))
        return try #require(
            try PropertyListSerialization.propertyList(from: data, options: [], format: nil) as? [String: String])
    }
}
