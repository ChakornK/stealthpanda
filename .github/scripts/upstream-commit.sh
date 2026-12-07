#!/usr/bin/env bash
# Prints the lightpanda commit the current history is based on: the second parent
# of the most recent merge that pulled the lightpanda-io remote.
set -euo pipefail

merge=$(git log --merges -n 1 --format='%H' \
  --grep='lightpanda-io:main' \
  --grep='lightpanda-io/main' \
  --grep='github.com/lightpanda-io/browser')
if [[ -z "$merge" ]]; then
  echo "no upstream lightpanda merge in history" >&2
  exit 1
fi

upstream=$(git show -s --format='%P' "$merge" | cut -d' ' -f2)
if ! [[ "$upstream" =~ ^[0-9a-f]{40}$ ]]; then
  echo "merge $merge has no upstream parent" >&2
  exit 1
fi
printf '%s\n' "$upstream"
