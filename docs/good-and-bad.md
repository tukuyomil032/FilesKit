# Good and bad

The mistakes that are easy to make with FilesKit, what they look like, and what to do instead. Each links to the guide with the details.

[Contents](README.md) · [日本語](ja/good-and-bad.md)

## The model

| Do | Not | Because |
| --- | --- | --- |
| Keep the model in `@State` or in your own object | Create it in `body` | A new model starts at the root with nothing selected and nothing to undo. [More](guides/embedding.md#keep-the-model) |
| Use a fixed `rootID` | `UUID()` | Favorites and each folder's view are saved under it. [More](guides/preferences.md#keep-the-rootid) |
| Give the browser `.id(ObjectIdentifier(model))` when you swap models | Swap the model only | The browser would keep the old one's state. [More](guides/embedding.md#switch-between-folders) |
| Use one model for the browser and your own controls | A second model for the controls | Each model has its own folder, view and selection. [More](guides/views.md#use-one-model) |

## Your additions

| Do | Not | Because |
| --- | --- | --- |
| Give an action an id of its own | `"trash"` or another id in `FilesAction.reservedIDs` | It takes the place of FilesKit's button. [More](guides/toolbar-and-menus.md#use-an-id-of-your-own) |
| Return the icon's name from `iconName` | Only `image` | `image` is asked by icon name, and no file has yours. [More](guides/icons-and-kinds.md#name-the-icon-too) |
| Open something in `onOpenFile` | An empty closure | Setting it replaces the default app. A double-click then does nothing. [More](guides/opening-files.md#always-open-something) |
| Answer every question in `FilesFeedback` | Return `false` and `nil` | New, Rename and Trash stop without a word. [More](guides/feedback.md#answer-every-question) |

## Files

| Do | Not | Because |
| --- | --- | --- |
| Return `nil` from `localURL` when there is no file | A made-up URL | Finder, Quick Look and the Trash would work on whatever is there. [More](guides/file-sources.md#return-nil-when-there-is-no-file) |
| Conform to `WritableFileSystem` only when changes work | Methods that always throw | The buttons are enabled, and every one of them fails. [More](guides/file-sources.md#what-people-can-do) |
| Call `model.trash` | `provider.delete` | `delete` is permanent, asks nothing and cannot be undone. [More](guides/operations.md#use-the-model-not-the-provider) |
| Hold on to a sandbox folder's access | Release it after creating the model | Every later read fails. [More](guides/embedding.md#work-in-a-sandbox) |

## The app

| Do | Not | Because |
| --- | --- | --- |
| Add `FilesCommands` once, to the scene with the browser | To a window without one | Its items stay dimmed there. [More](guides/shortcuts.md#put-them-where-the-browser-is) |
| Leave the browser's keys free | Your own ⌘F, ⌘D or ⌘R in the same window | Two parts would answer one key. [More](guides/shortcuts.md#every-key) |
| Call `reload()` when your app changes the folder | Expect the list to update | The folder is not watched. [More](guides/operations.md#reload-after-your-own-changes) |
