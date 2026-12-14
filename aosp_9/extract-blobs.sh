#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DEV_DST="${1:-$SCRIPT_DIR/device/barnesandnoble/E70P74_android}"
STOCK_ROOT="${2:-}"

if [ -n "$STOCK_ROOT" ] && [ -f "$STOCK_ROOT/system/default.bin" ]; then
  mkdir -p "$DEV_DST/proprietary"
  cp -f "$STOCK_ROOT/system/default.bin" "$DEV_DST/proprietary/default.bin"
  echo "Extracted proprietary/default.bin from stock system/"
fi

echo "Checking proprietary binaries in $DEV_DST against SHA256SUMS..."
(cd "$DEV_DST" && sha256sum -c proprietary/SHA256SUMS)
