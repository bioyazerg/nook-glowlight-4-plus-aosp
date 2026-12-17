#!/usr/bin/env bash
set -euo pipefail

DEST="$(cd "$(dirname "$0")" && pwd)"
BASE="${1:-${AOSP_BASE:-$(cd "$DEST/.." && pwd)}}"
STOCK_VENDOR="${2:-${STOCK_VENDOR:-$BASE/SuperRs-Kitchen_Linux-64_v1.2.1.5/superr_stock_unpacked/vendor}}"

mkdir -p "$DEST/docs" "$DEST/bootloader"

sanitize_doc() {
  local src="$1" dst="$2"
  [ -f "$src" ] || return 0
  local ws
  ws="$(cd "$BASE" && pwd)"
  sed -E \
    -e "s|${ws}/aosp_9|\$AOSP_DIR|g" \
    -e "s|${ws}/backups|\$BACKUP_DIR|g" \
    -e "s|${ws}|\$WORKSPACE_DIR|g" \
    "$src" > "$dst"
}

sanitize_doc "$BASE/NOTES_NOOKBUTTON.md" "$DEST/docs/NOTES_NOOKBUTTON.md"
sanitize_doc "$BASE/aosp_9/NOTES_HWCOMPOSER.md" "$DEST/docs/NOTES_HWCOMPOSER.md"
sanitize_doc "$BASE/aosp_9/NOTES.md" "$DEST/docs/NOTES_AOSP9.md"
sanitize_doc "$BASE/aosp_8.1/NOTES.md" "$DEST/docs/NOTES_AOSP8.1.md"

export_aosp9() {
  local src_tree="$BASE/aosp_9"
  local out_tree="$DEST/aosp_9"
  [ -d "$src_tree" ] || { echo "ERROR: Missing $src_tree" >&2; exit 1; }

  rm -rf "$out_tree"
  mkdir -p "$out_tree/device/barnesandnoble/E70P74_android" \
           "$out_tree/patches" \
           "$out_tree/scripts" \
           "$out_tree/vendor-patch/text-patches" \
           "$out_tree/vendor-patch/binary-patches"

  # 1. Export clean device tree (excluding backups, duplicate patched modules, and unused proprietary files)
  rsync -a \
    --exclude='.git' \
    --exclude='*.bak' \
    --exclude='*.bak_*' \
    --exclude='*.orig' \
    --exclude='*.rej' \
    --exclude='*~' \
    --exclude='/patches_*.patch' \
    --exclude='/vendor-patch' \
    --exclude='/kernel' \
    --exclude='/prebuilt/disp.ko.patched' \
    --exclude='/prebuilt/inkos' \
    --exclude='/proprietary/default.bin' \
    --exclude='/proprietary/libskia.so' \
    --exclude='/proprietary/hwcomposer.virgo.so' \
    --exclude='/proprietary/ld.config.txt' \
    --exclude='/proprietary/prop.default' \
    "$src_tree/device/barnesandnoble/E70P74_android/" \
    "$out_tree/device/barnesandnoble/E70P74_android/"

  # 2. Portable env.sh without hardcoded user paths
  cat << 'INNER_ENV_EOF' > "$out_tree/device/barnesandnoble/E70P74_android/env.sh"
#!/usr/bin/env bash

export LC_ALL=C

SCRIPT_TOP="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." 2>/dev/null && pwd)"
if [ -d "$PWD/prebuilts/python/linux-x86/2.7.5/bin" ]; then
    export PATH="$PWD/prebuilts/python/linux-x86/2.7.5/bin:$PATH"
elif [ -d "$SCRIPT_TOP/prebuilts/python/linux-x86/2.7.5/bin" ]; then
    export PATH="$SCRIPT_TOP/prebuilts/python/linux-x86/2.7.5/bin:$PATH"
fi

if [ -z "${JAVA_HOME:-}" ] && [ -d "/usr/lib/jvm/java-8-openjdk-amd64" ]; then
    export JAVA_HOME="/usr/lib/jvm/java-8-openjdk-amd64"
fi
[ -n "${JAVA_HOME:-}" ] && export PATH="$JAVA_HOME/bin:$PATH"

export SKIP_ABI_CHECKS=true
export _JAVA_OPTIONS="${_JAVA_OPTIONS:--Xmx16g -XX:TieredStopAtLevel=1}"

source build/envsetup.sh
lunch aosp_E70P74_android-userdebug

alias build-aosp='setarch x86_64 -R make -j$(nproc) bootimage systemimage vendorimage'
alias build-aosp-single='setarch x86_64 -R make -j1 bootimage systemimage vendorimage'

echo "Loaded E70P74 AOSP environment -> Product: $TARGET_PRODUCT | Device: $TARGET_DEVICE"
INNER_ENV_EOF
  chmod +x "$out_tree/device/barnesandnoble/E70P74_android/env.sh"

  # 3. Export unified git patches for all modified AOSP source repos (skipping prebuilts/ and *.bak)
  python3 - "$src_tree" "$out_tree/patches" << 'INNER_PY_PATCHES_EOF'
