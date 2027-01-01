#!/usr/bin/env bash
# A main push can retry a failed build by amending the unpublished notes.
# The version job checks out full history and tags before running this script.
set -euo pipefail
if [[ $GITHUB_REF == refs/tags/v* ]]; then
  [[ $GITHUB_REF_NAME =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9a-zA-Z.-]+)?$ ]] || exit 1
  echo "$GITHUB_REF_NAME"
elif [[ $GITHUB_EVENT_NAME == push && $GITHUB_REF == refs/heads/main ]]; then
  tag=v0.1.1-beta.13
  notes=docs/releases/$tag.md
  changed=$(git diff --name-only --diff-filter=AM "$BEFORE" "$GITHUB_SHA" -- "$notes")
  if [[ $changed == "$notes" ]] && ! git show-ref --verify --quiet "refs/tags/$tag"; then
    echo "$tag"
  fi
fi
