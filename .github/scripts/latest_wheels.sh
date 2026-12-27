#!/bin/bash
# Download the wheels of the last builds of master.
#
# Usage: latest_wheels.sh OUTPUT_FOLDER
#
# It gets the last three builds, each in its own folder, the newest first. If
# one platform failed, pip then finds an older wheel for it. Nothing is
# downloaded if there are no wheels yet. It needs GH_TOKEN.
set -euo pipefail

output=$1
count=0
# A pull request can come from a branch called master too, so leave those out.
runs=$(gh run list --repo "$GITHUB_REPOSITORY" --workflow wheels.yml \
  --branch master --status completed --limit 30 --json databaseId,event \
  --jq '.[] | select(.event != "pull_request") | .databaseId')
for run in $runs; do
  names=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$run/artifacts?per_page=100" \
    --jq '.artifacts[] | select(.expired | not) | .name | select(startswith("wheels-"))')
  if [ -z "$names" ]; then continue; fi
  count=$((count + 1))
  echo "Build $run:" $names
  gh run download "$run" --repo "$GITHUB_REPOSITORY" --pattern 'wheels-*' \
    --dir "$output/$count"
  if [ "$count" = 3 ]; then break; fi
done
echo "Found $count builds with wheels"