import os, subprocess, sys
from pathlib import Path

root = Path(sys.argv[1])
patches_dir = Path(sys.argv[2])
skip = {"out", ".repo", "prebuilts", "vendor-patch", "device"}

for dirpath, dirnames, _ in os.walk(root):
    dirnames[:] = [d for d in dirnames if d not in skip]
    if ".git" in dirnames:
        repo = Path(dirpath)
        dirnames.remove(".git")
        st = subprocess.check_output(["git", "-C", str(repo), "status", "--porcelain"], text=True).splitlines()
        if not st:
            continue
        rel = str(repo.relative_to(root))
        untracked = []
        for line in st:
            if line.startswith("?? "):
                p = line[3:].strip()
                if not p.endswith((".bak", ".orig", ".rej", "~")):
                    untracked.append(p)
        if untracked:
            subprocess.run(["git", "-C", str(repo), "add", "-N", "--", *untracked], check=True)
        try:
            diff = subprocess.check_output(
                ["git", "-C", str(repo), "diff", "HEAD", "--", ".", ":!*.bak", ":!*.orig", ":!*.rej"],
                text=True,
            )
        finally:
            if untracked:
                subprocess.run(["git", "-C", str(repo), "reset", "-q", "--", *untracked], check=True)
        if diff.strip():
            patch_name = rel.replace("/", "__") + ".patch"
            (patches_dir / patch_name).write_text(diff, encoding="utf-8")
            print(f"  [aosp_9] Exported patches/{patch_name}")
INNER_PY_PATCHES_EOF
}

SAVED_TEXT_PATCHES="$(mktemp -d)"
trap 'rm -rf "$SAVED_TEXT_PATCHES"' EXIT
if [ -d "$DEST/aosp_9/vendor-patch/text-patches" ]; then
  cp -a "$DEST/aosp_9/vendor-patch/text-patches/." "$SAVED_TEXT_PATCHES/"
fi

export_aosp9

A9_SRC="$BASE/aosp_9"
A9_OUT="$DEST/aosp_9"
DEV_SRC="$A9_SRC/device/barnesandnoble/E70P74_android"

# 4. apply-patches.sh
cat << 'INNER_APPLY_PATCHES_EOF' > "$A9_OUT/apply-patches.sh"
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
INNER_APPLY_PATCHES_EOF
chmod +x "$A9_OUT/apply-patches.sh"

# 5. scripts/setup-host-toolchain.sh
cat << 'INNER_TOOLCHAIN_EOF' > "$A9_OUT/scripts/setup-host-toolchain.sh"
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
INNER_TOOLCHAIN_EOF
chmod +x "$A9_OUT/scripts/setup-host-toolchain.sh"

# 6. SHA256SUMS + extract-blobs.sh for proprietary/prebuilt device binaries not committed to Git
python3 - "$DEV_SRC" "$A9_OUT/device/barnesandnoble/E70P74_android/proprietary/SHA256SUMS" << 'INNER_PY_SHA_EOF'
import hashlib, sys
from pathlib import Path

dev = Path(sys.argv[1])
out = Path(sys.argv[2])
entries = [
    ("kernel", dev / "kernel"),
    ("proprietary/default.bin", dev / "proprietary/default.bin"),
    ("proprietary/libskia.so", dev / "proprietary/libskia.so"),
]
lines = []
for rel, p in entries:
    if p.is_file():
        h = hashlib.sha256(p.read_bytes()).hexdigest()
        lines.append(f"{h}  {rel}")
out.write_text("\n".join(lines) + "\n", encoding="utf-8")
INNER_PY_SHA_EOF

cat << 'INNER_BLOBS_EOF' > "$A9_OUT/extract-blobs.sh"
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
INNER_BLOBS_EOF
chmod +x "$A9_OUT/extract-blobs.sh"

# 7. Export clean text diffs + byte-offset binary patches against stock /vendor
if [ -d "$STOCK_VENDOR" ] && [ -d "$DEV_SRC/vendor-patch/files" ]; then
  python3 - "$STOCK_VENDOR" "$DEV_SRC/vendor-patch/files" "$A9_OUT/vendor-patch" "$SAVED_TEXT_PATCHES" << 'INNER_PY_VENDOR_EOF'
import hashlib, json, shutil, subprocess, sys
from pathlib import Path

stock_v = Path(sys.argv[1])
mod_v = Path(sys.argv[2])
out_vp = Path(sys.argv[3])
saved_tp = Path(sys.argv[4])

