# Read the application like a notebook

Follow one click through the source. Start with `double(21)` in First steps.

## 1. The view emits an event

In [views.blood](../apps/desktop/views.blood), the drop is a vector drawing.
The clickable row around it sends a `Run` or `Cancel` variant of `Msg`.
The view reads state through a borrow. It has no filesystem or process capabilities.

**Try it.** Change the idle colour in `red()`. The drawing and label use the same function.

## 2. The controller handles a message

In [main.blood](../apps/desktop/main.blood), `receive` queues messages. The desktop loop
owns the running processes. It calls `update` after the UI turn so an editor message
can start a job without transferring a child handle into a rendering callback.
The loop polls active jobs and redraws the window. Only one job runs at a time.

This is Model–View–Update. A controller in a web API handles a request.
Our controller handles a message and changes the state the next frame will display.
Look for `mut s` (exclusive access to state) and `move msg` (take ownership of the event).

## 3. How editing reaches the notebook

[Input routing](../apps/desktop/input.blood) translates pointer, keyboard and clipboard events.
[Buffer](../pkg/editor/buffer.blood) stores a Blood `ui.doc.Document`, a caret and an anchor.
It uses UTF-8 byte offsets for slices and moves over graphemes, so deleting an emoji takes
one keypress. The stable cell ID connects an editor to its source after reordering.
A successful document edit increments the revision. The controller copies the new source into
`Notebook.edit` only when that revision changes. Merely moving a caret cannot invalidate output.

The **Copy error** button sends a `Copy` message. The controller reads the stored
result through `copy_text` and writes it to the system clipboard. Only the view uses
`editor.first_rows` to limit the preview. Copying leaves the notebook untouched.

[Source rendering](../apps/desktop/source.blood) feeds logical lines into Blood's `syntax`
lexer. Visual rows are ranges into that original source. Long lines wrap without changing
line numbers in compiler diagnostics. The Markdown preview uses `md.parse_events` and
projects blocks into native labels. Nothing gets executed while rendering.

**Try it.** Paste a three-line expression over a result, move to a different cell, then come
back and undo. Compare the headless test in `apps/desktop/input_tests.blood` with the
system clipboard test in `scripts/preview.sh`.

### What happens when most of the notebook is offscreen

[Window measurements](../apps/desktop/window.blood) track cell heights and the source
rows near the viewport. The first draw measures the notebook. Later draws can reserve
the height of a distant cell and skip its contents. A change to the width, text,
output or other layout inputs invalidates that measurement. The test in the same file
compares visible text and positions with a fully drawn notebook after scrolling.

[Reveal](../apps/desktop/reveal.blood) handles a tricky case. Find can select a line
the view skipped. The controller asks for that cell to be drawn, scrolls the caret
or result into view, and gives it keyboard focus. A tab change cancels an old jump.

**Try it.** Run `blood test --dev apps/desktop`. In the scrolling test, compare
`part.node_count()` with `full.node_count()` after the two scenes display the same
content. The count measures how many UI elements the renderer builds per frame.

## 4. The notebook owns the rules

[Notebook](../pkg/notebook/notebook.blood) is the central resource. Its methods
manage cell identity, order, source and output validity. The package has no host
capabilities. [Lessons](../pkg/notebook/lessons.blood) use those same methods.

[Code classification](../pkg/notebook/code.blood) uses Blood's syntax lexer to
identify declaration, test and local lines. The notebook checks both the old
and new text on edit. Adding or removing a declaration makes later results stale.
Stable IDs keep editor history attached when a new block is inserted in the middle.

[Deleted cells](../apps/desktop/deleted.blood) live in a bounded stack per tab. Moving
the editing buffer onto that stack preserves the text undo history. Restoring calls
`Notebook.restore`, which marks the old output stale and invalidates dependent results.

**Try it.** Change a Markdown cell and observe which results stay fresh.
Then edit a definition. Follow the difference through `Notebook.edit` and `invalidate`.

## 5. A pure planner builds a program

[The planner](../pkg/execution/planner.blood) builds a scratch package's source.
It records the original cell and line for each generated line. The planner collects declarations from earlier Code cells
and the current cell. It wraps the current local lines in a block and displays
the final value once. A declaration on its own gets checked. Test blocks use
Blood's test runner. Earlier statements and tests are never replayed.

