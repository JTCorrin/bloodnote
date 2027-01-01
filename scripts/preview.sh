#!/usr/bin/env bash
# Exercise the packaged Linux UI on X11 with Mesa software rendering.
set -euo pipefail
export HOME="$RUNNER_TEMP/preview-home"
mkdir -p "$HOME"
unset XDG_CONFIG_HOME XDG_STATE_HOME
"$RUNNER_TEMP"/Bloodnote-*-linux-x86_64/bloodnote &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
sleep 5
kill -0 "$pid"
import -window root "$RUNNER_TEMP/preview.png"
# The expression in the starter notebook should produce 42 when clicked.
xdotool mousemove 259 327 click 1
for n in {1..30}; do
  if grep -q '"42"' "$HOME/Bloodnote/First steps.bnotes" 2>/dev/null; then break; fi
  sleep 1
done
import -window root "$RUNNER_TEMP/preview.png"
grep -q '"42"' "$HOME/Bloodnote/First steps.bnotes"
# Switch inferred types off and on again. The log has the run and leaves out the notebook.
settings="$HOME/.config/bloodnote/settings.json"
xdotool mousemove 1020 744 click 1
sleep 0.6
import -window root "$RUNNER_TEMP/settings.png"
xdotool mousemove 738 302 click 1
sleep 0.6
grep -q '"hints":false' "$settings"
xdotool mousemove 738 302 click 1
sleep 0.6
grep -q '"hints":true' "$settings"
# Exercise the on-demand check. GitHub may rate-limit a shared runner.
xdotool mousemove 700 452 click 1
xdotool mousemove 1020 744
sleep 3
import -window root "$RUNNER_TEMP/settings-check.png"
# The status must change, even if the request failed. Compare just the message.
before=$(convert "$RUNNER_TEMP/settings.png" -crop 434x19+322+483 +repage -format '%#' info:)
after=$(convert "$RUNNER_TEMP/settings-check.png" -crop 434x19+322+483 +repage -format '%#' info:)
[[ $before != "$after" ]]
xdotool key Escape
sleep 0.4
xdotool mousemove 956 744 click 1
sleep 0.6
import -window root "$RUNNER_TEMP/logs.png"
xdotool key Escape
sleep 0.4
grep -q 'Cell 3: finished' "$HOME/.local/state/bloodnote/bloodnote.log"
if grep -Eq 'double|First steps|did not close' "$HOME/.local/state/bloodnote/bloodnote.log"; then exit 1; fi
# Exercise focus, the native clipboard, multiline replacement and undo.
window=$(xdotool search --name 'Bloodnote' | head -1)
xdotool windowfocus "$window"
# Inspect the call, jump to its definition and copy the selected source line.
xdotool mousemove 303 359 click 1
sleep 0.4
xdotool key ctrl+i
sleep 3
import -window root "$RUNNER_TEMP/inspect.png"
xdotool mousemove 416 401 click 1
sleep 0.5
xdotool key ctrl+c
sleep 0.5
timeout 5 xclip -selection clipboard -o | grep -Fx 'pub fn double(x: u64) -> u64 { x * 2 }'
xdotool mousemove 372 359 click 1
sleep 0.4
printf 'double(\n    23\n)' | xclip -selection clipboard
xdotool key --delay 100 ctrl+a ctrl+v
sleep 2
import -window root "$RUNNER_TEMP/editing.png"
file="$HOME/Bloodnote/First steps.bnotes"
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
# A Code cell accepts a declaration without a mode switch.
printf 'fn greet() -> str {\n    "Ready\\n"\n}' > "$RUNNER_TEMP/greet.txt"
xclip -selection clipboard < "$RUNNER_TEMP/greet.txt"
xdotool key --delay 100 ctrl+a ctrl+v
sleep 1
xdotool mousemove 259 327 click 1
for n in {1..30}; do
  if grep -q 'ok: check' "$file"; then break; fi
  sleep 1
done
grep -q 'ok: check' "$file"
xdotool mousemove 858 327 click 1
sleep 0.5
timeout 5 xclip -selection clipboard -o | cmp - "$RUNNER_TEMP/greet.txt"
xdotool mousemove 372 359 click 1
printf 'missing()' | xclip -selection clipboard
xdotool key --delay 100 ctrl+a ctrl+v
sleep 1
xdotool mousemove 259 327 click 1
for n in {1..30}; do
  if grep -q 'unbound_name' "$file"; then break; fi
  sleep 1
