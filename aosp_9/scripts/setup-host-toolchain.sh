#!/usr/bin/env bash
set -euo pipefail

AOSP_DIR="${1:-$(pwd)}"
if [ ! -d "$AOSP_DIR/prebuilts" ]; then
  echo "Usage: $0 /path/to/aosp_9" >&2
  exit 1
fi

CLANG_DIR="$AOSP_DIR/prebuilts/clang/host/linux-x86/clang-4691093/bin"
if [ -f "$CLANG_DIR/clang-6.0" ] && [ ! -f "$CLANG_DIR/clang-6.0.bin" ]; then
  mv "$CLANG_DIR/clang-6.0" "$CLANG_DIR/clang-6.0.bin"
  cat << 'INNER_CLANG_EOF' > "$CLANG_DIR/clang-6.0"
#!/bin/bash
BIN_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
NEW_ARGS=()
IS_COMPILE=0
IS_LINK=0

if [[ "$1" == "-cc1" || "$1" == "-cc1as" ]]; then
    IS_COMPILE=1
fi

for arg in "$@"; do
    case "$arg" in
        -flto*|-fwhole-program-vtables|-fsanitize=cfi*|-fsanitize-cfi-cross-dso|-Wl,-plugin-opt,*|-Wl,--keep-unique,*)
            ;;
        -c|-S|-E|-M|-MM|-fsyntax-only)
            IS_COMPILE=1
            NEW_ARGS+=("$arg")
            ;;
        -fuse-ld=bfd|-shared|-pie|-nostdlib)
            IS_LINK=1
            NEW_ARGS+=("$arg")
            ;;
        *)
            NEW_ARGS+=("$arg")
            ;;
    esac
done

if [ "$IS_COMPILE" -eq 0 ] && [ "$IS_LINK" -eq 1 ]; then
    NEW_ARGS+=("-Wl,--allow-shlib-undefined")
fi

exec -a "$0" "$BIN_DIR/clang-6.0.bin" "${NEW_ARGS[@]}"
INNER_CLANG_EOF
  chmod +x "$CLANG_DIR/clang-6.0"
  echo "OK: installed clang-6.0 LTO/CFI wrapper"
fi

FLEX_DIR="$AOSP_DIR/prebuilts/misc/linux-x86/flex"
if [ -f "$FLEX_DIR/flex-2.5.39" ] && [ ! -f "$FLEX_DIR/flex-2.5.39.orig" ]; then
  mv "$FLEX_DIR/flex-2.5.39" "$FLEX_DIR/flex-2.5.39.orig"
  cat << 'INNER_FLEX_EOF' > "$FLEX_DIR/flex-2.5.39"
#!/bin/sh
unset LC_CTYPE LC_NUMERIC LC_TIME LC_COLLATE LC_MONETARY LC_MESSAGES \
      LC_PAPER LC_NAME LC_ADDRESS LC_TELEPHONE LC_MEASUREMENT LC_IDENTIFICATION \
      LANGUAGE GDM_LANG
export LC_ALL=C LANG=C
exec "$(dirname "$0")/flex-2.5.39.orig" "$@"
INNER_FLEX_EOF
  chmod +x "$FLEX_DIR/flex-2.5.39"
  echo "OK: installed flex-2.5.39 LC_ALL=C wrapper"
fi
