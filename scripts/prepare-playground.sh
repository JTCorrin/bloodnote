#!/usr/bin/env bash
# Package the pinned Blood UI source tree so user cells can compile offline.
set -euo pipefail
out=${1:-"$PWD/.tools/playground"}
cache=${BLOOD_PKG_CACHE:-"${BLOOD_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/blood}/v1/pkgs"}
mkdir -p "$out/pkg"
cp -R playground/. "$out/"
# The package cache is keyed by the exact tree hashes in package.lock.
for name in abi color gpu motion ui ui.authority ui.doc ui.handoff ui.render_plan ui.tokens verify; do
  hash=$(awk -v name="$name" '$1=="name:" {hit=($2=="\""name"\"")} hit && $1=="hash:" {print substr($2,9,64);exit}' package.lock)
  if [[ ${#hash} != 64 || ! -f $cache/$hash/package.blood ]]; then
    echo "Missing $name in $cache. Run blood pkg fetch first." >&2
    exit 1
  fi
  mkdir -p "$out/pkg/$name"
  cp -R "$cache/$hash/." "$out/pkg/$name/"
  chmod -R u+w "$out/pkg/$name"
done
if [[ $(uname) == Linux ]]; then
  prefix=${WGPU_PREFIX:-/usr/local}
  mkdir -p "$out/include"
  cp -R "$prefix/include/webgpu" "$out/include/"
  chmod +x "$out/cc"
fi