**Try it.** Replace `double(21)` with `double("abc")`. Find the generated line
in the diagnostic, then see how `location` maps it back to the cell.

## 6. Adapters perform external work

[Compiler](../pkg/compiler/process.blood) translates a plan into a child process.
Blood enforces that the linear child handle is consumed. A successful run waits for
the child. Cancellation aborts it. Closing the window drains outstanding jobs.

[Storage](../pkg/storage/repository.blood) decodes and validates the notebook, and
writes it atomically. It declares `needs { std.sys.Fs }`. Tests supply
`std.sys.MemFs` with `provide`, so the same code runs against a fake filesystem.

For this preview the adapters are Blood packages calling standard services directly.
A network runner would need its own transport, isolation and authentication.
No server starts when you launch Bloodnote.

## 7. Developer tools

[Tabs](../apps/desktop/tabs.blood) hold the inactive notebooks. Switching saves
pending changes and moves the book, editor buffers, selection and trust state
together. A new generation of UI keys prevents events for the outgoing document
from editing the next one. A tab and the sidebar both show the filename.

A new notebook gets its filename from its title, and the file follows later title
edits at the next save. `named_after` in [storage](../pkg/storage/library.blood)
decides whether Bloodnote chose the current name. A name typed into **Rename** stays.
A lesson that is already open is shown again instead of opening a second copy.

[Find](../apps/desktop/find.blood) searches the original UTF-8 bytes and records
the cell, offset and logical line. A source jump selects that range in the existing
buffer. The same selection code handles a jump from **Inspect**.

The [language-server adapter](../pkg/compiler/lsp.blood) sends the planner's
generated source to the local `blood lsp` process. Blood's language server uses
UTF-16 columns. The adapter translates the caret offset and maps a returned
definition line back through the plan's `Origin` entries. The controller handles
inspection separately from run results, so a lookup cannot overwrite output.

[Rich output](../apps/desktop/output.blood) and [Markdown export](../pkg/storage/export.blood)
read the same result. A table preview may reorder fields to match the first row.
The exporter keeps the original text and chooses a fence long enough to contain
embedded backticks. It names pictures and sounds instead of writing out their data.

[Media](../apps/desktop/media.blood) reads the first line of a result to recognise an SVG,
an encoded picture or a WAV file. Decoding is bounded pure Blood, since a notebook from
someone else can hold any bytes. A small SVG can take minutes to draw, so that happens once,
after a run, in a second copy of this program started with `--draw-svg`. The window stays usable, Stop
works, and the result is saved as a PNG. A picture's size comes from its header, so an off-screen
cell keeps its height while its pixels are released. Sound goes to the system's player and
starts only from a click.

[Deleting a notebook](../apps/desktop/delete_file.blood) removes the file first and its tab second, and drops
unsaved edits so autosave can't bring it back. The menu and warning cover the window and block what is under them.

### Suggestions

Blood 0.0.25's language server has no completion, so [completion](../pkg/completion/completion.blood) finds
names itself. It reads tokens with the syntax highlighter's lexer instead of parsing, so half-typed code still
works. [A generated index](../pkg/completion/library.blood) lists the public names of `std` and `ui`. Run
`scripts/library-index.py` after changing the Blood version.

The package is meant to be replaced. `List` and `Item` have the shape of the protocol's completion list, and
[`suggest`](../apps/desktop/suggest.blood) is the only function in the app that asks for one. A language server
would be asked there, and its answer passed to `offer`. The drawing, keys and undo stay as they are. A list
belongs to one caret position in one version of the text, so a late answer cannot land in the wrong place. A
test in [lsp.blood](../pkg/compiler/lsp.blood) fails as soon as the pinned server announces completion.

### Inferred types

Blood 0.0.25's language server does not answer requests for inferred types, but its checker names a type
when a trait is missing. [The probe](../pkg/execution/probe.blood) copies the function around each name,
adds a call that needs a trait nothing implements, and reads the type out of the refusal. The copy is only
checked, never run. [Hints](../apps/desktop/hints.blood) does this for visible cells after a pause and
keeps the answers next to their names while you type.

A hint is drawn between two pieces of source, so columns on the screen and in the source differ.
`pushed` and `source_column` convert between them for the caret, the selection and clicks. Hints never
change where a line wraps. Once the language server answers `textDocument/inlayHint`, only the probe has
to go.

