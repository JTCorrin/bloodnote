#!/usr/bin/env bash
set -euo pipefail
out="$PWD/dist"
temp=$(mktemp -d "$RUNNER_TEMP/verify.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
cd "$temp"
if [[ $1 == macos-arm64 ]]; then
  ditto -x -k "$out"/Bloodnote-*-macos-arm64.zip .
  test -s Bloodnote.app/Contents/Resources/Bloodnote.icns
  codesign --verify --strict Bloodnote.app
  Bloodnote.app/Contents/MacOS/bloodnote --smoke
  Bloodnote.app/Contents/MacOS/bloodnote --smoke-ui
else
  tar --no-same-owner -xzf "$out"/Bloodnote-*-linux-x86_64.tar.gz
  test -s ./Bloodnote-*-linux-x86_64/bloodnote.svg
  unzip -tq "$out"/Bloodnote-*-brand.zip
  ./Bloodnote-*-linux-x86_64/bloodnote --smoke
  ./Bloodnote-*-linux-x86_64/bloodnote --smoke-ui
fi
