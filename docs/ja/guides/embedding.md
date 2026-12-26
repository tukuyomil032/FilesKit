# 組み込み

1つのフォルダに`FilesModel`を1つ作り、`FilesBrowser`で表示します。

[APIリファレンス（英語）](../../api/embedding.md) · [English](../../guides/embedding.md)

一番簡単な例は[はじめ方](../getting-started.md#フォルダを表示する)にあります。このページでは、複数のフォルダとサンドボックスのアプリを扱います。

## フォルダを切り替える

![サイドバーでSourcesを選ぶとそのフォルダが表示され、Photosで元に戻る](../../images/embedding-switch.webp)

<!-- snippet: embedding-switch -->
```swift
struct ProjectBrowser: View {
    let folders: [URL]
    @State private var model: FilesModel?
    @State private var folder: URL?

    var body: some View {
        HStack(spacing: 0) {
            List(folders, id: \.self, selection: $folder) { folder in
                Label(folder.lastPathComponent, systemImage: "folder")
            }
            .frame(width: 150)
            if let model {
                // Another model is another browser: without the id it would keep the old one's state.
                FilesBrowser(model: model).id(ObjectIdentifier(model))
            }
        }
        .onAppear { folder = folders.first }
        .onChange(of: folder) { model = folder.flatMap(makeModel) }
    }

    private func makeModel(for folder: URL) -> FilesModel? {
        guard let files = try? LocalFileSystem(root: folder) else { return nil }
        let name = folder.lastPathComponent
        return FilesModel(
            provider: files, configuration: FilesConfiguration(rootID: "project-\(name)", rootTitle: { name }))
    }
}
```

- フォルダごとにモデルと`rootID`を分けると、表示とよく使うフォルダをそれぞれ覚えます。
- `.id(ObjectIdentifier(model))`で、モデルが変わったら別のブラウザになることをSwiftUIに伝えます。
- この例では、選ぶたびにルートから始まります。前にいた場所へ戻すには、モデルを作り直さずに辞書で持っておきます。

## サンドボックスで使う

サンドボックスのアプリが読めるのは、自分のコンテナと、利用者が選んだフォルダだけです。アクセス権は手放すと終わるので、モデルと同じ間だけ持ち続けます。

<!-- snippet: embedding-sandbox -->
```swift
@MainActor
final class ScopedFolder {
    let url: URL

    init?(url: URL) {
        guard url.startAccessingSecurityScopedResource() else { return nil }
        self.url = url
    }

    deinit {
        url.stopAccessingSecurityScopedResource()
    }
}

struct FolderPickerBrowser: View {
    @State private var access: ScopedFolder?
    @State private var model: FilesModel?

    var body: some View {
        VStack {
            Button("Choose Folder", action: chooseFolder)
            if let model {
                FilesBrowser(model: model).id(ObjectIdentifier(model))
            }
        }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url, let access = ScopedFolder(url: url) else { return }

        do {
            let provider = try LocalFileSystem(root: url)
            let configuration = FilesConfiguration(
                rootID: url.standardizedFileURL.path,
                rootTitle: { url.lastPathComponent }
            )
            let nextModel = FilesModel(provider: provider, configuration: configuration)
            self.access = access
            model = nextModel
        } catch {
            model = nil
            self.access = nil
        }
    }
}
```

- `ScopedFolder`は、作ったときにアクセスを始め、なくなるときに終えます。ビューがモデルと一緒に持っています。
- アプリを開き直したあとも同じフォルダを開くには、URLのsecurity-scopedブックマークを保存します。FilesKitは保存しません。
- アプリには、利用者が選んだファイル用のentitlementが必要です。見るだけでなければ、読み書き用のものを使います。

## 良い例と悪い例

### モデルを持ち続ける

<!-- snippet: embedding-bad -->
```swift
struct RebuildingFilesView: View {
    let provider: LocalFileSystem
    let configuration: FilesConfiguration

    var body: some View {
        FilesBrowser(model: FilesModel(provider: provider, configuration: configuration))
    }
}
```

SwiftUIは、何かが変わるたびに`body`を実行します。そのたびに、選択も取り消しの履歴もないモデルができ、ルートに戻ってしまいます。モデルは`@State`か、ビューより長く残るオブジェクトに持ってください。
