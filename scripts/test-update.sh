#!/usr/bin/env bash
# Exercise the packaged Linux installer without contacting GitHub.
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
base="$tmp/My portable app"
mkdir "$base"
cp scripts/update.sh "$base/"
echo keep > "$base/extra"
binary() {
  printf '#!/bin/sh\necho "%s"\n' "$2" > "$1"
  chmod +x "$1"
}
binary "$base/bloodnote" v1.0.0
fixture="$tmp/package.tgz"
package() {
  local name="Bloodnote-$1-linux-x86_64"
  local app="$tmp/$name"
  mkdir -p "$app/toolchain" "$app/playground"
  binary "$app/bloodnote" "v$2"
  binary "$app/toolchain/blood" test
  cp scripts/update.sh "$app/"
  touch "$app/libwgpu_native.so" "$app/playground/run.sh"
  tar czf "$fixture" -C "$tmp" "$name"
  digest=$(sha256sum < "$fixture")
  digest=${digest%% *}
}
run_update() (
  source "$1/update.sh"
  download_release() { cp "$fixture" "$archive"; }
  install_release "$2" "$3" "$4"
)
reject() {
  local code=$1
  shift
  set +e
  run_update "$@"
  local rc=$?
  set -e
  [[ $rc == "$code" ]]
  ! compgen -G "$base/.bloodnote-versions/.stage.*" >/dev/null
}
package 1.0.1 1.0.0
reject 22 "$base" v1.0.1 "$digest" v1.0.0
package 1.0.1 1.0.1
reject 22 "$base" '../invalid' "$digest" v1.0.0
reject 21 "$base" v1.0.1 "$(printf '%064d' 0)" v1.0.0
[[ ! -L "$base/bloodnote" && $("$base/bloodnote") == v1.0.0 ]]
[[ $(run_update "$base" v1.0.1 "$digest" v1.0.0) == "$base/bloodnote" ]]
[[ -L "$base/bloodnote" && $("$base/bloodnote") == v1.0.1 ]]
[[ $("$base/bloodnote-v1.0.0") == v1.0.0 ]]
package 1.0.2-beta.1 1.0.2-beta.1
first="$base/.bloodnote-versions/v1.0.1"
[[ $(run_update "$first" v1.0.2-beta.1 "$digest" v1.0.1) == "$base/bloodnote" ]]
reject 23 "$first" v1.0.2-beta.1 "$digest" v1.0.1
[[ $("$base/bloodnote") == v1.0.2-beta.1 && $("$first/bloodnote") == v1.0.1 ]]
[[ $(cat "$base/extra") == keep ]]