### Finding out about a freeze

Everything the window does happens in one loop in [main.blood](../apps/desktop/main.blood). Each step
writes its name to a small `session` file before it starts, and one that takes over a quarter of a second
adds a line to the [log](../apps/desktop/journal.blood). A session that ends properly leaves the word
`closed`. Anything else there at the next start is the step where the last session stopped.

[Settings](../apps/desktop/settings.blood) live in a JSON file outside the notebooks. A missing or damaged
file means the defaults.

## Organizing a notebook

Follow a drag from [sidebar.blood](../apps/desktop/sidebar.blood) to
[library.blood](../apps/desktop/library.blood). The view sends a file path and a drag
event. The controller checks the pointer against the visible workspace rectangles
in the current scene. A click opens the notebook. Dropping onto a group and choosing
**Move** both call `move_file`.

A notebook owns its title, cells and outputs. A tab owns its path relative to the
library. [Storage](../pkg/storage/library.blood) checks names and reserves the
destination before moving a file and its backup. Once that succeeds, the controller
updates the active or parked tab and refreshes the sidebar. No notebook format change
is needed. Opening a workspace on another machine just requires copying its folder.

**Try it.** Rename a file with a second tab open, switch tabs and drag the first file
onto Learn Blood. Reopen it and save. Check the test in the desktop library module
to see why the file stays in its new folder.

## Checks worth reading

- The domain test shows why moving a cell preserves identity.
- The storage test reopens saved output and rejects unknown format versions.
- The planner test checks that locals and later declarations stay out of scope.
- Compiler integration tests execute the lesson collection with Blood itself.
- The desktop tests render a headless frame. Packaging runs the actual executable
  with `--smoke` to verify compilation, output, storage and trust handling.

## Practice and reference

The optional `lesson_number` in the saved notebook identifies a built-in exercise.
Older files default to zero, which means an ordinary notebook. Lesson titles can
change without breaking reset. [The lesson module](../pkg/notebook/lessons.blood)
looks up original code by stable cell ID. [The desktop controller](../apps/desktop/learning.blood)
replaces the full selection in one edit so Undo can recover the learner's attempt.

[Reference topics](../pkg/notebook/reference.blood) contain a short explanation
and executable Blood source. The compiler tests run each example in its own
notebook, with the same planner as the desktop. Searching and copying examples
require no compiler process.

## Interactive UI cells

The playground uses Model–View–Update twice. In the [lesson](../pkg/notebook/lessons.blood),
`Counter` owns the data, `draw` describes widgets, and `update` handles messages such as
`.Add`. In Bloodnote, [the drawer](../apps/desktop/preview_view.blood)
and [the page](../apps/desktop/output.blood) display the same texture
and convert local input coordinates to the child's 400 × 220 canvas.

1. [The planner](../pkg/execution/planner.blood) recognises a standalone `preview(...)`
   call and supplies the host capabilities. Functions and types keep their original
   notebook line numbers for diagnostics. Blood has no function overloading.
   For a five-argument call the planner substitutes a helper name of equal length
   in scratch source. That helper accepts the mutable command sink used by
   `ui.app.run` and returns it to `Scene.input_with` after the handler finishes.
2. [The compiler service](../pkg/compiler/playground.blood) uses a separate scratch
   workspace with the pinned UI sources supplied in the archive. The child builds
   locally and opens a headless Blood window. It runs with the user's permissions.
3. [The worker](../playground/scratch/preview.blood) presents a frame, writes a PNG
   and atomically publishes the logical dimensions in the ready file. It waits
   on stdin until the host sends an input batch.
   A single outstanding batch keeps the host from reading a half-written frame.
   Builds that include the toolkit may take 180 seconds and frame requests 60. Idle time is free.
4. [The desktop model](../apps/desktop/playground.blood) decodes at most 12 MiB
   of PNG data at 1× or 2× and releases offscreen textures. The notebook keeps
   the last frame as base64 and its logical dimensions. Older snapshots default
   to 400 × 220. Both views preserve the aspect ratio and translate pointer
   positions from the displayed rectangle to logical coordinates. Loading recreates
   a texture without launching a process. The live cell accepts input on the page and in the
   drawer. Shortcuts such as Save pass through to the notebook. Pointer movement is merged
   while a frame is pending.

