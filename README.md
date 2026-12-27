<img src="brand/bloodnote.svg" width="104" alt="Bloodnote book logo">

# Bloodnote

A native desktop notebook for learning [Blood](https://github.com/anomalyco/blood).
Write a function, run an expression against it, then turn an assumption into a test.

![Bloodnote running a cell on Linux](docs/preview.png)

## Try the preview

Download the archive for your machine from [Releases](https://github.com/JTCorrin/bloodnote/releases).
Both builds include Blood 0.0.25 and its standard library. The compiler also needs a system C toolchain.

- **Apple Silicon, macOS 15+** — Install Xcode Command Line Tools 16.3 or later (`xcode-select --install`). Unzip and move Bloodnote to Applications. Check the release notes for signing status. macOS may block an ad hoc preview without Apple notarization. See [Apple's guidance](https://support.apple.com/en-us/102445).
- **Arch Linux / Omarchy, x86-64-v3** — Install `clang lld wayland libxcb libxkbcommon freetype2 harfbuzz fontconfig vulkan-icd-loader` and your GPU's Vulkan driver. Extract the tarball and run `./bloodnote` inside the extracted folder. Keep the adjacent toolchain, playground folder and wgpu library with it.

The app runs locally. **Only run code you trust.** Cell programs run with your account's permissions. A temporary folder and timeout do not sandbox code.

## Your first experiment

1. Click **Run all** in First steps. The expression should produce 42 and the test should pass.
2. Change `x * 2` to `x * 3`. Previous results become stale. Click the drop beside the expression to see 63.
3. Run the test again. Check the assertion and decide whether the function or the test should change.
4. Open **06 Ownership** under Learn Blood. Each lesson opens a fresh practice copy. Edit or run it to save your copy.

## Try the UI playground

1. Choose **UI playground** in the sidebar or **13 UI playground** under Learn Blood. Click **Run all**. The first build can take a little while.
2. Scroll down to the inline snapshot, or choose **Expand UI** in the footer. The right-hand drawer opens beside your code. Drag the divider to resize it.
3. Click **Add one**, type in the name field and try **Reset**. In the source, change `s.count += 1` to `s.count += 2`. Choose **Run cell** in the drawer and try the button again.
4. Choose **Stop** to freeze the frame, or **Close** to return to the library. Reopening a saved notebook shows its snapshot. Run the cell to start a fresh session.

To build your own example, use a regular **Code** cell. Define a model, a message type, `draw` and `update` as in the lesson. End the cell with a standalone call like `preview(Counter {}, draw, update)`. You can put functions and types in earlier cells.

The playground runs one live cell at a time. Editing its source or shared definitions, switching notebooks or starting another run stops it. The preview scales a 400 × 220 canvas and redraws after input. It supports clicks, text and navigation keys. Continuous animation and native pop-up windows are outside this first version.

## Organize your notebooks

- Click **+** beside **Workspaces**, enter a folder name and press Return.
- Drag a notebook from the sidebar onto a workspace. The destination lights up in red.
  You can also open a notebook and choose **Move** at the bottom of the window.
- Drop into **Notebooks** to return a file to the top level, or **Learn Blood** to keep a practice copy alongside the built-in lessons.
- Choose **Rename** beside the pencil at the bottom, enter the new filename and press Return.
  Bloodnote adds `.bnotes` for you. Tabs use the filename until you replace the default **Untitled** title above the cells.

Workspaces are folders one level below the library. Moving or renaming a notebook
also moves its backup. Existing files are never replaced by these operations.
Markdown exports are independent snapshots and stay where you exported them.

## Practice with the lessons

Click **Learn Blood** to collapse or expand the lessons. The sidebar remembers
your choice until you quit. Open a lesson and choose **Hint** to get a pointer for
the current exercise. Edit an original Code cell to reveal **Reset cell**.
Reset restores just that cell. Undo brings back your attempt. New practice
copies remember the lesson when you reopen them, even if you rename the title.

Open **Reference** in any notebook to search the offline examples by topic
or syntax. Try `mut`, `parse_u64` or `test`, then use **Copy example** and
paste into a new Code cell. You decide when to run it.

## Define and call a function

Select a block to reveal **+ Code** and **+ Markdown** directly below it.
The new cell gets focus immediately. Single-click rendered Markdown to select it.
A new notebook starts with Code. Paste this function and run it.

```blood
fn greet() -> str {
    "Ready\n"
}
```

Click **+ Code** below, type `greet()` and run it to see `Ready`.
You can also put the call on a new line in the original cell. The runner shares
top-level functions and types with later cells and keeps local variables private.

## Developer tools

Opening another notebook or lesson adds a **tab**. Click its title to switch or
the × to close it. Changes save before switching. Each tab keeps its own
selection and undo history for the session.

| Action | macOS | Linux |
| --- | --- | --- |
| Find in this notebook | ⌘ F | Ctrl F |
| Inspect the symbol at the caret | ⌘ I | Ctrl I |

**Find** searches Code, Markdown source and full saved output. Use Previous
and Next to preview matches, then **Go to** to select source or focus the
matching result. Search ignores ASCII case and lists up to 1,000 matches.

**Inspect** asks the bundled Blood language server for a signature. Try clicking
inside `double` in `double(21)` in First steps. Choose **Inspect**, then
**Definition** to jump to the declaration. Inspection happens on demand and
leaves the last result intact. On a reopened file, **Inspect once** only grants
permission for that lookup. Running code still requires trust.

**Export .md** creates a snapshot alongside the notebook using its filename.
For example, `Notes 1.bnotes` exports to `Notes 1.md` and then `Notes 1 (2).md`.
Markdown cells become prose. Code and complete stored results use fenced blocks,
including errors and stale results. Review the file before sharing.

### Rich output

Search **Reference** for **Table output** or **Markdown output** to copy a
working example. Try this in a fresh Code cell to build a table.

```blood
@derive(std.Json)
struct Point { pub x: u64, pub y: u64 }
let points: Vec<Point> = [Point { x: 2, y: 4 }, Point { x: 3, y: 9 }]
std.json.encode(points)
```

Successful results containing JSON arrays of records with matching fields render
as tables. For a Markdown preview, put `text/markdown` on its own first line.
For example, run `"text/markdown\n## Summary\nThree items"`.
**Raw text** shows the original result, which is also what Copy and Export use.
Previews support up to 32 KiB and tables of up to 60 rows and six scalar columns.
Other output uses the text viewer.

## Editing

Click anywhere in a code cell to edit it. Each cell has its own selection and undo history.
Consecutive keystrokes undo in groups. **Undo delete** in the footer restores the last
deleted cell with its editing history. Each open tab remembers up to 20 deletions until
you close it. Restored results are marked stale until you run the cell again.
Long lines wrap visually without changing the saved source. Double-click rendered Markdown to
edit its source. Click **Render**, press Shift Enter or leave the editor to
return to the borderless preview.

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

Code recognizes top-level declarations and test blocks automatically. Start each
declaration on its own line. Statements run once and the final value is displayed
using Blood's `Show`. Use typed literals such as `2u64 + 3` if Blood needs a type.
Opening an older notebook maps all executable cells to Code and retains their
source and saved outputs.

Run all stops at the first failure. Editing is paused during execution. Runs have a 60-second timeout and a 256 KiB output limit.

New installations store versioned JSON notebooks in `~/Bloodnote/` with the extension `.bnotes`.
If `~/Blood Notes/` exists from an earlier preview, Bloodnote continues to use that library in place.
The title is separate from the filename. Changes autosave after a short pause. Failed autosaves retry every five seconds.
If a save fails during close, you can retry, keep editing or explicitly discard your changes.
Two new notebooks in different windows can safely claim distinct filenames. Avoid editing the same saved file in multiple windows. Copy a shared file into your library before launching. Reopened files ask for trust before execution.
Before overwriting a reopened notebook, the app keeps its previous contents in a sibling `.bnotes.bak` file.

## Development

Use the [official Blood installer](https://github.com/anomalyco/blood#get-started) and [native UI dependencies](https://github.com/anomalyco/blood/blob/v0.0.25/pkg/ui/README.md).
Use Blood 0.0.25. On Linux the renderer needs wgpu-native v29 and Clang 19 or newer.

```sh
blood pkg fetch
bash scripts/prepare-playground.sh
export BLOODNOTE_PLAYGROUND="$PWD/.tools/playground"
blood test --timeout 180
blood check
blood lint
blood run desktop.main
```

The optional `./blood` wrapper uses a local installation under `.tools/` when available.
The desktop executable accepts `--smoke` for the starter notebook and `--smoke-ui` for a round trip through the native renderer. Set `WGPU_PREFIX` before preparing the playground if the Linux headers live outside `/usr/local`.
See [how the code works](docs/architecture.md) and [the release workflow](.github/workflows/release.yml).

See the [milestones and preview limitations](docs/roadmap.md).


## Project artwork

Download the [scalable book mark](brand/bloodnote.svg), [square PNG](brand/bloodnote.png)
or [social preview](brand/social.png). The release also includes a separate brand archive.
