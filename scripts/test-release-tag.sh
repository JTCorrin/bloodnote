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
touch docs/releases/v0.1.1-beta.9.md
git add docs
git commit -qm beta
GITHUB_SHA=$(git rev-parse HEAD)
export GITHUB_EVENT_NAME=push GITHUB_REF=refs/heads/main
[[ $(bash "$script") == v0.1.1-beta.9 ]]
[[ -z $(GITHUB_EVENT_NAME=pull_request bash "$script") ]]
[[ -z $(GITHUB_REF=refs/heads/topic bash "$script") ]]
BEFORE=$GITHUB_SHA
echo changed > docs/releases/v0.1.1-beta.9.md
git commit -qam later
GITHUB_SHA=$(git rev-parse HEAD)
[[ -z $(bash "$script") ]]
[[ $(GITHUB_REF=refs/tags/v1.0.0 GITHUB_REF_NAME=v1.0.0 bash "$script") == v1.0.0 ]]