**Try it.** Add a `.Double` message, render a third button, and implement its
branch in `update`. Run the cell and compare the inline output with the drawer.

## Following a package install

[The manifest parser](../pkg/dependencies/manifest.blood) is a pure module. It reads a single
declaration, a dependency list or a complete manifest. It keeps the original declaration
text for review, including Git subpaths and callback names. Blood remains responsible for
validating package names, sources, capabilities, grants and dependency graphs.

[The controller](../apps/desktop/packages.blood) keeps the editable draft separate from
the active notebook. After approval, [the compiler service](../pkg/compiler/packages.blood)
runs Blood's package manager in a fresh directory without any notebook code. A new list
uses the lock command. Restoring uses fetch and checks that the saved lockfile stayed
identical. Only success replaces the model. Changing the dependency set invalidates
outputs and type hints. The live preview stops before installation.

The persisted model contains the manifest and lock. Tabs retain separate runtime flags
for package approval and code execution. The planner passes the same pins to every cell
and type probe. UI cells also need the bundled toolkit, with grants at workspace scope.
The package smoke test installs CSV, runs a cell, closes the tab, restores the exact
pins and runs the same code again.

## Following an app update

[Settings](../apps/desktop/settings.blood) renders session state from the
[update controller](../apps/desktop/updates.blood). The controller owns a single
background transfer, independent of notebook jobs. Closing the sheet keeps the transfer
alive. Starting a new check clears the previous offer.

[Release selection](../pkg/updates/releases.blood) is a pure function. It compares
semantic versions against the [version stamped by CI](../scripts/stamp-version.sh)
and only returns a tag, size and digest for the expected platform. The repository and
asset naming convention are fixed. Neither a notebook nor the feed chooses a command.
The digest relies on GitHub and the release publisher as the trust boundary.

The [packaged helper](../scripts/update.sh) downloads over HTTPS and verifies the
archive. Linux stages the complete app before switching a relative symlink. macOS
opens a quarantined disk image for the user to install. The helper has no notebook
paths or elevated privileges. The Linux restart action goes through the normal
save check before launching the new app.

## Refreshing an open notebook

[Storage](../pkg/storage/repository.blood) computes a revision from the bytes used to
decode or save each notebook. Revisions live in memory alongside active and parked tabs.
[Tab activation](../apps/desktop/tabs.blood) checks the incoming file once. The footer
button and keyboard shortcut also rescan the library. There is no background polling.

[The refresh controller](../apps/desktop/refresh.blood) replaces a changed notebook only
after validation. A new generation clears editor state and invalidates previews, type
hints and queued input. The selected cell follows its ID. A changed file always goes
through normal trust checks. Before saving, compare revisions before any title-based
rename and offer a separate file for conflicting edits. This is optimistic concurrency.
An external writer can still race the interval between the check and file replacement.

## Selection and permission changes

The editor keeps extra selections in [document order](../pkg/editor/selection.blood).
The primary caret follows the newest match, even after wrapping around. One replacement
covers all selected spans and copies untouched gaps. The existing document history can
therefore undo an entire multi-cursor keystroke at once. Only the resulting text
enters the notebook. [Indentation](../pkg/editor/indent.blood) uses source newlines
independently of the visual wrap width.

Blood 0.0.25 embeds permission requests in a lock error. The
[grant parser](../pkg/dependencies/grants.blood) checks each request against the
reviewed dependency names and reconstructs supported fields. Unknown diagnostics
remain available to copy. Approval applies to a draft. Restoring a saved pin never
changes the manifest through the retry flow.

The playground references UI directly. For a pinned transitive UI, the temporary
manifest reuses its approved permissions on that direct dependency. A sibling package
with no separate tag uses its locked commit. The scratch workspace excludes the bundled
UI members to avoid name collisions. Ordinary cells keep the original grant list.

## Following an assistant request

The inline chat and drawer call one controller. Each open tab owns its threads.
A positive cell ID follows a cell as it moves. ID zero identifies the notebook
conversation. The model stores neither chats nor credentials in the notebook.

`apps/desktop/conversations.blood` keeps the threads in a private JSON file, named
after a BLAKE3 digest of the notebook’s path. The event loop calls `keep_chat`,
which writes after each reply and after a pause in typing. Files are replaced
atomically with mode 0600 in a 0700 folder. A file that cannot be read is renamed to
`.unreadable` and never overwritten. Proposals live in memory only, so a review
that was still open when the notebook closed is recorded as not applied.

