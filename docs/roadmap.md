# Bloodnote milestones

The first preview targets Apple Silicon macOS and x86-64 Linux, including Arch and Omarchy.
The UI and compiler run on the same machine. The notebook and execution packages remain independent of the window.

| Phase | Available in the preview | Next acceptance check |
| --- | --- | --- |
| 0 · Foundation | Pinned Blood, dependency lock, native UI, CI matrix and tagged prereleases | Verify a downloaded app on a physical Mac and Wayland desktop |
| 1 · Notebook | Saved output, versioned JSON, invalidation, atomic save, session backup | Offer recovery and version migration in the UI |
| 2 · Runner | Shared definitions, scoped locals, cancellation, diagnostics, Run all | Map all compiler diagnostics and add clickable locations |
| 3 · Editor | Multiline editing, source and result copying, undo, syntax highlighting, Markdown preview, keyboard navigation | Refine long-document scrolling, input method composition and inline Markdown styling |
| 4 · Learning | Thirteen working notebooks, hints, undoable exercise reset, offline reference and architecture walkthrough | Try the exercises on macOS and Wayland |
| 5 · Developer tools | On-demand Blood LSP inspection and definition jumps, notebook search, tabs, table and Markdown previews, Markdown export, suggestions while typing, inferred types, settings and a log of slow steps | Try large notebooks and multi-tab workflows on target desktops |
| 6 · Distribution | Workspace folders, drag and drop, file renaming, action icons, Bloodnote packages, archive checks and optional signing | Verify Developer ID signing with credentials and test on target hardware |
| 7 · UI playground | Counter lesson, previews that respond on the page and in a resizable drawer | Check keyboard focus and scaling on physical Apple Silicon and Wayland desktops |
| 8 · Media output | SVG drawings, PNG, JPEG, GIF and WebP pictures, and WAV playback | Listen to a sound on macOS and on PipeWire |

## Proposed for v1 · Library locations

A **location** is a folder containing notebooks and their workspaces. Keep the existing
`~/Bloodnote/` or legacy `~/Blood Notes/` library as **On this computer**. Users can add
another local folder or a share they have already mounted in macOS or Linux. The OS
handles the connection and credentials. Direct server connections, offline sync and
simultaneous editing are outside the v1 scope.

### Using locations

- In **Settings → Locations**, choose an existing folder and give it a name such as
  **Studio NAS**. Show its full path. Allow renaming the label and forgetting a location.
  Forgetting it leaves every file in place. Keep the original library available.
- Put the active location above **New notebook** in the left drawer. Open the menu to
  switch locations or choose **Manage locations…**. Show only that location's workspaces.
  New notebooks, moves, relative links, backups and exports stay within it.
- Remember the last successful selection. If it is unavailable on launch, open the
  original library with a visible notice and **Retry**. Keep the saved location listed.
- When switching back, reopen the last saved notebook in that location if it still
  exists. Read it from disk and ask for trust before running code.

### Implementation order

1. **Make storage failures visible.** Distinguish an empty folder from a failed scan.
   Keep slow file operations off the UI thread. For added locations, verify the mounted
   volume and directory before writing. Never recreate a missing location or write into
   the local directory exposed by an unmount. Preserve the existing recovery behavior
   for the original library.
2. **Add the settings and drawer controls.** Store stable IDs, labels, absolute paths and
   the last selection in local settings. Load older settings unchanged. Reject duplicate
   folders and validate the destination before leaving the current library. Show a
   read-only location as such and disable changes to its files.
3. **Switch one library at a time.** Wait for active runs and agent edits to finish.
   Save pending edits before closing the current tabs. On failure, stay put with edits
   intact. On success, clear file menus, previews and execution approvals, then load the
   new library. Ignore late results from the previous location.
4. **Recover from disconnects.** Keep open edits and the last good listing visible.
   Pause autosave and offer **Retry** or **Save a copy on this computer**. The latter
   must create a new file in the original library, even when the share is unreachable.
   On reconnect, check the file revision before resuming. Treat a missing previously
   saved file as a conflict. Recommend one writer per notebook.

### Release checks

- Test two folders with identical notebook names. Switch both ways, restart, follow a
  link, rename, export and forget a location. Verify isolation of files and run approvals.
- Test mounted shares on macOS and Linux. Check a read-only share, a slow scan, startup
  offline, disconnect during save, recovery to a local copy and reconnect after an
  external edit. Verify that no writes land under an unmounted path.

## Notebook dependencies

- **8.1 · Manifest editor** supports a single declaration, a list, a full manifest or a file path.
  Review permissions before installing. The notebook keeps the resolved versions.
- **8.2 · Package browser** will add search and install for first-party packages.
- **8.3 · Git discovery** will list packages in a workspace for multi-select installation.
- **8.4 · Local development** will add local packages and per-machine checkout overrides.
- **8.5 · Editor support** will add dependency symbols to suggestions and improve inspection.

## Phase 7 · Experiment with Blood UI

The [Counter walkthrough](../README.md#build-a-small-interface) uses the same Code cell and
Model–View–Update pattern as Bloodnote. The [implementation notes](architecture.md#interactive-ui-cells)
cover compilation, input, saved output and process lifetime.

### Desktop acceptance checks

1. Run the Counter lesson. Click **Add one** on the page, then expand the drawer.
2. Click **Add one** again. Check for 2, type in the field and verify the source stays unchanged.
3. Drag the divider. Check that the pointer still hits both buttons and text remains legible.
4. Edit the increment, rerun and verify that the drawer stays open with a fresh counter.
5. Introduce a syntax error. Copy the diagnostic and check the last good frame is still available.
6. Close the drawer, switch tabs and reopen the saved file. Verify that only an explicit run starts code.

Future work includes responsive layout at different logical canvas sizes, richer keyboard and
IME support, and a frame clock for animations. The current worker renders on input.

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
the app, then does the same for the disk image before it replaces the ad hoc one.
