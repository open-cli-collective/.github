#!/usr/bin/env bash
# Compare a rendered cask's version with the cask already in the tap.
#
#   order.sh compare <tap-cask-file> <rendered-cask-file>
#       Print "<outcome> <tap-version> <rendered-version>", the tap version "-"
#       when the tap has no cask yet. The outcome is "new" (no cask in the
#       tap), "same", "newer" (the rendered cask is newer), "older" (the tap
#       already holds a newer version) or "unordered" (either version is not
#       plain dot-separated numbers, such as a pre-release, which sort -V
#       orders wrongly). Exit 1 when a version can't be read.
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

numeric() { [[ "$1" =~ ^[0-9]+(\.[0-9]+)*$ ]]; }

compare() {
  local tap="$1" rendered="$2" have want
  [ -f "$rendered" ] || { echo "::error::rendered cask not found: $rendered" >&2; return 1; }
  want="$(cask_version "$rendered")"
  if [ ! -f "$tap" ]; then echo "new - $want"; return 0; fi
  have="$(cask_version "$tap")"
  if [ "$have" = "$want" ]; then echo "same $have $want"; return 0; fi
  if ! numeric "$have" || ! numeric "$want"; then echo "unordered $have $want"; return 0; fi
  if [ "$(printf '%s\n%s\n' "$have" "$want" | sort -V | head -n 1)" = "$want" ]; then
    echo "older $have $want"
  else
    echo "newer $have $want"
  fi
}

case "${1:-}" in
  compare) shift; [ "$#" -eq 2 ] || { echo "usage: order.sh compare <tap-cask-file> <rendered-cask-file>" >&2; exit 2; }; compare "$@" ;;
  *) echo "usage: order.sh compare <tap-cask-file> <rendered-cask-file>" >&2; exit 2 ;;
esac