`apps/desktop/cell_chat.blood` draws the inline chat in order, with the composer last.
It has no scroll area of its own. `follow_inline` scrolls the page with a growing
reply until the reader scrolls away. `resume_typing` returns the caret to the
composer after a reply unless the reader has moved on to a cell or another field.

On Send the controller snapshots the current source, Markdown and fresh text
results for the chosen scope. It excludes package pins, encoded media and stale
output. The assistant package limits context and history and creates a typed
request. The desktop pumps it through a nonblocking pipe to a child copy of
Bloodnote. Only a local Ollama request uses AIConnect and the HTTP client.
An ACP worker talks to a local executable over stdin and stdout.

One request can run alongside a compiler job. The host checks the active notebook
generation and cell ID before accepting a reply. Stop, tab switches, reloads and
deleting the source cell abort the worker. The UI displays only answer text,
renders completed Markdown without activating links, and keeps the original text
available for copying. The app never interprets response text as commands.

### Following an explanation

`Explain code` and `Explain error` seed the inline composer. The second action uses
the same output filter as the request builder. Editing a cell can invalidate
its result between opening the composer and sending, so Send checks again.

`pkg/assistant/references.blood` searches only the current question and its scoped
snapshot for whole words. It can select one checker entry, one language chapter
and one notebook example. Explicit question terms take priority. For a packaged
app the guide and diagnostic table come from the toolchain beside the executable
or in the Mac app resources. Each read is limited to 64 KiB. Development builds
without those files still have the built-in Reference examples.

The controller keeps the exact excerpts with the pending job, then with the
completed exchange. The worker numbers them in order in the user message.
The Sources sheet resolves an exchange by thread and epoch and renders those
excerpts with links disabled. Follow-up requests replay just the questions and
answers, then look up fresh excerpts for the current question.

### Provider settings and ACP

The desktop shares a worker slot between chat and Test connection. Direct cloud
providers are rejected by both the app and the workers. No API key field or
keychain integration is enabled. Ollama uses the fixed loopback endpoint.

`pkg/assistant/acp.blood` maps each provider to an executable and fixed arguments.
The worker starts a fresh process in a private temporary directory and exchanges
ACP v1 JSON-RPC messages over pipes. Each request initializes the agent and opens
a fresh session. A test ends there and returns only model IDs. A chat may set
a model via config options or the older session model API, then sends one text
prompt including the scoped context, sources and the conversation so far.
Ask, Plan and Build share one thread. `recall` takes the newest turns that fit the
provider’s budget and counts the rest. The prompt labels each turn with its mode and, for
Plan and Build, what happened to the edits. It states how many older turns were left out. A retry copies the
question into an unsent draft and leaves the previous reply behind.

The worker extracts text chunks only from the matching session. All ACP chats use newline-delimited JSON on private pipes to separate streamed text
from ACP permission prompts. Only an active session with one unambiguous
single-use option can prompt. A click must match the pending job, notebook
revision and request number. The worker maps that answer back to the original
option and RPC ID. A run-only approval never grants tool access. Ask, inline chats,
model tests and unattended workers cancel permission requests. The client
rejects filesystem and terminal callbacks in every mode. The agent may
have independent tools, logs and network access. The temporary directory and
prompt instructions do not enforce an OS sandbox. The worker requests read-only
mode for Codex and terminal sandboxing for Antigravity. Stop terminates the
worker process group. Agent-owned services and records can outlive a session.

The packaged test uses disposable agent executables on PATH to verify the
handshake, discovery, prompt, model selection, streaming and refusal paths
without provider accounts. Test connection verifies session setup, not whether
the provider permits inference with the selected model.

### Following a Plan turn

1. The desktop controller in `apps/desktop/assistant.blood` defaults each tab
   to Ask. Only an explicit Plan or Build send from the ACP notebook drawer writes a
   private snapshot. It includes stable IDs, kinds, sources and up to 4 KiB
   of fresh text output per cell. The entire snapshot must fit in 2 MiB.
