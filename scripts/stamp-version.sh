#!/usr/bin/env bash
set -euo pipefail
# Never interpolate a branch, pull request name or unvalidated tag into source.
[[ ${GITHUB_REF_TYPE:-} == tag ]] || exit 0
[[ $GITHUB_REF_NAME =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9a-zA-Z.-]+)?$ ]] || exit 1
printf 'namespace updates\n\npub const CURRENT: str = "%s"\n' "$GITHUB_REF_NAME" > pkg/updates/version.blood
