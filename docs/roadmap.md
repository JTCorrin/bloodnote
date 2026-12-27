# Bloodnote milestones

The first preview targets Apple Silicon macOS and x86-64 Linux, including Arch and Omarchy.
The UI and compiler run on the same machine. The notebook and execution packages remain independent of the window.

| Phase | Available in the preview | Next acceptance check |
| --- | --- | --- |
| 0 · Foundation | Pinned Blood, dependency lock, native UI, CI matrix and tagged prereleases | Verify a downloaded app on a physical Mac and Wayland desktop |
| 1 · Notebook | Saved output, versioned JSON, invalidation, atomic save, session backup | Offer recovery and version migration in the UI |
| 2 · Runner | Shared definitions, scoped locals, cancellation, diagnostics, Run all | Map all compiler diagnostics and add clickable locations |
| 3 · Editor | Multiline editing, source and result copying, undo, syntax highlighting, Markdown preview, keyboard navigation | Refine long-document scrolling, input method composition and inline Markdown styling |
| 4 · Learning | Twelve working notebooks, hints, undoable exercise reset, offline reference and architecture walkthrough | Try the exercises on macOS and Wayland |
| 5 · Developer tools | On-demand Blood LSP inspection and definition jumps, notebook search, tabs, table and Markdown previews, Markdown export | Try large notebooks and multi-tab workflows on target desktops |
| 6 · Distribution | Workspace folders, drag and drop, file renaming, action icons, Bloodnote packages, archive checks and optional signing | Verify Developer ID signing with credentials and test on target hardware |
| 7 · UI playground | Planned | Render a Blood UI example under a Code cell, then interact with it in a right-hand drawer |

## Phase 7 · Experiment with Blood UI

Start with a **Counter** example in Learn Blood. Edit the label, padding or colour in
an ordinary Code cell and run it. A preview should appear directly below the source.
Choose **Expand** to open a resizable right-hand drawer beside the editor. Click the
counter there and watch the number change. Rerunning the cell should refresh the same
drawer with the new code and initial state.

### 7.1 · Prove inline rendering on both desktops

The [Blood 0.0.25 UI examples](https://github.com/anomalyco/blood/blob/v0.0.25/pkg/ui/README.md)
support offscreen PNG rendering. Bloodnote's scratch package currently has no UI
dependency. First compile the counter with the pinned UI library in a temporary
package and run it with `--headless-render` and a bounded frame count. Check that the
downloaded macOS and Linux apps can find the necessary libraries on a clean machine.
Decode the result, upload it with `ui.Window.upload_image` and show it with
`ui.View.image`. Test resizing, high DPI and a missing renderer before committing to
the rendering approach.

### 7.2 · Make the preview a notebook output

Keep **+ Code** and **+ Markdown** as the only insertion choices. Provide a small UI
example showing the state, view and update functions and an explicit preview call.
The execution planner should generate the wrapper, reuse earlier functions and types,
and map errors back to the original cell. The compiler service should run trusted
code in a child process with cancellation and a timeout. Keep image bytes separate
from console output and cap both pixel dimensions and encoded size.

Show the last successful frame inline with copyable diagnostics. Save a bounded
snapshot with the notebook, mark it stale when the source changes, and reopen it
without executing code. Test old notebooks, failed renders, stop and rerun.

### 7.3 · Add the interactive drawer

Try a persistent preview process that sends frames to Bloodnote and receives pointer,
keyboard, focus and resize events. The inline snapshot can open in the drawer while
the live process starts. Label a static image clearly if live interaction is unavailable.
Route shortcuts to the focused surface. Stop the process when the preview closes,
the user switches tabs or the cell is deleted. Release image resources on replacement.

Verify that clicking the counter increments once, typing in a preview field leaves
the source alone, and closing or crashing the preview leaves the notebook usable.
Test on Apple Silicon and Linux under Wayland as well as the automated X11 build.

## How to verify a release

1. Test the starter notebook and change the multiplier as described in the README.
2. Open a lesson, edit a line, close the app and reopen the saved notebook.
3. Check that running requires trust, that the changed line survives and that a failed test displays output.
4. Cancel a long-running cell. Run another expression to verify that the runner recovered.
5. Check the release's SHA256SUMS.txt against the archives, then execute the bundled program with `--smoke` from outside the source tree.
6. Run the README's `greet` declaration, insert Code below and run `greet()`. Insert Markdown, render it and double-click to edit again.
7. Inspect `double(21)` in First steps and jump to its definition. Switch tabs, find a saved error and export the notebook. Run the table example from Reference and compare its raw and rendered output.
8. Rename a file, move it between two workspaces and restart. Check the saved output and backup. Reopen a file from the earlier `~/Blood Notes/` library.
9. On a Mac, check the signing status in the release notes before opening the downloaded app. On Arch, repeat the drag test under Wayland.

## Publishing

A version tag such as `v0.1.0-alpha.1` starts the release workflow. Both native jobs must pass before publishing an explicitly marked prerelease.

Both jobs extract and smoke-test the finished archives before publishing. The Linux job
also exercises the packaged UI on X11. The macOS job keeps the preview ad hoc signed
when no Apple credentials are configured. A partial set of secrets fails the release.

For [Developer ID signing and notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution),
configure these [GitHub Actions secrets](https://docs.github.com/en/actions/use-cases-and-examples/deploying/installing-an-apple-certificate-on-macos-runners-for-xcode-development)
and restrict who can push release tags.

| Secret | Value |
| --- | --- |
| `APPLE_CERTIFICATE_BASE64` | Base64-encoded Developer ID Application .p12 with its private key |
| `APPLE_CERTIFICATE_PASSWORD` | Password for the .p12 |
| `APPLE_ID` | Apple account email |
| `APPLE_TEAM_ID` | Developer team identifier |
| `APPLE_APP_PASSWORD` | App-specific password for notarization |

Only the signing step on macOS version tags receives these secrets. It signs the bundled
tools and app, waits for Apple to accept the submission, staples the ticket and checks
the app before replacing the ad hoc archive.
