# Blood Notes

A native desktop notebook for learning [Blood](https://github.com/anomalyco/blood).
Write a function, run an expression against it, then turn an assumption into a test.

![Blood Notes running a cell on Linux](docs/preview.png)

## Try the preview

Download the archive for your machine from [Releases](https://github.com/JTCorrin/bloodnote/releases).
Both builds include Blood 0.0.25 and its standard library. The compiler also needs a system C toolchain.

- **Apple Silicon, macOS 15+** — Install Xcode Command Line Tools 16.3 or later (`xcode-select --install`). Unzip and move Blood Notes to Applications. Preview builds are ad hoc signed and have no Apple notarization. macOS may block them. See [Apple's guidance](https://support.apple.com/en-us/102445).
- **Arch Linux / Omarchy, x86-64-v3** — Install `clang lld wayland libxcb libxkbcommon freetype2 harfbuzz fontconfig vulkan-icd-loader` and your GPU's Vulkan driver. Extract the tarball and run `./blood-notes` inside the extracted folder. Keep the adjacent toolchain and wgpu library with it.

The app runs locally. **Only run code you trust.** Cell programs run with your account's permissions. A temporary folder and timeout do not sandbox code.

## Your first experiment

1. Click **Run all** in First steps. The expression should produce 42 and the test should pass.
2. Change `x * 2` to `x * 3`. Previous results become stale. Click the drop beside the expression to see 63.
3. Run the test again. Check the assertion and decide whether the function or the test should change.
4. Open **06 Ownership** under Learn Blood. Each lesson opens a fresh practice copy. Edit or run it to save your copy.

## Define and call a function

A new notebook starts with an **Expression** cell. Paste this function and click
**Use Definitions** to change the cell in place.

```blood
fn greet() -> str {
    "Ready\n"
}
```

Run the Definitions cell to check the declaration. Click **+ Expression** below,
type `greet()` and run it to see `Ready`. Each run includes the definitions above it.

If you run the declaration as an expression, Blood reports a syntax error at
`main.blood:4:1` in an otherwise empty notebook. This is the generated file.
Look at the cell and line shown above the compiler message to find the original source.

## Editing

Click anywhere in a code cell to edit it. Each cell has its own selection and undo history.
Long lines wrap visually without changing the saved source. Click a Markdown preview to
edit the source and focus another cell to return to the preview.

| Action | macOS | Linux |
| --- | --- | --- |
| Insert a newline | Enter | Enter |
| Run a focused code cell | ⌘ Enter or Shift Enter | Ctrl Enter or Shift Enter |
| Move between cells | ⌘ ↑ / ↓ | Ctrl ↑ / ↓ |
| Select the cell source | ⌘ A | Ctrl A |
| Undo / redo | ⌘ Z / ⌘ Shift Z | Ctrl Z / Ctrl Shift Z |
| Insert four spaces | Tab | Tab |

Use **Copy source** for the whole cell or select part of the source and press ⌘ C
on Mac or Ctrl C on Linux. **Copy error** and **Copy output** copy the full saved
result, including text beyond the 60-row preview. Visual wrapping adds no line breaks
to the clipboard.

Paste multiline snippets directly. Copy, cut and paste use the system clipboard.
Hold Shift while moving the cursor to extend a selection. Double-click to select a visual line.
The preview supports headings, paragraphs, list items and code blocks. Links appear as text.


The drop runs one cell. Click it again or press Escape to cancel. Use Command on Mac or Control on Linux with S to save, N for a new notebook, or Shift+Enter to run all.

| Cell | Meaning |
| --- | --- |
| Markdown | Notes with simple heading styling |
| Definitions | Top-level declarations available to later cells |
| Expression | An expression whose result implements Show |
| Code | Statements inside a generated main with standard output |
| Test | Complete Blood test blocks |

Every run includes earlier definitions. Variables local to other cells stay private.
Run all stops at the first failure. Editing is paused during execution. Runs have a 60-second timeout and a 256 KiB output limit.

Notebooks live in `~/Blood Notes/` as versioned JSON files with the extension `.bnotes`.
The title is separate from the filename. Changes autosave after a short pause. Copy a shared file into this folder before launching. Reopened files ask for trust before execution.
Before overwriting a reopened notebook, the app keeps its previous contents in a sibling `.bnotes.bak` file.

## Development

Use the [official Blood installer](https://github.com/anomalyco/blood#get-started) and [native UI dependencies](https://github.com/anomalyco/blood/blob/v0.0.25/pkg/ui/README.md).
Use Blood 0.0.25. On Linux the renderer needs wgpu-native v29 and Clang 19 or newer.

```sh
blood pkg fetch
blood test --timeout 180
blood check
blood lint
blood run desktop.main
```

The optional `./blood` wrapper uses a local installation under `.tools/` when available.
The desktop executable accepts `--smoke` to exercise the starter notebook in a temporary directory.
See [how the code works](docs/architecture.md) and [the release workflow](.github/workflows/release.yml).

See the [milestones and preview limitations](docs/roadmap.md).
