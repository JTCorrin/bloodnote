#!/bin/bash
# Called only by the installed app after the user chooses the update.
set -euo pipefail
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset TAR_OPTIONS CDPATH
umask 077

download_release() {
  local url="https://github.com/JTCorrin/bloodnote/releases/download/$tag/$name"
  curl --disable --silent --fail --location --proto '=https' --proto-redir '=https' \
    --connect-timeout 12 --max-time 600 --max-filesize 536870912 --retry 1 --retry-max-time 30 \
    --output "$archive" "$url" || exit 20
}

verify_release() {
  local sum
  if [[ $platform == Darwin ]]; then
    sum=$(shasum -a 256 < "$archive") || exit 21
  else
    sum=$(sha256sum < "$archive") || exit 21
  fi
  [[ ${sum%% *} == "$digest" ]] || exit 21
}

# The portable launch path remains stable. Only that entry is switched, after
# all files are present. Old versions, notebooks and user-added files stay put.
install_linux() {
  local package="${name%.tar.gz}" destination="$versions/$tag"
  local app="$staging/$package"
  tar --no-same-owner -xzf "$archive" -C "$staging" || exit 22
  [[ -x "$app/bloodnote" && -x "$app/toolchain/blood" && -f "$app/playground/run.sh" &&
     -f "$app/update.sh" && -f "$app/libwgpu_native.so" ]] || exit 22
  [[ $("$app/bloodnote" --version) == "$tag" ]] || exit 22
  [[ "$root/bloodnote" -ef "$here/bloodnote" ]] || exit 23
  if [[ ! -L "$root/bloodnote" ]]; then
    # Keep a hard link to the original executable next to its original libraries.
    local backup="$root/bloodnote-$current"
    [[ "$root/bloodnote" -ef "$backup" ]] || ln -- "$root/bloodnote" "$backup" || exit 23
  fi
  ln -s ".bloodnote-versions/$tag/bloodnote" "$staging/launch"
  # -n prevents accidental replacement when two app windows try the same update.
  mv -Tn -- "$app" "$destination" || exit 23
  [[ ! -e "$app" ]] || exit 23
  if ! mv -Tf -- "$staging/launch" "$root/bloodnote"; then
    mv -T -- "$destination" "$app"
    exit 23
  fi
  printf '%s\n' "$root/bloodnote"
}

install_release() {
  local tag=$1 digest=$2 current=$3
  [[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.-]+)?$ &&
     $current =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[a-zA-Z0-9.-]+)?$ &&
     $digest =~ ^[0-9a-f]{64}$ ]] || exit 22
  local platform name here root versions archive
  platform=$(uname -s)
  if [[ $platform == Darwin ]]; then
    name="Bloodnote-${tag#v}-macos-arm64.dmg"
    mkdir -p "$HOME/Downloads"
    staging=$(mktemp -d "$HOME/Downloads/Bloodnote.XXXXXXXX") || exit 23
  elif [[ $platform == Linux ]]; then
    name="Bloodnote-${tag#v}-linux-x86_64.tar.gz"
    here=$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)
    root=$here
    if [[ $here == */.bloodnote-versions/"$current" ]]; then root=${here%/.bloodnote-versions/*}; fi
    versions="$root/.bloodnote-versions"
    [[ -w "$root" && ! -L "$versions" && "$root/bloodnote" -ef "$here/bloodnote" ]] || exit 23
    mkdir -p -- "$versions" || exit 23
    staging=$(mktemp -d "$versions/.stage.XXXXXXXX") || exit 23
  else
    exit 22
  fi
  trap 'if [[ -n $staging ]]; then rm -rf -- "$staging"; fi' EXIT
  archive="$staging/$name"
  download_release
  verify_release
  if [[ $platform == Darwin ]]; then
    # Let macOS handle the image and the replacement in Applications.
    xattr -w com.apple.quarantine "0081;$(printf '%x' "$(date +%s)");Bloodnote;" "$archive" || exit 24
    staging=''
    open "$archive" || exit 24
  else
    install_linux
  fi
}

if [[ ${BASH_SOURCE[0]} == "$0" ]]; then install_release "$@"; fi
