#!/usr/bin/env bash
# Never publish pull request artifacts. Main makes this one beta only on
# the push that introduces its release notes, including squash merges.
set -euo pipefail
if [[ $GITHUB_REF == refs/tags/v* ]]; then
  [[ $GITHUB_REF_NAME =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9a-zA-Z.-]+)?$ ]] || exit 1
  echo "$GITHUB_REF_NAME"
elif [[ $GITHUB_EVENT_NAME == push && $GITHUB_REF == refs/heads/main ]]; then
  notes=docs/releases/v0.1.1-beta.11.md
  added=$(git diff --name-only --diff-filter=A "$BEFORE" "$GITHUB_SHA" -- "$notes")
  if [[ $added == "$notes" ]]; then echo v0.1.1-beta.11; fi
fi