done
sleep 0.5
import -window root "$RUNNER_TEMP/error.png"
grep -q 'unbound_name' "$file"
xdotool mousemove 998 390 click 1
sleep 0.5
timeout 5 xclip -selection clipboard -o > "$RUNNER_TEMP/copied.txt"
python3 - "$file" "$RUNNER_TEMP/copied.txt" <<'PY'
import json, sys
output = json.load(open(sys.argv[1]))['cells'][2]['output']
assert not output['ok'] and output['text'].startswith('Cell 3, line 1\n'), output
assert open(sys.argv[2], 'rb').read() == output['text'].encode(), output
PY
# Double-click to edit Markdown, render, then insert between existing cells.
xdotool mousemove 325 100 click --repeat 2 --delay 90 1
sleep 0.5
printf '# Revised\nBody text' | xclip -selection clipboard
xdotool key --delay 100 ctrl+a ctrl+v shift+Return
sleep 1
import -window root "$RUNNER_TEMP/rendered.png"
grep -q 'Revised' "$file"
xdotool mousemove 550 165 click 1
sleep 0.5
printf 'double(5)' | xclip -selection clipboard
xdotool key ctrl+v
sleep 1
import -window root "$RUNNER_TEMP/insert.png"
python3 - "$file" <<'PY'
import json, sys
cells = json.load(open(sys.argv[1]))['cells']
assert cells[0]['source'] == '# Revised\nBody text', cells
assert cells[1]['kind'] == 'Code' and cells[1]['source'] == 'double(5)', cells
assert cells[2]['id'] == 2, cells
PY
# Select rendered Markdown without editing it, then collapse and reopen Learn Blood.
xdotool mousemove 325 100 click 1
sleep 0.5
xdotool mousemove 65 430 click 1
sleep 0.5
import -window root "$RUNNER_TEMP/collapsed.png"
xdotool mousemove 65 715 click 1
sleep 0.5
# Change an exercise, reset it, then use undo to recover the attempt.
xdotool mousemove 70 528 click 1
sleep 1
xdotool mousemove 390 283 click 1
printf 'fn attempt() {}' | xclip -selection clipboard
xdotool key --delay 100 ctrl+a ctrl+v
sleep 1
practice="$HOME/Bloodnote/03 Functions.bnotes"
import -window root "$RUNNER_TEMP/exercise.png"
grep -q 'fn attempt' "$practice"
xdotool mousemove 734 250 click 1
sleep 1
grep -q 'fn double' "$practice"
xdotool key ctrl+z
sleep 1
grep -q 'fn attempt' "$practice"
# Search the offline reference, then copy the matching example.
xdotool mousemove 826 42 click 1
sleep 0.5
xdotool mousemove 320 95 click 1
xdotool type --delay 70 'parse_u64'
sleep 1
import -window root "$RUNNER_TEMP/reference.png"
xdotool mousemove 983 143 click 1
sleep 0.5
timeout 5 xclip -selection clipboard -o > "$RUNNER_TEMP/example.txt"
grep -Fx 'std.num.parse_u64("later") ?? 5' "$RUNNER_TEMP/example.txt"
# Return to the first tab and export its complete notebook.
xdotool mousemove 826 42 click 1
sleep 0.5
xdotool mousemove 310 85 click 1
sleep 0.5
xdotool mousemove 726 42 click 1
sleep 1
grep -q 'double(5)' "$HOME/Bloodnote/First steps.md"
grep -q 'unbound_name' "$HOME/Bloodnote/First steps.md"
# Find a literal, select it in the source and verify the clipboard.
xdotool key ctrl+f
sleep 0.5
printf 'double(5)' | xclip -selection clipboard
xdotool key ctrl+v
sleep 1
import -window root "$RUNNER_TEMP/find.png"
xdotool mousemove 958 89 click 1
sleep 0.5
printf 'sentinel' | xclip -selection clipboard
xdotool key ctrl+c
sleep 0.5
timeout 5 xclip -selection clipboard -o | grep -Fx 'double(5)'
# Display JSON records as a table in a new tab. Raw clipboard bytes are unchanged.
xdotool mousemove 1026 89 click 1
sleep 0.5
xdotool key ctrl+n
sleep 1
xdotool mousemove 306 173 click 1
printf '%s' '"[{\"item\":\"Notebook\",\"count\":2},{\"item\":\"Pen\",\"count\":4}]"' | xclip -selection clipboard
xdotool key ctrl+v
sleep 0.5
xdotool key ctrl+Return
for n in {1..30}; do
  if grep -q '"ok":true' "$HOME/Bloodnote/Untitled.bnotes" 2>/dev/null; then break; fi
  sleep 1