2. The worker advertises one stdio MCP server during
   [ACP session setup](https://agentclientprotocol.com/protocol/v1/session-setup).
   It launches the same Bloodnote binary with `--notebook-mcp` and the turn
   directory. Ask and provider tests advertise an empty server list.
   Plan includes a small set of compiler-tested notebook examples in addition
   to matched references. The MCP server marks initialization in the turn
   directory. The ACP worker separately records whether it refused a permission
   request. Both markers are temporary and contain no prompt or response text.
3. `pkg/assistant/tools.blood` maps five typed calls to a working copy.
   `read_cell` sees staged changes. The other tools append validated changes
   to an atomic JSON file in that directory. There is no tool for executing
   code, editing dependencies, opening paths or setting outputs. One turn
   allows 32 changes, 32 KiB per replacement and 256 KiB of proposals.
4. On success `apps/desktop/review.blood` replays the proposals against the
   open notebook. An interrupted or superseded turn discards its staging
   files. The view renders raw source. Skipping an insertion reserves its
   ID, so a later operation cannot silently target a different cell.
5. On approval the controller checks for local and external changes, replays
   the selection with `pkg/assistant/changes.blood` and swaps the candidate
   into the tab once. Normal notebook methods invalidate affected outputs.
   Autosave follows the usual path. Execution trust resets. The previous
   book and displaced editor buffers support one grouped undo until the
   next mutation. The ID counter stays monotonic across undo.

### From a cell to the Plan drawer

The inline view sends a cell ID and the selected answer's epoch to
`apps/desktop/cell_request.blood`. A failed run uses the same path with no
answer epoch. The controller checks the provider, cell, reply or fresh error
and opens an editable draft. A pending review or draft takes precedence.

The tab keeps a reference to the exchange. The view and Send resolve that
reference against the notebook revision and current history. This prevents
a removed answer or a shifted history index from silently selecting another
answer. Send includes the attachment as untrusted context for that request.
It keeps the typed instruction in the drawer history. The reply returns
through the standard review and undo path.

### Following a Build run

The desktop and MCP server have distinct jobs. Build mode starts
`--notebook-agent`, which adds `list_cells`, `read_output`, `search_blood_docs`,
`check_cell`, `run_cell` and `run_cells` to the Plan catalog. Ask has no MCP
server. A model response never dispatches commands.

1. `pkg/assistant/runs.blood` sends a bounded typed request via the private turn
   directory. It contains a correlation number, code cell IDs and the check flag.
   Only the tool process waits for a matching response.
2. `apps/desktop/agent.blood` rebuilds the proposed book using the desktop’s
   original notebook and validated changes. It creates the actual compiler
   plans, including shared definitions and the notebook’s restored packages.
   The permission view displays those plans. The controller keeps the approved
   plans in memory even if the agent changes its files while waiting.
3. The event loop polls a separate compiler queue. Each invocation gets a
   fresh scratch directory, the usual compiler timeout and output limits.
   An interrupted turn cancels that queue. Only bounded text returns to the
   agent. The controller checks notebook generation, revision, file conflicts,
   run budget and package state independently of the model.
4. Approval to run and approval to apply are separate. During review, a
   recorded output attaches only when the final compiler source and verb
   match. The existing grouped undo restores the previous notebook. A grant
   is in-memory and scoped to the current notebook session.

The drawer composer in `apps/desktop/composer.blood` shares the cell editor’s
document, selection and keyboard handling. It owns a separate undo stack and
viewport. Sending or clearing a conversation resets that editor.

### Chat progress and permissions

The UI calls the existing editing and execution paths Plan and Build.
The drawer in `chat_controls.blood` reuses model discovery from Settings.
The chat follows the bottom of its scroll area until the reader scrolls up.

The worker maps ACP notifications to fixed status phrases. Thought chunks
produce a thinking indicator only. In parallel, the MCP process writes up to
256 tool events to a temporary activity file. The desktop validates event
names and outcomes, polls at most every 150 ms while working, and drains
the file on completion. This lets providers that omit tool updates still
show actual notebook work. These events cannot grant access. Staged edits
are replayed against a copy for live preview and checked again at review.

Full permissions belongs to the active chat. The desktop answers each valid
ACP request on the private pipe using its one-time option. It never selects
a permanent provider grant. Build also authorizes notebook runs within the
existing limits. Stop, tab and mode changes, closing, provider or model
changes and manual revocation reset access. The journal stores fixed activity
labels, counts, timings and outcomes. Chat content stays out of the log.
