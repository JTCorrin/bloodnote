<p align="center">
  <img src="brand/bloodnote.svg" width="160" alt="Bloodnote logo: an open book signed in crimson">
</p>

<h1 align="center">Bloodnote</h1>

<p align="center">
  A native desktop notebook for learning <a href="https://github.com/anomalyco/blood">Blood</a>.<br>
  Write a function, run an expression against it, then turn an assumption into a test.
</p>

<p align="center">
  <a href="https://github.com/JTCorrin/bloodnote/releases">Download</a> ·
  <a href="#your-first-experiment">First steps</a> ·
  <a href="#build-a-small-interface">UI cells</a> ·
  <a href="#keyboard-shortcuts">Shortcuts</a> ·
  <a href="docs/architecture.md">How it works</a> ·
  <a href="docs/roadmap.md">Roadmap</a>
</p>

<p align="center">
  <img src="docs/preview.png" width="860" alt="Bloodnote running a cell on Linux">
</p>

> [!WARNING]
> **Only run code you trust.** Bloodnote is a beta. Cells run on your machine with your account's
> permissions. The temporary folder and timeout do not sandbox them.

## Install

Download the file for your machine from [Releases](https://github.com/JTCorrin/bloodnote/releases).
Both builds include Blood 0.0.25 and its standard library, and need a system C toolchain.

**Apple Silicon, macOS 15 or later**

1. Install Xcode Command Line Tools 16.3 or later with `xcode-select --install`.
2. Open the `.dmg` and drag Bloodnote onto Applications. Then eject the disk image.
3. Check the release notes for the signing status. macOS may block a build that Apple has not
   notarized. See [Apple's guidance](https://support.apple.com/en-us/102445).

**Arch Linux or Omarchy, x86-64-v3**

1. Install `clang lld wayland libxcb libxkbcommon freetype2 harfbuzz fontconfig vulkan-icd-loader`
   and your GPU's Vulkan driver.
2. Extract the archive and run `./bloodnote` inside the folder. Keep the files next to it in place.

## Update Bloodnote

Open **Settings → Updates** to see your version. Choose **Check for updates** to contact
GitHub. Beta builds include previews. Stable builds check for stable releases. You can
read the release notes before deciding whether to download. Bloodnote checks the file
against the SHA-256 digest published by GitHub before installing or opening it.

- **Linux** — Choose **Install update**, then **Restart now**. Keep the app in a writable
  folder with its bundled files. The original launch path stays the same. The first update
  keeps the original executable as `bloodnote-v…` and later versions live in
  `.bloodnote-versions/` beside it. Updates use Bash, curl, GNU tar and coreutils.
  Install `xdg-utils` to open release notes in your browser.
- **macOS** — Choose **Download and open installer**. The disk image is saved under
  Downloads. Quit Bloodnote, drag the new app into Applications and choose **Replace**.
  Check the signing information in the release notes.

Older builds without this section need one manual download. Development builds can
check for releases and open the release notes. Use `bloodnote --version` to check a
packaged executable from the terminal.

## Your first experiment

1. Click **Run all** in First steps. The expression produces 42 and the test passes.
2. Change `x * 2` to `x * 3`. Earlier results become stale. Click the drop beside the expression to see 63.
3. Run the test again. Decide whether the function or the test should change.
4. Open **06 Ownership** under Learn Blood. Each lesson opens a fresh practice copy, and editing or
   running it saves your copy. Clicking a lesson that is already open goes to its tab.

Functions and types are shared with later cells. Local variables stay in their own cell. For example,
put this in one Code cell and `greet()` in the next:

```blood
fn greet() -> str {
    "Ready\n"
}
```

Select a cell to reveal **+ Code** and **+ Markdown** below it.

### Link to a website or another notebook

In a Markdown cell or a `text/markdown` result, click an underlined label to follow it.
HTTP and HTTPS links open in your default browser. A relative `.bnotes` link opens the
matching notebook in Bloodnote, reusing its tab. For example, try these in a Markdown cell.

```markdown
Read [the Blood source](https://github.com/anomalyco/blood).
Continue to [my notes](My%20notes.bnotes) in this workspace.
Go [back to the index](../Index.bnotes) from a workspace.
```

Reference links, angle-bracket URLs and bare web addresses work too. Double-click
ordinary text beside a link to edit the Markdown. Code samples and raw output stay plain.
Bloodnote checks notebook links against your library and leaves other file types and
unsupported URL schemes inactive.

## Record a walkthrough

[Director mode](docs/director.md) lets a local MCP client drive a separate Bloodnote
window. Record the window with your screen recorder, save the actions as JSON and
replay them for another take. Start with `bloodnote --director` in your MCP client.
The session uses a temporary library. Running code requires `--allow-runs` and
executes with your account’s permissions.

## Ask the assistant

Select **+ Assistant** below a code or Markdown cell to ask about that cell.
Choose **Assistant** in the toolbar for a separate conversation about the notebook.
Try asking “Why does this expression return 42?” or “Which functions are shared
between these cells?” In the drawer, Enter adds a line. Ctrl+Enter on Linux
or Cmd+Enter on macOS sends the prompt. Inline chats still send with Enter.
Use **Stop** to interrupt a reply and **Close** to hide the drawer.
**Clear** forgets it, with an **Undo** until you send the next message.

A cell chat reads top to bottom, with the newest reply next to the question box.
The cell grows with the conversation. Click the bar on its left to collapse it
to one row, and click that row to open it again.

Each notebook has one ongoing conversation in the drawer. Move between Ask, Plan
and Build as you work. The assistant sees what was said in the other modes and
whether you applied, rejected or undid its edits. Conversations and unsent drafts
are still there when you reopen the notebook.

Use **Explain code** on a code cell or **Explain error** beside a failed run.
Both open the cell chat with an editable question. Check the draft, add details
and press **Send** when ready. If the result is stale, run the cell again first.

Both chats look up relevant passages in the bundled Blood guide, compiler error
table and Bloodnote Reference. Try asking “What does move do here?” Open
**Sources** beside a reply to read the numbered excerpts the model received.
Check the model’s advice against them. Ask can answer without a matching
reference. Plan and Build always include tested examples for functions, structs, loops,
UTF-8 bytes, vectors and maps.

Choose **Setup** in a chat or **Settings → Assistant** to configure the app-wide provider.

Open the provider and model dropdown in the drawer to switch models. **Refresh**
requests an updated list. If the provider offers no models, use its default
or enter a model ID in Setup.

The conversation follows new messages until you scroll up. During a task,
watch the latest steps and live draft. Changes stay temporary until review.
**Activity** on a reply expands the steps. **Logs** records prompts sent,
tool names and outcomes, permission decisions, checks, runs and reply sizes.
It excludes prompt text, arguments, code, replies and private reasoning.

**Direct API keys are disabled.** [Blood 0.0.25’s TLS implementation is unaudited](https://github.com/anomalyco/blood/blob/v0.0.25/.github/SECURITY.md).
Bloodnote can talk to an installed agent over local pipes using the
[Agent Client Protocol](https://agentclientprotocol.com/protocol/v1/transports).
The agent handles sign-in and any remote connections. You can also use Ollama.

| Choice | What to install or start |
| --- | --- |
| Codex | Sign in with `codex login` and install the [Codex ACP adapter](https://github.com/agentclientprotocol/codex-acp) with `npm install -g @agentclientprotocol/codex-acp`. Bloodnote launches `codex-acp`. |
| OpenCode | Sign in to [OpenCode](https://opencode.ai/docs/cli/acp/). Bloodnote launches `opencode acp`. |
| Antigravity | Install and sign in to [Antigravity CLI](https://antigravity.google/docs/cli/reference/). Bloodnote launches `agy acp --sandbox`. |
| Gemini CLI | Sign in to [Gemini CLI](https://geminicli.com/docs/cli/acp-mode/). Bloodnote launches `gemini --acp`. |
| Ollama | Start Ollama on `127.0.0.1:11434`. The default model is `qwen2.5-coder:7b`. To keep inference local, use a downloaded model and [disable cloud features](https://docs.ollama.com/faq#how-do-i-disable-ollamas-cloud-features). |

1. Select the installed provider, then **Test connection**. This starts an empty
   ACP session or asks Ollama for its model list. It sends no notebook content.
   If a GUI launch misses your CLI, start Bloodnote from a terminal where the
   executable is on PATH.
2. Select a model if the agent advertises any, or leave **Model ID** blank to
   use the agent’s default. Select **Save agent**. Ollama requires an ID and
   uses **Save model**.
3. Try **Explain code** on a cell and review the question before **Send**.

**Use a trusted agent and trusted notebooks.** An agent may send content to its
provider, save logs or transcripts, and use tools independently. Bloodnote
exposes no ACP file or terminal operations. Ask and inline chats decline tool permission requests.
The agent runs as your OS user. Local pipes alone do not sandbox it. Never paste
a key into a cell, chat or model field. Agent processes and notebook programs
can inherit environment variables.

Each send shares your question, matching public excerpts, the earlier conversation
in that chat and a size-limited snapshot of the chosen scope with the provider. This includes source, Markdown and
current text output, including errors. Review them for sensitive content. Binary
media and package locks are excluded. There is one active request at a time.
In a long conversation only the newest exchanges that fit are sent: up to 96 KiB
for an agent and 24 KiB for Ollama, with long earlier replies shortened. After you switch provider, Bloodnote asks before
it shares the earlier conversation with the new one.

Bloodnote keeps the last 40 exchanges of each chat in a private file on this computer,
in `~/.local/state/bloodnote/chats` (or under `$XDG_STATE_HOME`) on Linux and
`~/Library/Application Support/Bloodnote/chats` on macOS. They are never
written to the `.bnotes` file, so sharing a notebook does not share its chats.
Renaming, moving or deleting a notebook in Bloodnote does the same to its conversations.
Switching tabs stops the current reply and keeps the part you received.
Clearing a chat in Bloodnote does not delete the agent’s own records.

### Review edits from an agent

In the notebook **Assistant** drawer, **Ask** is the default. Choose **Plan**
with an ACP agent that supports MCP tools. Check that the button says
**Plan**. Try “Add a Markdown explanation above
the function and change the example to call it with 14.” Press **Send**.

* Review each proposal in the notebook area. Red lines are removed, green lines
  are added. The numbers in brackets identify cells even after a move.
* Use **Skip** or **Include** to change the selection. If a move needs a skipped
  insertion, include the insertion or skip the move too.
* Choose **Accept all**, **Apply selected** or **Reject all**. Applied changes
  autosave together. **Undo assistant edits** restores the last batch until the
  next notebook change, including a new result. Build has separate execution controls.

Plan gives the agent a temporary snapshot of the notebook and tools to read,
insert, update, move and delete cells in that copy. Plan has no notebook execution tools.
If the agent only replies in text, there is nothing to apply.
Inline chats and Ollama always use Ask. **Clear** discards pending proposals
and returns the drawer to Ask. Closing the drawer hides a pending review.

If the agent gives you an outline or says it cannot edit, check the label on
the reply. **Retry in Plan** puts your last question back in the composer.
Review it and press **Plan**. The agent still sees the earlier answers, so you
can refer to them instead of repeating yourself.

The permission dropdown defaults to **Ask before**. **Full permissions**
automatically approves eligible single-use tool calls, including the agent’s
own tools. Build can also check and run native code without asking again.
Only select this for a trusted notebook and agent. Tools can affect files
and network services outside Bloodnote. This setting stays in memory for
this notebook session. Revoke it from the drawer or choose Ask before.
Stopping, closing the drawer, changing tabs, mode, provider or model clears
the grant. Final notebook edits still need review.

In **Plan** and **Build**, providers such as Antigravity can ask permission
to call a tool. Check the tool name and details supplied by the agent in the
main pane with **Ask before** selected. Choose **Allow once** for that call, **Decline** to refuse it, or
**Stop** to end the task. If you expect a notebook edit and see an unrelated
command, decline it. These prompts are independent of notebook execution
permissions. A tool can have effects outside the notebook.

Bloodnote declines requests without a clear, single-use option. If no changes
arrive, the drawer reports whether the agent connected to the notebook tools
or encountered a declined request.
**Test connection** checks the agent session and model list only.

### Run and debug with Build

Choose **Build** in the notebook drawer with an ACP provider. Try “Check the
last example. Fix the mistake, run the corrected cell and explain the result.”
Click **Limit** to choose 3, 6 (default) or 12 checks and runs per task.
Press **Build**. A batch can include up to eight code cells and stops
at the first failure. The overall task timeout is ten minutes.

**Review before running.** With Ask before, the permission screen shows exactly what Blood
will compile, including earlier shared definitions. A check asks the compiler
to validate the source. A run can execute native code with your account’s
permissions. The agent receives text results and diagnostics, up to 8 KiB per
cell. Never run untrusted code. A scratch directory does not isolate your
files or network. Rejecting changes or restoring a notebook cannot undo
external effects.

* **Allow once** authorizes just the displayed request.
* **Allow for session** allows future checks and runs in this notebook,
  including new code from the agent. Use **Revoke** to require approval again.
  Stop, closing the drawer, changing tabs, switching modes or changing provider
  also end session access.
* **Cancel** or **Stop** interrupts the agent and its current compiler job.

Use **Activity** on the reply to inspect the attempts. Approve the final
changes in the usual review. Text results can accompany accepted cells when
the generated code still matches what ran. Runs with no proposals leave the
notebook unchanged. Restore packages and run live UI previews manually.

### Start an edit from a cell

With an ACP agent selected, choose **Propose edit** beside a completed inline
answer, or **Propose fix** beside a current error. This opens a draft in the
notebook drawer. Review the attached question and answer or error, adjust the
request and press **Send**. Sending from the drawer shares notebook context
with the agent. Only the selected exchange is attached from the cell chat.
The rest stays in the cell.

**Remove** detaches the reference. If you have typed your own instructions,
they stay in the draft. If you already have an unsent drawer draft, finish
or clear it before starting a proposal from a cell.

## Use a package in a notebook

1. Open **Packages** in the toolbar. Click in the manifest editor and paste the line below.
   You can also choose **Paste manifest** to replace the draft or **Import file** to read a
   local `package.blood` by absolute path.

   ```blood
   Dep { name: "csv", source: .Blood }
   ```

2. Choose **Review changes**. Check the source, paths, requested capabilities, native code
   and callbacks. **Trust & install** runs Blood's package manager. First-time downloads
   require Git and network access. A failed or cancelled installation keeps your last working set.
3. Run `csv.OwnedRecord.new().len()` in a Code cell. A new record has zero fields.
4. Save and reopen the notebook. The next run opens a review of the saved pins.
   Choose **Trust & restore**, then run the cell again. Approval to run code is separate.

The editor also accepts a full `Package { ... }` or a `deps` list with optional `grants`.
Only those two fields are imported. For a multi-package repository, use one `Dep` per
package with the same Git URL and tag and a different subdirectory for each. For example,
replace the sample host, names and paths below with your own.

```blood
deps: [
    Dep { name: "demo.core", source: .Git { url: "https://forge.example.org/team/demo.git", tag: "v1.0.0", path: "pkg/core" } }
    Dep { name: "demo.store", source: .Git { url: "https://forge.example.org/team/demo.git", tag: "v1.0.0", path: "pkg/store" }, caps: [.Clock, .Fs] }
]
```

This first version accepts `.Blood` packages and HTTPS `.Git` sources. Use your Git credential
manager. Keep credentials out of manifests, which travel inside the `.bnotes` file along
with the resolved `package.lock`. Approval lasts for the current tab. Blood's package
cache is shared across notebooks.

If a package depends on another package that needs permissions, Bloodnote opens
**Review additional permissions**. Read each path and its requested capabilities,
native access and callbacks. Select **Approve** for each request you trust, then
**Apply grants & retry**. You can also edit the manifest or close the drawer. The
notebook keeps its previous dependencies until the new set resolves successfully.

A UI preview can require a package both directly and through another dependency.
Keep the grants Blood requested for your notebook. Bloodnote puts the approved UI
permissions on the direct dependency in the temporary preview workspace and reuses
the same pinned UI. See the [Blood package guide](https://github.com/anomalyco/blood/blob/v0.0.25/docs/guide/packages.md).

Edit the list to change dependencies. Clear the editor and review to remove them all.
Changing dependencies can change results, so Bloodnote marks existing output stale.

## Build a small interface

Open **UI playground** in the sidebar and click **Run all**. The first build takes a little while.
Then use the result directly on the page: click **Add one**, or type in the name field.

- **Expand** opens the same preview in a drawer beside your code. Drag its edge to resize it.
- Change `s.count += 1` to `s.count += 2` and run the cell again to see the difference.
- **Stop** freezes the frame. A reopened notebook shows a snapshot until you run the cell.

Any Code cell can host an interactive preview. Put the model, message type and functions
in this cell or earlier ones. Create your app state in the cell that calls `preview`.

### Preview an existing Blood app

Keep the `draw` and `on` functions you use with `ui.app.run`. Replace the entire
`provide { ui.WindowHost }` block with a final line like this one.

```blood
preview(move app, draw, on, 1024.0, 640.0)
```

Bloodnote supplies the window host and adapts an `on` handler that takes
`mut cmds: ui.Cmds<Msg>` and returns `()`. The helper alone needs no extra packages.
Search **Reference** for **UI app preview** to copy a complete example.

The last two arguments set the logical width and height. Both views scale the
same canvas to fit and map clicks back to its coordinates. Use whole numbers from
1 to 2048 per side and up to 2,097,152 logical pixels in total. The PNG limit is 12 MiB.

The original `preview(Model {}, draw, update)` form uses a 400 × 220 canvas.
Its `update` takes `move cmds: ui.Cmds<Msg>` and returns the commands.
Search **Reference** for **UI preview** for this version.

One preview is live at a time. Editing its code, switching notebooks or running another cell stops it.
The canvas redraws after input, so there is no continuous animation yet.

## Show more than text

A result can be more than plain text. **Reference** has an example of each.

| Result | How to make it |
| --- | --- |
| Table | Return a JSON array of records with matching fields |
| Markdown | Put `text/markdown` on the first line |
| Drawing | Put `image/svg+xml` on the first line, then the SVG. Text inside an SVG is not drawn |
| Picture | Put `image/png;base64` on the first line, then the data. JPEG, GIF and WebP work too |
| Sound | Put `audio/wav;base64` on the first line, then the data. Press **Play** to hear it |

Try a table in a fresh Code cell:

```blood
@derive(std.Json)
struct Point { pub x: u64, pub y: u64 }
let points: Vec<Point> = [Point { x: 2, y: 4 }, Point { x: 3, y: 9 }]
std.json.encode(points)
```

**Raw text** shows the original result, which is also what Copy uses. Tables and Markdown previews
support up to 32 KiB, and tables up to 60 rows and six columns. Video is not supported. On Linux, sound
needs `pw-play`, `paplay`, `aplay` or `ffplay`.

## Learn as you go

- **Lessons** sit under Learn Blood. **Hint** gives a pointer for the current exercise. **Reset cell**
  restores one cell, and Undo brings back your attempt.
- **Reference** searches offline examples by topic or syntax. Try `mut`, `parse_u64` or `test`.
- **Inspect** asks the bundled language server about the symbol at the caret. Click inside `double` in
  `double(21)`, choose Inspect, then **Definition** to jump to it.
- **Find** searches code, Markdown and saved output. **Go to** jumps to the match.

## Edit and run

Click a code cell to edit it. Double-click rendered Markdown to edit its source. Typing undoes in
groups, and **Undo delete** in the footer brings back the last deleted cell.

To rename several occurrences in the focused cell, put the caret in a word and press
**Ctrl D** on Linux or **⌘ D** on macOS. Press again to add the next match. A selected
word starts at the next match immediately. Matching is case-sensitive and wraps around.
Type to replace the selections together. **Escape** leaves one cursor. A double-click
selects a word in the editor and a triple-click selects the displayed line.

With a block selected, **Tab** adds four spaces to each line. **Shift Tab** removes
up to four leading spaces or one tab. A final newline leaves the following line alone.

Run all stops at the first failure. You can keep editing during a run; a result is marked stale if its
code changed meanwhile. Adding, moving and deleting cells waits until the run ends. A run stops after
60 seconds, or 180 while a UI cell is building. Drawing an SVG stops after 20. Output stops at 256 KiB,
or 2 MiB for pictures and sound.

### Suggestions

A list opens as you type. It has the names in this cell and the ones above, Blood's keywords, and the
standard library and UI toolkit with their signatures. Type `std.` to look around, or part of a function's
name, such as `parse_u`, to find where it lives. **Tab** or **Enter** accepts, **↑** and **↓** move, and
**Escape** closes the list. Tab still indents when no list is open. Fields and methods of a value, as in
`name.`, are not suggested yet.

### Inferred types

Names without a written type show the one Blood worked out, in grey: `let total: u64 = double(21)`. It is
never part of your code, so it isn't copied, saved or exported. Types appear after a short pause in
notebooks you trust. Cells that use the UI toolkit don't show them yet. Turn them off under **Settings**
in the footer.

### If something seems stuck

**Logs** in the footer lists what the app has been doing and which steps were slow. If the window froze,
reopen the app: the log names the step the last session stopped in. It leaves out your code, results and
notebook names, so you can attach it to an issue. The file is `~/Library/Logs/Bloodnote/bloodnote.log` on
macOS and `~/.local/state/bloodnote/bloodnote.log` on Linux.

### Keyboard shortcuts

| Action | macOS | Linux |
| --- | --- | --- |
| Run the focused cell | ⌘ Enter or Shift Enter | Ctrl Enter or Shift Enter |
| Run all | ⌘ Shift Enter | Ctrl Shift Enter |
| Cancel a run | Escape | Escape |
| Accept a suggestion | Tab or Enter | Tab or Enter |
| Move between cells | ⌘ ↑ / ↓ | Ctrl ↑ / ↓ |
| Find in this notebook | ⌘ F | Ctrl F |
| Inspect the symbol at the caret | ⌘ I | Ctrl I |
| Indent / outdent selected lines | Tab / Shift Tab | Tab / Shift Tab |
| Select word or add next match | ⌘ D or Ctrl D | Ctrl D |
| Select all occurrences in this cell | ⌘ Shift L | Ctrl Shift L |
| Return to one cursor | Escape | Escape |
| Select the cell source | ⌘ A | Ctrl A |
| Undo / redo | ⌘ Z / ⌘ Shift Z | Ctrl Z / Ctrl Shift Z |
| Save | ⌘ S | Ctrl S |
| Refresh from disk | ⌘ R | Ctrl R |
| New notebook | ⌘ N | Ctrl N |

## Your files

Notebooks are JSON files ending in `.bnotes`. The original library, **On this computer**,
uses `~/Bloodnote/` or an existing `~/Blood Notes/` folder from an early preview.

### Local and network locations

1. Mount the share in macOS or Linux. Use a dedicated folder for the library.
2. Open **Settings → Locations**. Enter a name, then browse or paste a folder path such as
   `/Volumes/Studio/Notebooks` or `/mnt/studio/Notebooks`. Click **Add location**.
3. Choose **Open** or use the location menu above **New notebook** in the left drawer.
   Switching saves pending edits and closes the current tabs. Bloodnote remembers the last
   saved notebook in each location and asks for trust again when you reopen it.

Each location has its own workspaces. Rename changes the label on this computer. To
remove a location, switch away from it and choose **Forget**. Its files stay in place.

If a share is unavailable at launch, Bloodnote opens the original library. If it disconnects
while you edit, autosave pauses. Reconnect and choose **Retry**, or use **Save a copy on
this computer** to continue locally. You can also use this option for edits to a read-only
library. If the OS assigns a different identity to the remounted folder, verify the mount,
switch to the original library, then forget and add the folder again.

The operating system manages connections and credentials. Use one editor at a time per
notebook. Bloodnote does not sync offline copies or lock files across computers.

### Saving and refreshing

Bloodnote checks for external edits when you return to a tab. While an agent is editing the
current notebook, use **Refresh** beside **Move** or press **⌘ R** on macOS or **Ctrl R**
on Linux. This also rescans the sidebar. An unchanged file keeps its undo history. A changed
file loads with fresh editor buffers and, by default, asks for approval before code runs again.

If both copies changed, autosave pauses. **Save my edits as a copy** keeps your changes in
a separate file in the same workspace and leaves the agent's original in the sidebar.
**Discard my edits and reload** replaces your edits with the current file after validating it.
If the file is temporarily missing or incomplete, wait for the writer to finish and refresh again.

- Changes save automatically after a short pause. The original library retries failed saves every five seconds.
- Files are named after the notebook's title and follow it when you change it. A second notebook with the
  same title gets a number.
- Before changing a reopened notebook, Bloodnote keeps the earlier version in a `.bnotes.bak` file beside it.
- Avoid editing the same file in two windows. The last save wins, and a new title in one window leaves the
  other saving under the old name.

By default, reopened notebooks ask you to **Trust and run**. To skip this prompt for **Run** and
**Run all** in every notebook, turn on **Settings → Allow All**. Bloodnote remembers the setting
across restarts. Only enable it if you trust the code you run, since it runs with your account’s
permissions. Inspect, package installation and assistant permissions stay separate.

**Workspaces** are folders one level below the library. Click **+** beside Workspaces to add one, then
drag a notebook onto it or choose **Move**. The grid shows all other folders and scrolls after three rows. **Rename** changes the filename, which then
stays when the title changes. Neither ever replaces an existing file.

To delete a notebook, right-click it in the sidebar and choose **Delete…**. Bloodnote asks first, because
this permanently removes the file and its backup. Exported Markdown copies stay.

**Export .md** writes a Markdown copy next to the notebook, with code and text results in fenced blocks.
An SVG is exported as its source. Other pictures, sounds and UI snapshots are named but not included. Review the file before sharing it.

## Development

Bloodnote is written in Blood 0.0.25. Use the [official installer](https://github.com/anomalyco/blood#get-started)
and the [native UI dependencies](https://github.com/anomalyco/blood/blob/v0.0.25/pkg/ui/README.md).
On Linux the renderer also needs wgpu-native v29 and Clang 19 or newer.

```sh
blood pkg fetch
bash scripts/prepare-playground.sh
export BLOODNOTE_PLAYGROUND="$PWD/.tools/playground"
blood test --timeout 180
blood check
blood lint
blood run desktop.main
```

The `./blood` wrapper uses a local installation under `.tools/` when there is one. Set `WGPU_PREFIX`
before preparing the playground if the Linux headers live outside `/usr/local`. The app accepts `--smoke`
to run the starter notebook and `--smoke-ui` to drive a UI cell through the native renderer.

Read [how the code works](docs/architecture.md), the [milestones](docs/roadmap.md), the
[release workflow](.github/workflows/release.yml) and the [artwork guide](brand/README.md).
