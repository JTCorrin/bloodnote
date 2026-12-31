#!/usr/bin/env bash
# Only run on disposable GitHub hosts. Never touch a developer's keyring.
set -euo pipefail
[[ ${RUNNER_ENVIRONMENT:-} == github-hosted && ${GITHUB_ACTIONS:-} == true ]] || exit 1
binary="$RUNNER_TEMP/bloodnote"
service=dev.jtcorrin.bloodnote.assistant
if [[ $RUNNER_OS == Linux && ${1:-} != isolated ]]; then
  export HOME XDG_RUNTIME_DIR
  HOME=$(mktemp -d)
  XDG_RUNTIME_DIR=$(mktemp -d)
  trap 'rm -rf -- "$HOME" "$XDG_RUNTIME_DIR"' EXIT
  dbus-run-session -- bash "$0" isolated
  exit
fi
if [[ $RUNNER_OS == Linux ]]; then
  printf '%s' test-only | gnome-keyring-daemon --unlock --components=secrets
else
  chain="$RUNNER_TEMP/provider-test.keychain-db"
  original=$(security default-keychain -d user | cut -d '"' -f2)
  security create-keychain -p fixture "$chain"
  trap 'security default-keychain -d user -s "$original"; security delete-keychain "$chain"' EXIT
  security default-keychain -d user -s "$chain"
  security unlock-keychain -p fixture "$chain"
fi
for key in test-only-1 test-only-2; do
  printf '%s\n' "$key" | "$binary" --assistant-settings save OpenAI
  if [[ $RUNNER_OS == Linux ]]; then
    [[ $(secret-tool lookup service "$service" provider OpenAI) == "$key" ]]
  else
    security find-generic-password -s "$service" -a OpenAI "$chain" >/dev/null
  fi
done
"$binary" --assistant-settings remove OpenAI
if [[ $RUNNER_OS == Linux ]]; then
  if secret-tool lookup service "$service" provider OpenAI; then exit 1; fi
else
  if security find-generic-password -s "$service" -a OpenAI "$chain" 2>/dev/null; then exit 1; fi
fi
