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
xdotool mousemove 259 330 click 1
for n in {1..30}; do
  if grep -q '"42"' "$HOME/Blood Notes/Notes 1.bnotes" 2>/dev/null; then break; fi
  sleep 1
done
import -window root "$RUNNER_TEMP/preview.png"
grep -q '"42"' "$HOME/Blood Notes/Notes 1.bnotes"
# Exercise focus, the native clipboard, multiline replacement and undo.
window=$(xdotool search --name 'Blood Notes' | head -1)
xdotool windowfocus "$window"
xdotool mousemove 372 367 click 1
sleep 0.4
printf 'double(\n    23\n)' | xclip -selection clipboard
xdotool key --delay 100 ctrl+a ctrl+v
sleep 2
import -window root "$RUNNER_TEMP/editing.png"
file="$HOME/Blood Notes/Notes 1.bnotes"
python3 - "$file" <<'PY'
import json, sys
cell = json.load(open(sys.argv[1]))['cells'][2]
assert cell['source'] == 'double(\n    23\n)', cell
assert cell['output']['stale'], cell
PY
xdotool key ctrl+z
sleep 2
python3 - "$file" <<'PY'
import json, sys
cell = json.load(open(sys.argv[1]))['cells'][2]
assert cell['source'] == 'double(21)', cell
PY
