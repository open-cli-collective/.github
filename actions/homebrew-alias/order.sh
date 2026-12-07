#!/usr/bin/env bash
# Compare a rendered cask's version with the cask already in the tap.
#
#   order.sh compare <tap-cask-file> <rendered-cask-file>
#       Print one word: "new" when the tap has no cask yet, "same" for equal
#       versions, "newer" when the rendered cask is newer, "older" when the tap
#       already holds a newer version. Exit 1 when a version can't be read.
#
# Release runs for consecutive tags can finish out of order (each waits for its
# own macOS runner), so the run for an older tag can reach the tap last. The
# action skips the write on "older", which keeps the tap on the newest release.
set -euo pipefail

cask_version() {
  local v
  v="$(sed -n 's/^[[:space:]]*version "\([^"]*\)"[[:space:]]*$/\1/p' "$1" | head -n 1)"
  [ -n "$v" ] || { echo "::error::no version stanza in cask: $1" >&2; return 1; }
  printf '%s\n' "$v"
}

compare() {
  local tap="$1" rendered="$2" have want
  [ -f "$rendered" ] || { echo "::error::rendered cask not found: $rendered" >&2; return 1; }
  want="$(cask_version "$rendered")"
  if [ ! -f "$tap" ]; then echo new; return 0; fi
  have="$(cask_version "$tap")"
  if [ "$have" = "$want" ]; then echo same; return 0; fi
  if [ "$(printf '%s\n%s\n' "$have" "$want" | sort -V | head -n 1)" = "$want" ]; then
    echo older
  else
    echo newer
  fi
}

case "${1:-}" in
  compare) shift; [ "$#" -eq 2 ] || { echo "usage: order.sh compare <tap-cask-file> <rendered-cask-file>" >&2; exit 2; }; compare "$@" ;;
  *) echo "usage: order.sh compare <tap-cask-file> <rendered-cask-file>" >&2; exit 2 ;;
esac
