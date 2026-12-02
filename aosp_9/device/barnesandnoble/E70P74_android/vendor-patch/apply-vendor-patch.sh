#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
FILES_DIR="$SCRIPT_DIR/files"

adb root
adb wait-for-device
adb remount
adb shell 'stop'

# Remove legacy Android 8.1 keymaster libraries replaced by keymaster@3.0
adb shell 'rm -f /vendor/lib/libkeymaster_portable.so /vendor/lib/libsoftkeymasterdevice.so'

cd "$FILES_DIR"
find . -type f | sort | while read -r f; do
  rel="${f#./}"
  adb push "$rel" "/vendor/$rel" >/dev/null
  case "$rel" in
    bin/*)
      adb shell "chown root:shell '/vendor/$rel' && chmod 0755 '/vendor/$rel' && restorecon '/vendor/$rel'"
      ;;
    *)
      adb shell "chown root:root '/vendor/$rel' && chmod 0644 '/vendor/$rel' && restorecon '/vendor/$rel'"
      ;;
  esac
done

adb shell 'sync'
echo "Applied 16-file E70P74 Pie vendor patch. Rebooting..."
adb reboot
