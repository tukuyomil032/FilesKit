# For AI agents

Rules and prompts for coding agents such as Claude Code and Codex. Paste the rules into your project once; then short prompts are enough.

[Contents](README.md) · [日本語](ja/ai-agents.md)

## Rules to paste

Put this into `CLAUDE.md`, `AGENTS.md` or the file your agent reads.

```markdown
## FilesKit

This app uses FilesKit (https://github.com/tukuyomil032/FilesKit) for its file browser on macOS 15 and later.
Read https://github.com/tukuyomil032/FilesKit/blob/main/docs/README.md before using a part for the first time,
and check signatures in docs/api. Do not guess parameter names.

- Keep one `FilesModel` per folder in `@State` or an object that outlives the view. Never create it in `body`.
- `rootID` is a fixed string. It is the name the settings are saved under.
- When the model is replaced, give the browser `.id(ObjectIdentifier(model))`.
- Call `filesActions`, `filesFacts` and `filesOverflowMenu` right on `FilesBrowser`, before other modifiers.
- An action's id is fixed and not in `FilesAction.reservedIDs`.
- Change files through `FilesModel` (`rename`, `trash`, `move(_:to:)`), not through the provider.
- Paths are relative to the root, separated by `/`, without a leading slash. The root is the empty string.
- A provider without real files returns nil from `localURL`. Do not conform to `WritableFileSystem` unless every method works.
- `FilesCommands()` goes on the scene that shows the browser, once. Leave the window's toolbar to the browser.
- In a sandbox, keep the security-scoped access as long as the model.
```

## Which part to use

| Need | Part |
| --- | --- |
| The whole browser | `FilesBrowser` with a `FilesModel` |
| A folder on this Mac | `LocalFileSystem` |
| Files from anywhere else | Your own `FileSystemProvider` |
| A button for the selected files | `filesActions` |
| A line in Get Info | `filesFacts` |
| Commands that need no selection | `filesOverflowMenu` |
| Opening files in the app | `onOpenFile` in `FilesConfiguration` |
| Your own dialogs | `FilesFeedback` |
| An icon in your own list | `FileIconView` |

## Prompts

Replace the parts in angle brackets.

### Add a file browser to an app

```text
Add the Swift package https://github.com/tukuyomil032/FilesKit.git (from 0.1.0, up to the next minor version) to this app.
Read docs/getting-started.md and docs/good-and-bad.md in that repository first.
Show <the project folder> in <the main window>, with the menu commands.
If the app is sandboxed, let the user choose the folder and keep the access as in docs/guides/embedding.md.
Build the app and fix every warning you caused.
```

Check: the files appear, going into a folder and back works, and ⌘1 to ⌘4 change the view.

### Open files in the app's editor

```text
When a file is opened in the FilesKit browser, open it in <the editor view> as in docs/guides/opening-files.md of FilesKit.
Files the editor cannot show go to their default app. Do not change how folders open.
```

Check: double-click a text file and a picture. The first opens in the editor, the second in its default app.

### Add an action for the selected files

```text
Add the action <Upload> to the FilesKit browser as in docs/guides/toolbar-and-menus.md of FilesKit.
It is enabled for <files, not folders>. Show the result with the browser's feedback. Write tests for the function that does the work.
```

Check: the button is in Customize Toolbar and in the right-click menu, and not offered for a folder.

### Show files from a server

```text
Write a FileSystemProvider that lists <the files of our API>. Read docs/guides/file-sources.md of FilesKit first.
It is read-only: do not conform to WritableFileSystem. localURL returns nil. Turn "not found" into FilesError(.notFound).
Write tests for the root, a subfolder and a missing folder.
```

Check: New, Rename and Trash are dimmed, and opening a file calls `onOpenFile`.

### Replace a hand-made file list

```text
Replace <our file list view> with FilesBrowser. First list what the old view can do and which part of FilesKit covers each point,
using docs/README.md of FilesKit. Tell me what is not covered before you change anything.
```

Check: go through that list in the running app.

### Ask for a review

```text
Compare our use of FilesKit with its docs/good-and-bad.md. For each row say whether we follow it, with the file and line.
Do not change anything yet.
```
