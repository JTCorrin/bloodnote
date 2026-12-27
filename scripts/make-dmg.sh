#!/usr/bin/env bash
# Put the app next to a shortcut to Applications, so installing is one drag.
set -euo pipefail
app=$1
out=$2
stage=$(mktemp -d "$RUNNER_TEMP/dmg.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
ditto "$app" "$stage/Bloodnote.app"
ln -s /Applications "$stage/Applications"
# The system sometimes still holds the new volume. Trying again is the usual cure.
for try in 1 2 3; do
  if hdiutil create -volname Bloodnote -srcfolder "$stage" -format UDZO -ov "$out"; then
    hdiutil verify "$out"
    exit 0
  fi
  echo "Creating the disk image failed (attempt $try)" >&2
  sleep 5
done
exit 1
