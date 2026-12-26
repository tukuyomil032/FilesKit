// SPDX-License-Identifier: MIT

import FilesKit
import GlassKit
import SwiftUI

/// The parts on the left with the switches for the look and the language, and
/// the chosen part filling the rest, as it would in an app.
struct PlaygroundWindow: View {
    @State private var state: PlaygroundState

    init(options: PlaygroundOptions = PlaygroundOptions()) {
        _state = State(initialValue: PlaygroundState(options: options))
        if let language = options.language { PlaygroundStrings.shared.use(language, remembers: false) }
    }

    var body: some View {
        NavigationSplitView {
            List(PlaygroundPart.allCases, selection: $state.part) { part in
                Label(part.title, systemImage: part.symbol).tag(part)
            }
            .safeAreaInset(edge: .bottom) { PlaygroundControls(state: state) }
            .navigationSplitViewColumnWidth(PlaygroundControls.width)
        } detail: {
            PlaygroundSample(state: state)
                .id(state.part)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .environment(\.glassAppearance, state.appearance)
        .preferredColorScheme(state.isDark ? .dark : .light)
        .frame(minWidth: 900, minHeight: 600)
        .onChange(of: state.reducesMotion) { _, reduces in Motion.forceReducedMotion = reduces }
    }
}

/// What the part shows, and the switches that apply to every part.
private struct PlaygroundControls: View {
    static let width: CGFloat = 230

    @Bindable var state: PlaygroundState

    private var language: Binding<PlaygroundLanguage> {
        Binding(get: { PlaygroundStrings.shared.language }, set: { PlaygroundStrings.shared.use($0) })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(state.part.summary)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            Toggle(text("controls.dark"), isOn: $state.isDark)
            Toggle(text("controls.reduceMotion"), isOn: $state.reducesMotion)
            Toggle(text("controls.fallback"), isOn: $state.forcesFallback)
            Picker(text("controls.language"), selection: language) {
                ForEach(PlaygroundLanguage.allCases) { Text($0.title).tag($0) }
            }
        }
        .font(.callout)
        .toggleStyle(.checkbox)
        .padding(14)
        // Fixed: measured in a column that has no width yet, the summary would wrap
        // into a very tall text and push the window's content out of the window.
        .frame(width: Self.width, alignment: .leading)
    }
}

/// The part chosen on the left.
private struct PlaygroundSample: View {
    let state: PlaygroundState

    var body: some View {
        if state.part == .icons {
            IconSample(state: state)
        } else if let model = state.model(for: state.part) {
            switch state.part {
            case .additions: AdditionsSample(state: state, model: model)
            case .inMemory: InMemorySample(state: state, model: model)
            case .toolbar: ToolbarSample(model: model)
            default: FilesBrowser(model: model)
            }
        } else {
            ContentUnavailableView(text("sample.unavailable"), systemImage: "exclamationmark.triangle")
        }
    }
}
