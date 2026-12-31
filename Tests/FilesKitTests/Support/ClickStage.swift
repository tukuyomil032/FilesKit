// SPDX-License-Identifier: MIT

import AppKit
import SwiftUI

/// A view in a window outside the screen, clicked with the events a mouse sends.
@MainActor
final class ClickStage {
    private let window: NSWindow

    init(size: CGSize, _ content: some View) {
        window = NSWindow(
            contentRect: CGRect(origin: .zero, size: size), styleMask: .borderless, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = NSHostingView(rootView: content.frame(width: size.width, height: size.height))
        // SwiftUI takes clicks only in a window that is ordered in.
        NSApplication.shared.setActivationPolicy(.accessory)
        window.setFrameOrigin(CGPoint(x: -20_000, y: -20_000))
        window.orderFrontRegardless()
        window.contentView?.layoutSubtreeIfNeeded()
    }

    func close() { window.close() }

    /// `count` is 2 for the second click of a double click. `point` is measured from the top left.
    func click(at point: CGPoint, count: Int = 1) {
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(
                with: type, location: CGPoint(x: point.x, y: window.frame.height - point.y), modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
                eventNumber: 0, clickCount: count, pressure: type == .leftMouseDown ? 1 : 0)
            if let event { window.sendEvent(event) }
        }
    }

    /// Lets SwiftUI work until `isDone`; false when it is not after ten seconds.
    func wait(until isDone: () -> Bool) async -> Bool {
        let end = Date(timeIntervalSinceNow: 10)
        while !isDone(), Date() < end { try? await Task.sleep(for: .milliseconds(5)) }
        return isDone()
    }
}
