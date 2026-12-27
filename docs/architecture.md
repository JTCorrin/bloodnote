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

## 4. The notebook owns the rules

[Notebook](../pkg/notebook/notebook.blood) is the central resource. Its methods
manage cell identity, order, source and output validity. The package has no host
capabilities. [Lessons](../pkg/notebook/lessons.blood) use those same methods.

For a function pasted into an Expression or Code cell, the view offers **Use Definitions**.
The controller calls `Notebook.use_definitions` only when you choose it. The cell keeps its
ID, source and editing history. Its previous result is cleared and later results become
stale because their next run will include the new declaration.

**Try it.** Change a Markdown cell and observe which results stay fresh.
Then edit a definition. Follow the difference through `Notebook.edit` and `invalidate`.

## 5. A pure planner builds a program

[The planner](../pkg/execution/planner.blood) builds a scratch package's source.
It records the original cell and line for each generated line. A function definition
goes at the top level. An expression goes inside a call to `std.text.show`.
A statement cell gets its own main. Earlier statement cells are never replayed.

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
No server starts when you launch Blood Notes.

## Checks worth reading

- The domain test shows why moving a cell preserves identity.
- The storage test reopens saved output and rejects unknown format versions.
- The planner test checks that locals and later declarations stay out of scope.
- Compiler integration tests execute the lesson collection with Blood itself.
- The desktop tests render a headless frame. Packaging runs the actual executable
  with `--smoke` to verify compilation, output, storage and trust handling.
