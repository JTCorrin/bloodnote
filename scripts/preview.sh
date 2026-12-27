#!/usr/bin/env bash
# Exercise the packaged Linux UI on X11 with Mesa software rendering.
set -euo pipefail
export HOME="$RUNNER_TEMP/preview-home"
mkdir -p "$HOME"
"$RUNNER_TEMP"/Blood-Notes-*-linux-x86_64/blood-notes &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
sleep 5
kill -0 "$pid"
import -window root "$RUNNER_TEMP/preview.png"
# The expression in the starter notebook should produce 42 when clicked.
xdotool mousemove 259 340 click 1
for n in {1..30}; do
  if grep -q '"42"' "$HOME/Blood Notes/Notes 1.bnotes" 2>/dev/null; then break; fi
  sleep 1
done
import -window root "$RUNNER_TEMP/preview.png"
grep -q '"42"' "$HOME/Blood Notes/Notes 1.bnotes"
