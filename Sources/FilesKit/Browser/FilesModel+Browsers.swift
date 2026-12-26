// SPDX-License-Identifier: MIT

import SwiftUI

extension FilesModel {
    func browserAppeared(_ id: UUID) {
        browsers.removeAll { $0 == id }
        browsers.append(id)
    }

    /// The toolbar's editor closes with the last browser. One that leaves while
    /// another shows must not close the other's.
    func browserDisappeared(_ id: UUID) {
        browsers.removeAll { $0 == id }
        if browsers.isEmpty { isCustomizingToolbar = false }
    }

    /// `value` for the newest browser and `closed` for any other, so a popover
    /// or sheet of the model opens once.
    func inFrontBrowser<Value>(_ id: UUID, _ value: Binding<Value>, closed: Value) -> Binding<Value> {
        Binding(
            get: { self.browsers.last == id ? value.wrappedValue : closed },
            set: { if self.browsers.last == id { value.wrappedValue = $0 } })
    }
}
