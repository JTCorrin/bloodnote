# Blood Notes milestones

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
| 6 · Distribution | Bundled toolchain, Linux archive, macOS app and checksums | Developer ID signing, notarization and release testing on target hardware |

## How to verify a release

1. Test the starter notebook and change the multiplier as described in the README.
2. Open a lesson, edit a line, close the app and reopen the saved notebook.
3. Check that running requires trust, that the changed line survives and that a failed test displays output.
4. Cancel a long-running cell. Run another expression to verify that the runner recovered.
5. Check the release's SHA256SUMS.txt against the archives, then execute the bundled program with `--smoke` from outside the source tree.
6. Run the README's `greet` declaration, insert Code below and run `greet()`. Insert Markdown, render it and double-click to edit again.
7. Inspect `double(21)` in First steps and jump to its definition. Switch tabs, find a saved error and export the notebook. Run the table example from Reference and compare its raw and rendered output.

A version tag such as `v0.1.0-alpha.1` starts the release workflow. Both native jobs must pass before publishing an explicitly marked prerelease.
