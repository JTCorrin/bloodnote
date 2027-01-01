#!/usr/bin/env bash
set -euo pipefail
script="$PWD/scripts/release-tag.sh"
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
git init -q
git config user.name fixture
git config user.email fixture@example.invalid
git commit -qm base --allow-empty
export BEFORE GITHUB_SHA
BEFORE=$(git rev-parse HEAD)
mkdir -p docs/releases
# The previous notes or a manual dispatch must never select the new beta.
touch docs/releases/v0.1.1-beta.12.md
git add docs
git commit -qm previous
GITHUB_SHA=$(git rev-parse HEAD)
export GITHUB_EVENT_NAME=push GITHUB_REF=refs/heads/main
[[ -z $(bash "$script") ]]
BEFORE=$GITHUB_SHA
touch docs/releases/v0.1.1-beta.13.md
git add docs
git commit -qm beta
GITHUB_SHA=$(git rev-parse HEAD)
[[ $(bash "$script") == v0.1.1-beta.13 ]]
[[ -z $(GITHUB_EVENT_NAME=pull_request bash "$script") ]]
[[ -z $(GITHUB_EVENT_NAME=workflow_dispatch bash "$script") ]]
[[ -z $(GITHUB_REF=refs/heads/topic bash "$script") ]]
BEFORE=$GITHUB_SHA
# Unrelated pushes cannot retry a failed release.
git commit -qm unrelated --allow-empty
GITHUB_SHA=$(git rev-parse HEAD)
[[ -z $(bash "$script") ]]
BEFORE=$GITHUB_SHA
echo corrected > docs/releases/v0.1.1-beta.13.md
git commit -qam retry
GITHUB_SHA=$(git rev-parse HEAD)
[[ $(bash "$script") == v0.1.1-beta.13 ]]
[[ -z $(GITHUB_EVENT_NAME=pull_request bash "$script") ]]
[[ -z $(GITHUB_EVENT_NAME=workflow_dispatch bash "$script") ]]
# Once a tag exists, neither rerunning this push nor editing notes republishes.
git tag v0.1.1-beta.13
[[ -z $(bash "$script") ]]
BEFORE=$GITHUB_SHA
echo changed > docs/releases/v0.1.1-beta.13.md
git commit -qam later
GITHUB_SHA=$(git rev-parse HEAD)
[[ -z $(bash "$script") ]]
[[ $(GITHUB_REF=refs/tags/v1.0.0 GITHUB_REF_NAME=v1.0.0 bash "$script") == v1.0.0 ]]
