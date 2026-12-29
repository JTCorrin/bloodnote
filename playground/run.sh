#!/bin/sh
# $PWD is a private temporary directory, shared only by this notebook session.
set -eu
sdk=$(cd "$(dirname "$0")" && pwd)
# Rename last, so a run cancelled during the copy starts again instead of building half a toolkit.
external=false
if [ -f workspace.blood ] && grep -Fq 'members: ["scratch"]' workspace.blood; then external=true; fi
if [ "$external" = false ] && [ ! -d pkg ]; then
  rm -rf pkg.part
  cp -R "$sdk/pkg" pkg.part
  if [ ! -f workspace.blood ]; then cp "$sdk/workspace.blood" .; fi
  mv pkg.part pkg
fi
if [ -d "$sdk/include" ]; then
  export BLOOD_CC="$sdk/cc"
  if [ "$external" = true ]; then
    # Blood checks native headers against the compiler installation prefix.
    # Expose just the installed Clang resources and bundled WebGPU headers
    # using the standard bin, include and lib/clang layout in this session.
    tools=$(mktemp -d "$PWD/.native.XXXXXXXX")
    mkdir "$tools/bin" "$tools/lib"
    cp "$sdk/cc" "$tools/bin/cc"
    ln -s "$sdk" "$tools/sdk"
    ln -s "$sdk/include" "$tools/include"
    ln -s "$(clang -print-resource-dir)" "$tools/lib/clang"
    export BLOOD_CC="$tools/bin/cc"
  fi
fi
if [ -f package.lock ]; then export BLOOD_OFFLINE=1; fi
case "$2" in
  preview)
    rm -f ready frame.png events.json
    if ! "$1" build --dev --no-color scratch.main -o playground >build.log 2>&1; then
      cat build.log >&2
      exit 1
    fi
    exec ./playground ;;
  # Checking the whole workspace would also check every line of the UI toolkit.
  check) exec "$1" check --no-color scratch ;;
  run) exec "$1" run --no-color scratch.main ;;
  test) exec "$1" test --no-color --show-output scratch ;;
  *) exit 2 ;;
esac
