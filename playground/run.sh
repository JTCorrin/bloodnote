#!/bin/sh
# $PWD is a private temporary directory, shared only by this notebook session.
set -eu
sdk=$(cd "$(dirname "$0")" && pwd)
if [ ! -f pkg/ui/package.blood ]; then
  cp -R "$sdk/pkg" "$sdk/workspace.blood" .
fi
if [ -d "$sdk/include" ]; then export BLOOD_CC="$sdk/cc"; fi
case "$2" in
  preview)
    rm -f ready frame.png events.json
    if ! "$1" build --dev --no-color scratch.main -o playground >build.log 2>&1; then
      cat build.log >&2
      exit 1
    fi
    exec ./playground ;;
  check) exec "$1" check --no-color ;;
  run) exec "$1" run --no-color scratch.main ;;
  test) exec "$1" test --no-color --show-output scratch ;;
  *) exit 2 ;;
esac
