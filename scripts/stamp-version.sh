#!/usr/bin/env bash
set -euo pipefail
# Never interpolate a branch, pull request name or unvalidated tag into source.
[[ -n ${BLOODNOTE_TAG:-} ]] || exit 0
[[ $BLOODNOTE_TAG =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9a-zA-Z.-]+)?$ ]] || exit 1
printf 'namespace updates\n\npub const CURRENT: str = "%s"\n' "$BLOODNOTE_TAG" > pkg/updates/version.blood
