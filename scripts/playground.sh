#!/usr/bin/env bash
# Drive the packaged desktop, including the boundary between the editor and the child.
set -euo pipefail
export HOME="$RUNNER_TEMP/playground-home"
mkdir -p "$HOME"
"$RUNNER_TEMP"/Bloodnote-*-linux-x86_64/bloodnote &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
capture() { import -window root "$RUNNER_TEMP/ui-$1.png"; }
sleep 5
xdotool windowfocus "$(xdotool search --name Bloodnote | head -1)"
xdotool mousemove 70 214 click 1
sleep 1
xdotool mousemove 1015 40 click 1
for n in {1..75}; do
  if grep -q iVBOR "$HOME"/Bloodnote/*.bnotes 2>/dev/null; then break; fi
  kill -0 "$pid"
  sleep 1
done
capture built
file=$(grep -l iVBOR "$HOME"/Bloodnote/*.bnotes | head -1)
cp "$file" "$RUNNER_TEMP/before.bnotes"
# The preview works on the page too. Scroll to the end of the notebook and click Add one there.
xdotool mousemove 640 500 click --repeat 40 --delay 20 5
sleep 1
capture page
xdotool mousemove 294 622 click 1
sleep 2
capture page-count
! cmp -s "$file" "$RUNNER_TEMP/before.bnotes"
cp "$file" "$RUNNER_TEMP/before.bnotes"
xdotool mousemove 450 744 click 1
sleep 1
capture drawer
xdotool mousemove 720 240 click 1
sleep 2
capture count
xdotool mousemove 826 163 click 1
sleep 0.5
xdotool type --delay 100 note
sleep 2
capture name
# Only the number changes in this strip. Typing changes the greeting above the field.
region() { convert "$RUNNER_TEMP/ui-$1.png" -crop "$2" +repage -format '%#' info:; }
count='100x21+690+192'
greeting='200x21+690+119'
[[ $(region drawer "$count") != "$(region count "$count")" ]]
[[ $(region count "$count") == "$(region name "$count")" ]]
[[ $(region count "$greeting") != "$(region name "$greeting")" ]]
python3 - "$file" "$RUNNER_TEMP/before.bnotes" <<'PY'
import json, sys
after, before = (json.load(open(p))["cells"][1] for p in sys.argv[1:])
assert after["source"] == before["source"]
assert after["output"]["ok"] and after["output"]["preview"] != before["output"]["preview"]
PY
xdotool mousemove 656 380 mousedown 1 sleep 0.3 mousemove 674 380 sleep 0.3 mousemove 716 380 sleep 0.3 mouseup 1
sleep 1
capture resized
[[ $(region name "$count") != "$(region resized "$count")" ]]
xdotool mousemove 1033 36 click 1
sleep 1
capture closed
kill -0 "$pid"
