# Record a walkthrough with Director

Director opens a separate Bloodnote window with a temporary library, settings and logs.
Each session starts in **First steps**. The window title includes **Director**. Closing it
stops the session and discards the temporary notebooks. Ordinary Bloodnote launches
do not start a server.

Director draws a pointer inside the window. Park your mouse outside the window and
turn off cursor capture in your screen recorder to avoid a second pointer. Record the
window with your usual software. A **take** is a JSON list of actions for Bloodnote
to perform again. It contains typed text and timing instructions. It contains no video,
audio or model responses.

## Try a take

Review [the example](director-demo.json) first. From the repository root, with a
Director-capable Bloodnote executable on your PATH, start recording and run

```sh
bloodnote --director --allow-runs --replay docs/director-demo.json
```

The example opens a new notebook, writes a function, displays 42, then tests it.
The window closes at the end of the last pause. Add a longer pause if you need more
time for narration. On macOS, invoke the executable inside the app bundle, typically
`/Applications/Bloodnote.app/Contents/MacOS/bloodnote`.

**Only allow runs with a trusted agent or a take you have reviewed.** Without
`--allow-runs`, Director rejects run requests and takes containing them. With it,
an agent can write and execute native code with your account's permissions.
A temporary library keeps ordinary demo edits separate. It does not sandbox programs
or hide your environment from them. Use a disposable OS account or VM for isolation.

## Connect an agent

Configure a local stdio MCP server in your client. Replace the paths with absolute
paths on the machine that will show the window. Choose a new filename for each take.
For clients that accept an `mcpServers` object, a rehearsal might look like this.

```json
{
  "mcpServers": {
    "bloodnote-director": {
      "command": "/absolute/path/to/bloodnote",
      "args": ["--director", "--record", "/absolute/path/to/rehearsal.json"]
    }
  }
}
```

Add `"--allow-runs"` to the argument list for a trusted coding demo. Omit
`"--record"` and its path to practise without saving. The client starts the
window and owns the connection. Disconnecting closes the window. No port is opened.

Try this prompt with runs enabled.

> Use only bloodnote-director. Observe First steps. Run the expression, wait a
> second, then change just the multiplier from 2 to 3. Pause on the stale result.
> Run the expression again, verify 63 and hold the final shot for two seconds.
> Make each call after the previous one finishes.

## Direct the window

Calls return the notebook state, including the selected cell ID, tabs, lessons,
source and text results. Cell IDs belong to the current notebook. Tab and lesson
numbers start at 1. Observe again after manual edits. Keep the window free of
dialogs and avoid typing while an action is in progress.

| Tool | Example arguments | Effect |
| --- | --- | --- |
| `observe` | `{}` | Read the current state without adding a step to the take. |
| `open_lesson` | `{"id":6}` | Scroll the sidebar and open Ownership. |
| `click` | `{"target":"new"}` | Start a notebook with one empty code cell. |
| `click` | `{"target":"cell","id":2}` | Select a cell. |
| `click` | `{"target":"code"}` | Insert a code cell below the selection. Use `markdown` for prose. |
| `type_title` | `{"text":"Double a number"}` | Type a notebook title up to 120 bytes long. |
| `type_code` | `{"id":2,"find":"x * 2","text":"x * 3","ms":75}` | Replace the first literal match. Omit `find` to replace the entire code or Markdown cell. |
| `click` | `{"target":"render","id":3}` | Render the Markdown being edited. |
| `scroll_to` | `{"id":4}` | Bring a cell into view. |
| `run_cell` | `{"id":3}` | Click Run and wait for the real result. |
| `run_all` | `{}` | Run in order until completion or the first failure. |
| `pause` | `{"ms":1500}` | Leave time for the viewer to read. |

Other click targets are `reference`, `hint`, `save`, `tab` with a visible tab
number, and `inspect`, `reset`, `up`, `down` and `delete` with a cell ID. A control
must exist in the current view. Director cannot click permission prompts or operate
other applications. Inspect each cell's `ok`, `stale` and `output` fields. A compiler
diagnostic is a valid result for a walkthrough. Responses include up to 64 cells,
with excerpts of up to 2 KiB each for source and output. Binary media are omitted.

## Replay and refine

Director records completed actions after each step. It leaves out model thinking time,
failed tool requests and manual interactions. Start a fresh session after an interrupted
edit if you need a reproducible take. Review the JSON, adjust the pauses and replay it
with `--director --replay PATH`. Use the same window size and allow for compiler time.
A missing target or unsuccessful action stops playback with a nonzero exit status.

Use 1–30000 ms for a pause and 10–250 ms for the base typing delay (default 65).
Typing varies slightly and pauses longer at line breaks. Each edit accepts up to
4096 bytes of text. Takes are limited to 512 actions and 1 MiB. Keep typed secrets
out of the take and the agent's transcript.
