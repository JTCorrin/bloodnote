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
# A function in an Expression should have a copyable diagnostic and an in-place fix.
printf 'fn greet() -> str {\n    "Ready\\n"\n}' > "$RUNNER_TEMP/greet.txt"
xclip -selection clipboard < "$RUNNER_TEMP/greet.txt"
xdotool key --delay 100 ctrl+a ctrl+v
sleep 1
xdotool mousemove 259 330 click 1
for n in {1..30}; do
  if grep -q 'syntax_error' "$file"; then break; fi
  sleep 1
done
sleep 0.5
import -window root "$RUNNER_TEMP/error.png"
grep -q 'syntax_error' "$file"
xdotool mousemove 998 476 click 1
sleep 0.5
timeout 5 xclip -selection clipboard -o > "$RUNNER_TEMP/copied.txt"
python3 - "$file" "$RUNNER_TEMP/copied.txt" <<'PY'
import json, sys
output = json.load(open(sys.argv[1]))['cells'][2]['output']
assert not output['ok'] and output['text'].startswith('Cell 3, line 1\n'), output
assert open(sys.argv[2], 'rb').read() == output['text'].encode(), output
PY
xdotool mousemove 858 333 click 1
sleep 0.5
timeout 5 xclip -selection clipboard -o | cmp - "$RUNNER_TEMP/greet.txt"
xdotool mousemove 290 444 click 1
sleep 2
python3 - "$file" "$RUNNER_TEMP/greet.txt" <<'PY'
import json, sys
cell = json.load(open(sys.argv[1]))['cells'][2]
assert cell['kind'] == 'Definitions' and cell['source'] == open(sys.argv[2]).read(), cell
PY
