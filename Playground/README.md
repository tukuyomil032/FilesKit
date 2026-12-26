# FilesKit Playground

A macOS app that shows FilesKit in its different settings, in English and Japanese. It is a package of its own that depends on the FilesKit in this checkout through `.package(path: "..")`.

## Build and run

Needs macOS 15 or later and Xcode 26 or later. From the repository root:

```sh
./run.sh
```

This builds in release mode, assembles `.build/FilesKit Playground.app`, and opens it. `./build.sh` only builds it. The sample folder is `FilesKitPlayground` in the temporary directory; delete it to start over.

Arguments choose what it opens with, which helps with screenshots and recordings:

```sh
./run.sh --part additions --view icons --language ja --light --fallback
```

| Argument | Meaning |
| --- | --- |
| `--part <name>` | A case of `PlaygroundPart`, such as `browser`, `readOnly` or `inMemory` |
| `--view icons\|list\|columns\|gallery` | The view the browser opens in |
| `--language en\|ja` | The language for this run only |
| `--light` | Light appearance |
| `--fallback` | The macOS 15 look |

## Examples to copy

- `Providers/MemoryFileSystem.swift`: a writable provider without files on this Mac
- `Providers/ReadOnlyFileSystem.swift`: a read-only provider
- `Samples/BrowserSamples.swift`: `filesFacts`, `filesActions` and `filesOverflowMenu`

## Add a part

1. Add a case to `PlaygroundPart` with its symbol.
2. Show it in `PlaygroundSample` (`PlaygroundWindow.swift`).
3. Add `part.<name>`, `part.<name>.summary` and its other strings to both `en.lproj` and `ja.lproj`.

`swift test --package-path Playground` fails when a string is missing from either language or is no longer used.
