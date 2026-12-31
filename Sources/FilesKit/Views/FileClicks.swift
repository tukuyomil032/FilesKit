// SPDX-License-Identifier: MIT

import SwiftUI

extension View {
    /// A click selects at once, a double click opens as well. Two tap gestures in a row would hold
    /// the first click back until a second one can no longer follow.
    func fileClicks(select: @escaping () -> Void, open: @escaping () -> Void) -> some View {
        onTapGesture(perform: select)
            .simultaneousGesture(TapGesture(count: 2).onEnded(open))
    }
}
