#!/usr/bin/env bash
# Drive the actual Linux keyboard path, including ISO_Left_Tab and repeated D.
set -euo pipefail
export HOME="$RUNNER_TEMP/editor-home"
mkdir -p "$HOME"
"$RUNNER_TEMP"/Bloodnote-*-linux-x86_64/bloodnote &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
sleep 5
xdotool windowfocus "$(xdotool search --name Bloodnote | head -1)"
xdotool mousemove 372 359 click 1
sleep 0.4
printf '    let count = 3\n    count + count' | xclip -selection clipboard
xdotool key --delay 100 ctrl+a ctrl+v
sleep 0.8
xdotool key --delay 110 ctrl+a shift+Tab
sleep 1
file="$HOME/Bloodnote/First steps.bnotes"
check_source() {
  python3 - "$file" "$1" <<'PY'
import json,sys
source=json.load(open(sys.argv[1]))["cells"][2]["source"]
assert source == sys.argv[2], repr(source)
PY
}
check_source $'let count = 3\ncount + count'
xdotool key --delay 110 Tab
sleep 1
check_source $'    let count = 3\n    count + count'
xdotool key --delay 120 Right ctrl+d ctrl+d ctrl+d
sleep 0.5
import -window root "$RUNNER_TEMP/editor-selections.png"
xdotool type --delay 80 'total'
sleep 1
check_source $'    let total = 3\n    total + total'
xdotool key --delay 110 Escape ctrl+z
sleep 1
check_source $'    let count = 3\n    count + count'
