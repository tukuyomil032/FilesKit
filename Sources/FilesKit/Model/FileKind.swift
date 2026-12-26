// SPDX-License-Identifier: MIT

import Foundation

enum FileKind {
    /// Archives the Files view can extract.
    static func isZip(_ name: String) -> Bool {
        (name as NSString).pathExtension.lowercased() == "zip"
    }

    static func symbol(for name: String) -> String {
        switch (name as NSString).pathExtension.lowercased() {
        case "jar", "zip", "gz": "doc.zipper"
        case "png", "jpg", "jpeg", "gif", "ico": "photo"
        case "log": "doc.text.magnifyingglass"
        case "json", "yml", "yaml", "toml", "properties", "conf", "cfg", "xml": "doc.badge.gearshape"
        case "sh", "bat", "command": "terminal"
        case "exe", "dll", "class": "doc"
        default: "doc.text"
        }
    }
}
