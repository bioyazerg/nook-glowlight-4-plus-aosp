#!/usr/bin/env bash
set -euo pipefail

BASE="/data/Firmwares/emperor"
DEST="$(cd "$(dirname "$0")" && pwd)"

mkdir -p "$DEST/docs" "$DEST/bootloader"
[ -f "$BASE/NOTES_NOOKBUTTON.md" ] && cp "$BASE/NOTES_NOOKBUTTON.md" "$DEST/docs/"
[ -f "$BASE/aosp_9/NOTES_HWCOMPOSER.md" ] && cp "$BASE/aosp_9/NOTES_HWCOMPOSER.md" "$DEST/docs/"
[ -f "$BASE/aosp_9/NOTES.md" ] && cp "$BASE/aosp_9/NOTES.md" "$DEST/docs/NOTES_AOSP9.md"
[ -f "$BASE/aosp_8.1/NOTES.md" ] && cp "$BASE/aosp_8.1/NOTES.md" "$DEST/docs/NOTES_AOSP8.1.md"

export_tree() {
  local ver="$1"
  local src_tree="$BASE/$ver"
  local out_tree="$DEST/$ver"
  [ -d "$src_tree" ] || return 0

  rm -rf "$out_tree/device" "$out_tree/patches"
  mkdir -p "$out_tree/device/barnesandnoble" "$out_tree/patches"

  # Copy device tree (stripping any nested .git metadata)
  rsync -a --exclude='.git' --exclude='*.bak' \
    "$src_tree/device/barnesandnoble/E70P74_android/" \
    "$out_tree/device/barnesandnoble/E70P74_android/"

  # Export git patches for all modified source sub-repos (skipping prebuilts/)
  python3 - "$src_tree" "$out_tree/patches" <<'PY'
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
        st = subprocess.check_output(["git", "-C", str(repo), "status", "--porcelain"], text=True).strip()
        if not st:
            continue
        rel = str(repo.relative_to(root))
        # Stage intent-to-add for new files (e.g. HardwareKeyMapper.java, EinkDisplaySettings.java) so git diff includes them
        subprocess.run(["git", "-C", str(repo), "add", "-N", "."], check=True)
        diff = subprocess.check_output(["git", "-C", str(repo), "diff"], text=True)
        if diff.strip():
            patch_name = rel.replace("/", "__") + ".patch"
            (patches_dir / patch_name).write_text(diff, encoding="utf-8")
            print(f"  [{root.name}] Exported {patch_name}")
PY
}

export_tree "aosp_8.1"
export_tree "aosp_9"

if [ -d "$BASE/aosp_9/vendor-patch" ]; then
  rm -rf "$DEST/aosp_9/vendor-patch"
  cp -a "$BASE/aosp_9/vendor-patch" "$DEST/aosp_9/vendor-patch"
fi

echo "Sync complete -> $DEST"
