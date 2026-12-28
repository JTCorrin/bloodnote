#!/usr/bin/env bash
# Drive the editor, permissions review and workspace grid in the packaged Linux app.
set -euo pipefail
export HOME="$RUNNER_TEMP/package-home"
mkdir -p "$HOME"/Bloodnote/{Labs,Projects,Examples,Ideas,Practice,Experiments}
"$RUNNER_TEMP"/Bloodnote-*-linux-x86_64/bloodnote &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
capture() { import -window root "$RUNNER_TEMP/packages-$1.png"; }
sleep 5
xdotool windowfocus "$(xdotool search --name Bloodnote | head -1)"
xdotool mousemove 366 744 click 1
sleep 0.6
capture destinations
xdotool key Escape
sleep 0.5
xdotool mousemove 548 42 click 1
sleep 0.6
capture open
printf 'Package {\n    name: "demo"\n    deps: [\n        Dep { name: "csv", source: .Blood }\n    ]\n}' | xclip -selection clipboard
xdotool mousemove 602 210 click 1
sleep 0.4
xdotool key --delay 100 ctrl+a ctrl+v
sleep 0.6
capture pasted
xdotool mousemove 986 740 click 1
sleep 0.6
capture review
xdotool mousemove 986 740 click 1
file="$HOME/Bloodnote/First steps.bnotes"
for n in {1..100}; do
  if grep -q 'LockedDep' "$file" 2>/dev/null; then break; fi
  kill -0 "$pid"
  sleep 1
done
capture installed
python3 - "$file" <<'PY'
import json, sys
notebook = json.load(open(sys.argv[1]))
deps = notebook["packages"]
assert "csv" in deps["manifest"] and "demo" not in deps["manifest"]
assert "LockedDep" in deps["lock"] and "csv" in deps["lock"]
assert notebook["cells"][2]["source"] == "double(21)"
PY
