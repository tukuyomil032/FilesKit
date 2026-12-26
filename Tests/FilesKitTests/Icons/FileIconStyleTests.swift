// SPDX-License-Identifier: MIT

import Testing

@testable import FilesKit

@Suite("FileIconStyle")
struct FileIconStyleTests {
    @Test func stylesHaveStableIdentity() {
        #expect(FileIconStyle.allCases.map(\.rawValue) == ["color", "simple"])
        #expect(FileIconStyle.allCases.map(\.id) == [.color, .simple])
    }
}