done
import -window root "$RUNNER_TEMP/table.png"
xdotool mousemove 985 204 click 1
sleep 0.5
timeout 5 xclip -selection clipboard -o | grep -Fx '[{"item":"Notebook","count":2},{"item":"Pen","count":4}]'
# Rename the actual file, create a workspace, then drag the renamed notebook into it.
xdotool mousemove 268 744 click 1
sleep 0.6
printf 'Tables' | xclip -selection clipboard
xdotool key --delay 100 ctrl+a ctrl+v Return
sleep 1
import -window root "$RUNNER_TEMP/workspace-rename.png"
test -f "$HOME/Bloodnote/Tables.bnotes"
test ! -e "$HOME/Bloodnote/Untitled.bnotes"
xdotool mousemove 174 115 click 1
sleep 0.6
printf 'Practice' | xclip -selection clipboard
xdotool key --delay 100 ctrl+v Return
sleep 1
import -window root "$RUNNER_TEMP/workspace-create.png"
test -d "$HOME/Bloodnote/Practice"
xdotool mousemove 85 274 mousedown 1 sleep 0.2 mousemove 80 220 sleep 0.3 mousemove 80 154
sleep 0.5
import -window root "$RUNNER_TEMP/workspace-drag.png"
xdotool mouseup 1
sleep 1
import -window root "$RUNNER_TEMP/workspace.png"
grep -q 'Notebook' "$HOME/Bloodnote/Practice/Tables.bnotes"
test ! -e "$HOME/Bloodnote/Tables.bnotes"
# A plain click still opens a parked file. The Move menu can return it to the root.
xdotool mousemove 70 245 click 1
sleep 0.6
xdotool mousemove 70 185 click 1
sleep 0.6
xdotool mousemove 366 744 click 1
sleep 0.6
import -window root "$RUNNER_TEMP/workspace-menu.png"
xdotool mousemove 335 85 click 1
sleep 1
import -window root "$RUNNER_TEMP/workspace-return.png"
test -f "$HOME/Bloodnote/Tables.bnotes"
test ! -e "$HOME/Bloodnote/Practice/Tables.bnotes"
# The restored cell should keep its saved table even after autosaving deletion.
table="$HOME/Bloodnote/Tables.bnotes"
xdotool mousemove 1018 140 click 1
sleep 1
python3 - "$table" <<'PY'
import json, sys
assert json.load(open(sys.argv[1]))['cells'] == []
PY
xdotool mousemove 1004 744 click 1
sleep 1
import -window root "$RUNNER_TEMP/workspace-restore.png"
python3 - "$table" <<'PY'
import json, sys
cell, = json.load(open(sys.argv[1]))['cells']
assert 'Notebook' in cell['source'] and cell['output']['stale']
PY
# Right-click a notebook. Escape keeps the file, and only the warning's own button deletes it.
doomed="$HOME/Bloodnote/First steps.bnotes"
test -f "$doomed"
xdotool mousemove 70 245 click 3
sleep 0.6
import -window root "$RUNNER_TEMP/delete-menu.png"
xdotool mousemove 107 262 click 1
sleep 0.6
import -window root "$RUNNER_TEMP/delete-warning.png"
xdotool key Escape
sleep 0.6
test -f "$doomed"
xdotool mousemove 70 245 click 3
sleep 0.6
xdotool mousemove 107 262 click 1
sleep 0.6
xdotool mousemove 670 449 click 1
sleep 1
import -window root "$RUNNER_TEMP/deleted.png"
test ! -e "$doomed"
test -f "$table"
# A new notebook's file follows its title, even when the keys arrive quickly.
xdotool key ctrl+n
sleep 1
xdotool mousemove 335 42 click 1
sleep 0.4
xdotool key ctrl+a
xdotool type --delay 15 'Shopping list: week 1'
sleep 1.5
import -window root "$RUNNER_TEMP/titled.png"
test -f "$HOME/Bloodnote/Shopping list - week 1.bnotes"
test ! -e "$HOME/Bloodnote/Untitled.bnotes"
# Suggestions follow the typing. Tab accepts one, and the text lands in the file.
xdotool mousemove 400 175 click 1
sleep 0.4
xdotool type --delay 60 'std.nu'
sleep 0.6
xdotool key Tab
xdotool type --delay 60 '.parse_u6'
sleep 0.6
import -window root "$RUNNER_TEMP/suggestions.png"
xdotool key Tab
sleep 1.5
grep -q '"std.num.parse_u64"' "$HOME/Bloodnote/Shopping list - week 1.bnotes"
# An agent edits a saved file while its tab stays open. Export reads the
# in-memory notebook, so it only sees the new cell after a successful reload.
shopping="$HOME/Bloodnote/Shopping list - week 1"
python3 - "$shopping.bnotes" <<'PY'
import json, pathlib, sys
path = pathlib.Path(sys.argv[1])
doc = json.loads(path.read_text())
doc["cells"][0]["source"] = "let updated_by_agent = 42"
path.write_text(json.dumps(doc))
PY
xdotool mousemove 457 744 click 1
sleep 0.8
import -window root "$RUNNER_TEMP/refresh.png"
xdotool mousemove 726 42 click 1
sleep 0.8
grep -q 'let updated_by_agent = 42' "$shopping.md"
# Refresh into a Markdown cell and follow a link to a newly written notebook.
# No external browser or network is needed for this end-to-end click.
python3 - "$shopping.bnotes" <<'PY'
import json, pathlib, sys
page = pathlib.Path(sys.argv[1])
doc = json.loads(page.read_text())
doc['cells'][0].update(kind='Markdown', source='[Open the linked notebook](Next%20page.bnotes) or browse [Blood on GitHub](https://github.com/anomalyco/blood).')
page.write_text(json.dumps(doc))
doc['title'] = 'Next page'
doc['cells'][0]['source'] = 'Followed a notebook link.'
page.with_name('Next page.bnotes').write_text(json.dumps(doc))
PY
xdotool key ctrl+r
sleep 0.8
import -window root "$RUNNER_TEMP/markdown-links.png"
xdotool mousemove 322 135 click 1
sleep 0.8
xdotool mousemove 726 42 click 1
sleep 0.8
grep -q 'Followed a notebook link.' "$HOME/Bloodnote/Next page.md"
