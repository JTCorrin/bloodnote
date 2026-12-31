#!/usr/bin/env bash
set -euo pipefail
out="$PWD/dist"
temp=$(mktemp -d "$RUNNER_TEMP/verify.XXXXXXXX")
trap 'rm -rf "$temp"' EXIT
cd "$temp"
expected=development
if [[ -n ${BLOODNOTE_TAG:-} ]]; then expected=$BLOODNOTE_TAG; fi
if [[ $1 == macos-arm64 ]]; then
  # Install it the way a person would: open the image, then copy the app out.
  mkdir volume
  hdiutil attach -nobrowse -readonly -mountpoint "$temp/volume" "$out"/Bloodnote-*-macos-arm64.dmg
  trap 'hdiutil detach -force "$temp/volume" >/dev/null 2>&1 || true; rm -rf "$temp"' EXIT
  [[ $(readlink volume/Applications) == /Applications ]]
  ditto volume/Bloodnote.app Bloodnote.app
  hdiutil detach "$temp/volume" || hdiutil detach -force "$temp/volume"
  test -s Bloodnote.app/Contents/Resources/Bloodnote.icns
  codesign --verify --strict Bloodnote.app
  test -s Bloodnote.app/Contents/Resources/update.sh
  [[ $(Bloodnote.app/Contents/MacOS/bloodnote --version) == "$expected" ]]
  Bloodnote.app/Contents/MacOS/bloodnote --smoke
  Bloodnote.app/Contents/MacOS/bloodnote --smoke-ui
  Bloodnote.app/Contents/MacOS/bloodnote --smoke-packages
  Bloodnote.app/Contents/MacOS/bloodnote --smoke-grants
  python3 "$GITHUB_WORKSPACE/scripts/test-acp.py" Bloodnote.app/Contents/MacOS/bloodnote
  python3 "$GITHUB_WORKSPACE/scripts/assistant-test.py" Bloodnote.app/Contents/MacOS/bloodnote
else
  tar --no-same-owner -xzf "$out"/Bloodnote-*-linux-x86_64.tar.gz
  test -s ./Bloodnote-*-linux-x86_64/bloodnote.svg
  test -s ./Bloodnote-*-linux-x86_64/update.sh
  [[ $(./Bloodnote-*-linux-x86_64/bloodnote --version) == "$expected" ]]
  unzip -tq "$out"/Bloodnote-*-brand.zip
  ./Bloodnote-*-linux-x86_64/bloodnote --smoke
  ./Bloodnote-*-linux-x86_64/bloodnote --smoke-ui
  ./Bloodnote-*-linux-x86_64/bloodnote --smoke-packages
  ./Bloodnote-*-linux-x86_64/bloodnote --smoke-grants
  python3 "$GITHUB_WORKSPACE/scripts/test-acp.py" ./Bloodnote-*-linux-x86_64/bloodnote
  python3 "$GITHUB_WORKSPACE/scripts/assistant-test.py" ./Bloodnote-*-linux-x86_64/bloodnote
fi
