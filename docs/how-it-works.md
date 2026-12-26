# How it works

What FilesKit does behind the browser. You do not need this to use it, but it helps when a button is dimmed and you wonder why, when you write a provider, or when you change the package.

[Contents](README.md) · [日本語](ja/how-it-works.md)

## Who does what

```mermaid
flowchart LR
    B[FilesBrowser] -- shows and calls --> M[FilesModel]
    C[FilesCommands] -- calls --> M
    M -- lists and changes --> P[Your provider or LocalFileSystem]
    M -- asks and reports --> F[Your feedback or alerts]
```

The toolbar, the menus, the keys and your own code all call the same methods of `FilesModel`. That is why an operation asks the same questions and can be undone in the same way, wherever it starts.

## Which buttons work

The model asks two things about the provider:

1. Which protocols does it conform to? This gives `canWrite` and `canArchive`.
2. Does `localURL("")` return a URL? This gives `hasLocalFiles`. It is asked again at each reload, because a folder can appear while the app runs.

The Trash and undo need both writing and local files. On top of that come the ordinary reasons: nothing selected, or another action running.

## How a folder is loaded

1. The browser calls `reload()` when it appears and whenever the path changes.
2. The provider lists the folder. If people have gone on to another folder by then, the result is thrown away.
3. The rows appear. Selected names that no longer exist are dropped from the selection.
4. Folder sizes are measured afterwards, four at a time. The known sizes stay until the new ones are there.

`LocalFileSystem` stops measuring a folder after 3 seconds and reports what it has with `complete: false`.

In column view, the rows of the folders to the left are kept. Those not known yet are loaded separately.

## How paths stay inside the folder

A path from outside must not reach files outside the root, not even when someone swaps a folder for a link at the right moment. `LocalFileSystem` therefore does not check a path and then use it. It walks it:

- It refuses absolute paths, `.` and `..`, empty names, backslashes and control characters.
- It opens the folders one after another, each from the one before, and tells the system not to follow symbolic links.
- It remembers which folder the root was. If another one is in its place, it stops.
- New names are taken with calls that fail when the name exists. So nothing is replaced, even if a file appears in the same moment.

Changes run one at a time. Reading can go on side by side.

## How zip files are opened

Before anything is unpacked, FilesKit reads the archive's table of contents and turns down paths that lead outside, encrypted entries, and archives that would grow far beyond their size. It unpacks into a new folder beside the archive, never into an existing one.

## How undo is recorded

After an operation the model records a pair: the way back and the way forward.

| Operation | Way back |
| --- | --- |
| Rename, move | Move it to where it was |
| New | Move it to the Trash |
| Trash | Take it out of the Trash |

Before undo touches a file, it checks the paths again. If something is not where it was, it changes nothing and shows an error.

## Where the toolbar layout is kept

A layout is a list of ids with spaces between the groups. All browsers with the same preferences share one, so a change shows in every window. Ids that no longer exist are dropped when the layout is read. The glass, the dragging and the melting are GlassKit's: see [how GlassKit works](https://github.com/tukuyomil032/GlassKit/blob/main/docs/how-it-works.md).
