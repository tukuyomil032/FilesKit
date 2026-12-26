// SPDX-License-Identifier: MIT

import FilesKit
import Observation
import SwiftUI

// docs:begin preferences-settings
struct FilesSettingsView: View {
    @AppStorage private var showsHidden: Bool
    @AppStorage private var defaultView: FilesViewMode
    @AppStorage private var folderIcons: FileIconStyle

    init(preferences: FilesPreferences) {
        let store = preferences.defaults
        _showsHidden = AppStorage(wrappedValue: false, preferences.showsHiddenKey, store: store)
        _defaultView = AppStorage(wrappedValue: .list, preferences.defaultViewKey, store: store)
        _folderIcons = AppStorage(wrappedValue: .color, preferences.folderIconStyleKey, store: store)
    }

    var body: some View {
        Form {
            Toggle("Show hidden files", isOn: $showsHidden)
            Picker("Open folders as", selection: $defaultView) {
                ForEach(FilesViewMode.allCases) { Label($0.rawValue.capitalized, systemImage: $0.symbol).tag($0) }
            }
            Picker("Folder icons", selection: $folderIcons) {
                ForEach(FileIconStyle.allCases) { Text($0.rawValue.capitalized).tag($0) }
            }
        }
        .formStyle(.grouped)
    }
}
// docs:end preferences-settings

// docs:begin preferences-language
@MainActor
@Observable
final class LanguageSetting {
    var code = FilesConfiguration.systemLanguage
}

struct BrowserWithLanguage: View {
    @State private var language: LanguageSetting
    @State private var model: FilesModel

    init(files: any FileSystemProvider) {
        let language = LanguageSetting()
        _language = State(initialValue: language)
        _model = State(
            initialValue: FilesModel(
                provider: files,
                configuration: FilesConfiguration(
                    rootID: "language", rootTitle: { language.code == "ja" ? "プロジェクト" : "Project" },
                    language: { language.code })))
    }

    var body: some View {
        VStack(spacing: 0) {
            FilesBrowser(model: model)
            Divider()
            HStack {
                Button("English") { language.code = "en" }
                Button("日本語") { language.code = "ja" }
            }
            .padding(10)
        }
    }
}
// docs:end preferences-language

// docs:begin preferences-prefix
@MainActor
func makeTwoBrowsers(notes: any FileSystemProvider, archive: any FileSystemProvider) -> [FilesModel] {
    [
        FilesModel(
            provider: notes,
            configuration: FilesConfiguration(
                rootID: "notes", rootTitle: { "Notes" }, preferences: FilesPreferences(prefix: "notes."))),
        FilesModel(
            provider: archive,
            configuration: FilesConfiguration(
                rootID: "archive", rootTitle: { "Archive" }, preferences: FilesPreferences(prefix: "archive."))),
    ]
}
// docs:end preferences-prefix

// docs:begin preferences-bad
@MainActor
func makeUnstableProjectModel(provider: any FileSystemProvider) -> FilesModel {
    let configuration = FilesConfiguration(
        rootID: UUID().uuidString,
        rootTitle: { "Project" })
    return FilesModel(provider: provider, configuration: configuration)
}
// docs:end preferences-bad

extension Example {
    static let preferences: [Example] = [
        Example("preferences-settings", width: 440, height: 200) { _ in
            FilesSettingsView(preferences: FilesPreferences())
        },
        Example("preferences-language", duration: 4.4) { folder in
            let model = try LocalFileSystem(root: folder)
            UserDefaults.standard.set("list", forKey: FilesPreferences().defaultViewKey)
            UserDefaults.standard.set("kind", forKey: FilesPreferences().groupingKey)
            return BrowserWithLanguage(files: model)
        } play: { hand in
            await hand.wait(0.3)
            await hand.click("日本語")
            await hand.wait(1.2)
            await hand.click("English")
            await hand.wait(0.8)
            await hand.rest()
        },
    ]
}
