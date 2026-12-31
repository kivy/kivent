#!/bin/bash
# Download the wheels of the last builds of master.
#
# Usage: latest_wheels.sh OUTPUT_FOLDER
#
# It gets the last three builds of each platform, and puts each build in its own
# folder, the newest first. If one platform fails for some nights, for example
# because there is no free Mac, pip still finds its older wheels. Nothing is
# downloaded if there are no wheels yet. It needs GH_TOKEN.
set -euo pipefail

output=$1
platforms="linux windows macos-ios android"
found=""  # The platforms of all builds so far, each up to three times
count=0
enough() {
  [ "$(grep -cx "$1" <<< "$found")" -ge 3 ]
}

# A pull request can come from a branch called master too, so leave those out.
runs=$(gh run list --repo "$GITHUB_REPOSITORY" --workflow wheels.yml \
  --branch master --status completed --limit 200 \
  --json databaseId,event,conclusion --jq '.[]
    | select(.event != "pull_request" and .conclusion != "skipped")
    | .databaseId')
for run in $runs; do
  names=$(gh api "repos/$GITHUB_REPOSITORY/actions/runs/$run/artifacts?per_page=100" \
    --jq '.artifacts[] | select(.expired | not) | .name | select(startswith("wheels-"))')
  wanted=()
  for platform in $platforms; do
    if grep -qx "wheels-$platform" <<< "$names" && ! enough "$platform"; then
      wanted+=(--name "wheels-$platform")
      found+="$platform"$'\n'
    fi
  done
  if [ ${#wanted[@]} = 0 ]; then continue; fi
  # The package kivent fits every platform, but it needs the modules of its own
  # build.
  if grep -qx wheels-kivent <<< "$names"; then wanted+=(--name wheels-kivent); fi
  count=$((count + 1))
  echo "Build $run: ${wanted[*]}"
  gh run download "$run" --repo "$GITHUB_REPOSITORY" "${wanted[@]}" \
    --dir "$output/$count"
  missing=""
  for platform in $platforms; do
    enough "$platform" || missing="$missing $platform"
  done
  if [ -z "$missing" ]; then break; fi
done
echo "Found $count builds with wheels"
