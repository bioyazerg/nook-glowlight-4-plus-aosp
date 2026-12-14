#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
AOSP_DIR="${1:-$(pwd)}"

if [ ! -d "$AOSP_DIR/.repo" ]; then
  echo "Usage: $0 /path/to/aosp_9" >&2
  exit 1
fi

for patch in "$SCRIPT_DIR/patches/"*.patch; do
  [ -f "$patch" ] || continue
  base="$(basename "$patch" .patch)"
  repo_rel="${base//__/\/}"
  target="$AOSP_DIR/$repo_rel"
  if [ ! -d "$target" ]; then
    echo "ERROR: Missing target repo $target" >&2
    exit 1
  fi
  if git -C "$target" apply --reverse --check "$patch" >/dev/null 2>&1; then
    echo "SKIP (already applied): $repo_rel"
  else
    git -C "$target" apply --check "$patch"
    git -C "$target" apply "$patch"
    echo "APPLIED: $repo_rel"
  fi
done
