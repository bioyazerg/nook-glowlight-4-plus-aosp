#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
STOCK_VENDOR="${1:-}"
AOSP_PRODUCT_OUT="${2:-${ANDROID_PRODUCT_OUT:-}}"

if [ -z "$STOCK_VENDOR" ] || [ ! -d "$STOCK_VENDOR" ]; then
  echo "Usage: $0 /path/to/stock_vendor [/path/to/out/target/product/E70P74_android]" >&2
  exit 1
fi

STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

for p in "$SCRIPT_DIR/text-patches/"*.patch; do
  [ -f "$p" ] || continue
  base="$(basename "$p" .patch)"
  rel="${base//__/\/}"
  mkdir -p "$STAGE/$(dirname "$rel")"
  cp -f "$STOCK_VENDOR/$rel" "$STAGE/$rel"
  patch -u "$STAGE/$rel" < "$p" >/dev/null
  echo "TEXT PATCHED: $rel"
done

python3 "$SCRIPT_DIR/binary-patches/patch_vendor_bins.py" "$STOCK_VENDOR" "$STAGE"

PIE_HALS=(
  bin/hw/android.hardware.audio@2.0-service
  bin/hw/android.hardware.keymaster@3.0-service
  bin/hw/android.hardware.media.omx@1.0-service
  bin/hw/wpa_supplicant
  lib/android.hardware.wifi.supplicant@1.0.so
  lib/android.hardware.wifi.supplicant@1.1.so
  lib/hw/android.hardware.audio.effect@2.0-impl.so
  lib/hw/android.hardware.audio@2.0-impl.so
  lib/hw/android.hardware.keymaster@3.0-impl.so
  lib/libkeymaster3device.so
  lib/libpuresoftkeymasterdevice.so
  lib/libwifi-system-iface.so
)

if [ -n "$AOSP_PRODUCT_OUT" ] && [ -d "$AOSP_PRODUCT_OUT/vendor" ]; then
  for rel in "${PIE_HALS[@]}"; do
    if [ -f "$AOSP_PRODUCT_OUT/vendor/$rel" ]; then
      mkdir -p "$STAGE/$(dirname "$rel")"
      cp -f "$AOSP_PRODUCT_OUT/vendor/$rel" "$STAGE/$rel"
    else
      echo "WARN: Missing $AOSP_PRODUCT_OUT/vendor/$rel (build target first)" >&2
    fi
  done
fi

adb root
adb wait-for-device
adb remount
adb shell 'stop'

adb shell 'rm -f /vendor/lib/libkeymaster_portable.so /vendor/lib/libsoftkeymasterdevice.so'

cd "$STAGE"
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
echo "Applied E70P74 Pie vendor patch. Rebooting..."
adb reboot
