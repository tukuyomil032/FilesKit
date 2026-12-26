// SPDX-License-Identifier: MIT

import Foundation

/// Lines, byte order mark and line endings of a UTF-8 text file. Nil for
/// folders, links, other encodings, binaries and files over 5 MB.
struct TextFacts: Equatable, Sendable {
    enum LineEnding: String, Sendable { case lf, crlf, mixed }

    static let maxBytes = 5 * 1024 * 1024

    let lines: Int
    let hasBOM: Bool
    let lineEnding: LineEnding

    var lineEndingKey: String { "native.files.lineEndings.\(lineEnding.rawValue)" }

    /// `url` is nil when the provider's entries are not files on this Mac.
    static func load(url: URL?, row: FileEntry) async -> TextFacts? {
        guard let url, !row.isDirectory, row.size <= UInt64(maxBytes) else { return nil }
        return await read(url)
    }

    /// Off the main thread: up to 5 MB are read and counted.
    private nonisolated static func read(_ url: URL) async -> TextFacts? {
        guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
            values.isRegularFile == true, values.fileSize ?? 0 <= maxBytes,
            let data = try? Data(contentsOf: url)
        else { return nil }
        return TextFacts(data)
    }

    init?(_ data: Data) {
        let bytes = [UInt8](data)
        let bom: [UInt8] = [0xEF, 0xBB, 0xBF]
        let hasBOM = bytes.starts(with: bom)
        let body = bytes.dropFirst(hasBOM ? bom.count : 0)
        // A NUL is valid UTF-8, but no text file has one.
        guard !body.contains(0), String(validating: body, as: UTF8.self) != nil else { return nil }
        var breaks = 0
        var windowsBreaks = 0
        var previous: UInt8 = 0
        for byte in body {
            if byte == 0x0A {
                breaks += 1
                if previous == 0x0D { windowsBreaks += 1 }
            }
            previous = byte
        }
        self.hasBOM = hasBOM
        // A last line without a line break counts too.
        lines = body.isEmpty || previous == 0x0A ? breaks : breaks + 1
        lineEnding =
            switch windowsBreaks {
            case 0: .lf
            case breaks: .crlf
            default: .mixed
            }
    }

    init(lines: Int, hasBOM: Bool, lineEnding: LineEnding) {
        self.lines = lines
        self.hasBOM = hasBOM
        self.lineEnding = lineEnding
    }
}
