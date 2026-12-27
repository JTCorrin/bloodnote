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