text_files = [
    "build.prop",
    "etc/audio_mixer_paths.xml",
    "etc/init/hw/init.device.rc",
    "etc/wifi/wpa_supplicant_overlay.conf",
    "manifest.xml",
    "usr/idc/cyttsp5_mt.idc",
]
handled_patches = set()
for rel in text_files:
    sf = stock_v / rel
    mf = mod_v / rel
    if sf.is_file() and mf.is_file():
        pname = rel.replace("/", "__") + ".patch"
        handled_patches.add(pname)
        res = subprocess.run(
            ["diff", "-u", f"--label=a/{rel}", f"--label=b/{rel}", str(sf), str(mf)],
            text=True,
            capture_output=True,
        )
        if res.stdout.strip():
            (out_vp / "text-patches" / pname).write_text(res.stdout, encoding="utf-8")
            print(f"  [vendor-patch] Exported text-patches/{pname}")

for old_patch in sorted(saved_tp.glob("*.patch")):
    if old_patch.name not in handled_patches:
        shutil.copy2(old_patch, out_vp / "text-patches" / old_patch.name)
        print(f"  [vendor-patch] Preserved text-patches/{old_patch.name}")

bin_files = [
    "modules/disp.ko",
    "lib/hw/hwcomposer.virgo.so",
]
manifest = {}
for rel in bin_files:
    sf = stock_v / rel
    mf = mod_v / rel
    if not (sf.is_file() and mf.is_file()):
        continue
    b1, b2 = sf.read_bytes(), mf.read_bytes()
    assert len(b1) == len(b2), f"Size mismatch for {rel}"
    edits = [[i, x, y] for i, (x, y) in enumerate(zip(b1, b2)) if x != y]
    manifest[rel] = {
        "size": len(b1),
        "stock_sha256": hashlib.sha256(b1).hexdigest(),
        "patched_sha256": hashlib.sha256(b2).hexdigest(),
        "edits": edits,
    }
    print(f"  [vendor-patch] Exported {len(edits)}-byte binary patch for {rel}")

(out_vp / "binary-patches/patches.json").write_text(
    json.dumps(manifest, indent=2) + "\n", encoding="utf-8"
)
INNER_PY_VENDOR_EOF

  cat << 'INNER_BINPATCH_EOF' > "$A9_OUT/vendor-patch/binary-patches/patch_vendor_bins.py"
#!/usr/bin/env python3
import hashlib, json, sys
from pathlib import Path

if len(sys.argv) != 3:
    sys.exit("Usage: patch_vendor_bins.py <stock_vendor_dir> <output_vendor_dir>")

stock_dir = Path(sys.argv[1])
out_dir = Path(sys.argv[2])
manifest = json.loads((Path(__file__).resolve().parent / "patches.json").read_text(encoding="utf-8"))

for rel, spec in manifest.items():
    src = stock_dir / rel
    if not src.is_file():
        sys.exit(f"ERROR: Missing stock file {src}")
    data = bytearray(src.read_bytes())
    src_sha = hashlib.sha256(data).hexdigest()
    if src_sha == spec["patched_sha256"]:
        print(f"SKIP (already patched): {rel}")
        continue
    if src_sha != spec["stock_sha256"]:
        sys.exit(f"ERROR: SHA-256 mismatch on stock {rel} (got {src_sha}, expected {spec['stock_sha256']})")
    for offset, old_b, new_b in spec["edits"]:
        if data[offset] != old_b:
            sys.exit(f"ERROR: Unexpected byte at {rel}+0x{offset:x}")
        data[offset] = new_b
    dst_sha = hashlib.sha256(data).hexdigest()
    if dst_sha != spec["patched_sha256"]:
        sys.exit(f"ERROR: Post-patch SHA-256 mismatch on {rel}")
    dst = out_dir / rel
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_bytes(data)
    print(f"PATCHED ({len(spec['edits'])} bytes): {rel}")
INNER_BINPATCH_EOF
  chmod +x "$A9_OUT/vendor-patch/binary-patches/patch_vendor_bins.py"

  cat << 'INNER_APPLY_VENDOR_EOF' > "$A9_OUT/vendor-patch/apply-vendor-patch.sh"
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
INNER_APPLY_VENDOR_EOF
  chmod +x "$A9_OUT/vendor-patch/apply-vendor-patch.sh"
else
  cp -a "$SAVED_TEXT_PATCHES/." "$A9_OUT/vendor-patch/text-patches/"
fi

# 8. Automated host-path & credential leak check (ignoring DTB gpio-keys/home node)
echo "=== PRIVACY / HOST-PATH CHECK ==="
ws="$(cd "$BASE" && pwd)"
pattern="(^|[^[:alnum:]_-])(/home/|/Users/)[a-zA-Z0-9._-]+|${ws}|psk=|password="
if grep -rnE "$pattern" "$DEST" --exclude-dir=.git --exclude="sync_from_trees.sh" | grep -v "gpio-keys/home/debounce-interval"; then
  echo "WARNING: Found personal/host path matches above!" >&2
  exit 1
else
  echo "CLEAN: Zero personal paths or credentials found in $DEST"
fi

echo "Sync complete -> $DEST"
