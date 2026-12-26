// SPDX-License-Identifier: MIT

import AppKit
import SwiftUI

/// A window that draws as the active one without taking the focus, and keeps
/// drawing while other windows cover it. AppKit asks the private methods which
/// look to draw; this app is never shipped.
final class StageWindow: NSWindow {
    override var occlusionState: NSWindow.OcclusionState { .visible }
    override var isKeyWindow: Bool { true }
    override var isMainWindow: Bool { true }
    @objc(_hasActiveAppearance) func stageHasActiveAppearance() -> Bool { true }
    @objc(_hasActiveAppearanceIgnoringKeyFocus) func stageHasActiveAppearanceIgnoringKeyFocus() -> Bool { true }
    @objc(_hasKeyAppearance) func stageHasKeyAppearance() -> Bool { true }
    @objc(_hasMainAppearance) func stageHasMainAppearance() -> Bool { true }
}

/// Shows one example, or films it.
@MainActor
final class Stage: NSObject, NSApplicationDelegate {
    private let example: Example
    private let out: String?
    private var windows: [NSWindow] = []

    init(example: Example, out: String?) {
        self.example = example
        self.out = out
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task {
            do {
                guard let out else { return try show() }
                print(try await film(to: out))
                exit(0)
            } catch {
                print("failed: \(error)")
                exit(1)
            }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }

    private func root() throws -> some View {
        try example.view(try SampleFolder.make())
            .environment(\.controlActiveState, .key)
            .environment(\.locale, Locale(identifier: "en"))
            .preferredColorScheme(.dark)
    }

    private func show() throws {
        let window = NSWindow(contentViewController: NSHostingController(rootView: try root()))
        window.setContentSize(example.size)
        window.title = example.name
        window.center()
        window.makeKeyAndOrderFront(nil)
        windows = [window]
    }

    private func film(to out: String) async throws -> String {
        guard let screen = NSScreen.main else { throw CocoaError(.featureUnsupported) }
        // Around the window, so its edges and shadow are in the picture.
        let margin = example.margin
        let size = CGSize(width: example.size.width + margin * 2, height: example.size.height + margin * 2)
        let frame = NSRect(
            x: (screen.frame.midX - size.width / 2).rounded(), y: (screen.frame.midY - size.height / 2).rounded(),
            width: size.width, height: size.height)
        // Below ordinary windows, so filming does not get in the way.
        let level = NSWindow.Level.normal.rawValue - 20
        let backdrop = makeWindow(frame, .borderless, level: level)
        backdrop.hasShadow = false
        // Apple's light gray, as in GlassKit's pictures.
        backdrop.backgroundColor = NSColor(srgbRed: 210 / 255, green: 210 / 255, blue: 215 / 255, alpha: 1)

        let inner = frame.insetBy(dx: margin, dy: margin)
        let window = makeWindow(
            inner, [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView], level: level + 1)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.toolbarStyle = .unified
        let content = NSHostingController(rootView: try root())
        content.sceneBridgingOptions = [.all]
        content.sizingOptions = []
        window.contentViewController = content
        window.setFrame(inner, display: true)

        let pointer = Pointer(at: CGPoint(x: size.width * 0.5, y: size.height + 30))
        let overlay = makeWindow(frame, .borderless, level: NSWindow.Level.popUpMenu.rawValue + 1)
        overlay.hasShadow = false
        overlay.isOpaque = false
        overlay.backgroundColor = .clear
        overlay.ignoresMouseEvents = true
        overlay.contentView = NSHostingView(
            rootView: ZStack(alignment: .topLeading) {
                // macOS covers the buttons of a window that is filmed with a sharing badge.
                if example.duration != nil { WindowButtons(window: window).offset(x: margin + 14, y: margin + 14) }
                PointerView(pointer: pointer)
            })

        backdrop.orderFrontRegardless()
        window.orderFrontRegardless()
        overlay.orderFrontRegardless()
        // SwiftUI builds its accessibility tree, used to find the buttons, only once asked.
        NSApp.perform(
            NSSelectorFromString("accessibilitySetValue:forAttribute:"), with: true as NSNumber,
            with: "AXEnhancedUserInterface")
        try await Task.sleep(for: .seconds(2))

        let hand = Hand(window: window, stage: frame, pointer: pointer)
        let recorder = Recorder(region: frame, screen: screen)
        guard let duration = example.duration else {
            await example.play(hand)
            try await Task.sleep(for: .seconds(0.8))
            try await recorder.picture(to: URL(fileURLWithPath: out + ".png"))
            return "\(example.name): picture\(hand.report)"
        }
        try await recorder.start(URL(fileURLWithPath: out + ".mov"))
        try await Task.sleep(for: .seconds(0.4))
        recorder.mark()
        let play = Task { await example.play(hand) }
        try await Task.sleep(for: .seconds(duration))
        play.cancel()
        return "\(example.name): \(try await recorder.finish(seconds: duration))\(hand.report)"
    }

    private func makeWindow(_ frame: NSRect, _ style: NSWindow.StyleMask, level: Int) -> StageWindow {
        let window = StageWindow(contentRect: frame, styleMask: style, backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.appearance = NSAppearance(named: .darkAqua)
        window.level = NSWindow.Level(rawValue: level)
        // On every space, so changing the space does not end the film.
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        windows.append(window)
        return window
    }
}

/// The buttons of the window, drawn over the real ones.
private struct WindowButtons: View {
    let window: NSWindow

    var body: some View {
        TimelineView(.animation) { _ in
            HStack(spacing: 9) {
                ForEach([0xFF5F57, 0xFEBC2E, 0x28C840], id: \.self) { hex in
                    Circle()
                        .fill(
                            Color(
                                red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
                                blue: Double(hex & 0xFF) / 255)
                        )
                        .strokeBorder(.black.opacity(0.2), lineWidth: 0.5)
                        .frame(width: 14, height: 14)
                }
            }
            .frame(width: 70, height: 24)
            .background(Color(nsColor: .windowBackgroundColor))
            // An alert dims its window.
            .opacity(window.attachedSheet == nil ? 1 : 0)
        }
    }
}
