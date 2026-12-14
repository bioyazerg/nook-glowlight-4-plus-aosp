# NOOK GlowLight 4 Plus (`E70P74`) — AOSP 8.1 & 9 Device Trees

Device trees, framework/system patches, vendor deltas, and bootloader resources for building AOSP 8.1 (Oreo) and AOSP 9 (Pie) on the **Barnes & Noble NOOK Glowlight 4 Plus (`E70P74` / `E70P74_android`)**.

## Hardware Overview

| Component | Specification |
| :--- | :--- |
| **Model** | Barnes & Noble NOOK GlowLight 4 Plus (`E70P74`) |
| **SoC / Architecture** | Allwinner `sun8iw15p1` (B300), ARMv7 (`armeabi-v7a`) |
| **Display** | 7.8" E-Ink Carta (`disp.ko` vendor kernel module) |
| **Bootloader** | Allwinner `TOC1` (`u-boot.fex` at eMMC sector `32800`) |

## Repository Structure

```text
.
├── aosp_8.1/
│   ├── device/barnesandnoble/E70P74_android/   # Oreo device tree, kernel, prebuilts
│   └── patches/                              # 6 AOSP 8.1 source patches
├── aosp_9/
│   ├── device/barnesandnoble/E70P74_android/   # Pie device tree, kernel, disp.ko, vendor-patch
│   └── patches/                              # 15 AOSP 9 source patches
├── bootloader/                               # Patched u-boot.fex (20 ms debounce) & SHA256SUMS
├── docs/
│   ├── NOTES_NOOKBUTTON.md                   # Hardware button & debounce architecture notes
│   └── PATCHES.md                            # Detailed breakdown of all AOSP source patches
└── sync_from_trees.sh                        # Exports device trees and git diffs from local AOSP trees
```

## Documentation

* **[AOSP Patch Reference (`docs/PATCHES.md`)](docs/PATCHES.md)** — Detailed explanation of what each of the 6 `aosp_8.1` patches and 15 `aosp_9` patches modifies and fixes.
* **[NOOK Hardware Button Notes (`docs/NOTES_NOOKBUTTON.md`)](docs/NOTES_NOOKBUTTON.md)** — Capacitive `SCAN_CENTER` (`102`) glitch filtering, cooldown timing, and `HardwareKeyMapper` details.

## Key Customizations

* **E-Ink Browser (`EinkBro`):** Replaces the unmaintained AOSP `Browser2` test shell with `EinkBro` v16.7.1 (`armeabi-v7a`, ~3.8 MB) paired with system `webview`, `DownloadProvider`, and `DocumentsUI` for hardware page-turn navigation and reliable file downloads.
* **Hardware Key & Capacitive Button Handling:** Framework-level debounce and key-mapping support in `frameworks/base`, complemented by a 20 ms `debounce-interval` patch in `u-boot.fex`.
* **E-Ink Display & Vendor Delta:** Includes prebuilt kernel (`kernel`), patched E-Ink display driver (`disp.ko.patched`), and proprietary vendor blobs (`vendor-patch/`).

## Applying Patches & Building

Set `AOSP_DIR` to your AOSP source root, `REPO_DIR` to your local clone of this repository, and `VER` to either `aosp_8.1` or `aosp_9`:

```sh
export AOSP_DIR=/path/to/aosp
export REPO_DIR=/path/to/nook-glowlight-4-plus-aosp
export VER=aosp_9   # or aosp_8.1
```

### 1. Copy the Device Tree

```sh
mkdir -p "$AOSP_DIR/device/barnesandnoble"
cp -r "$REPO_DIR/$VER/device/barnesandnoble/E70P74_android" "$AOSP_DIR/device/barnesandnoble/"
```

### 2. Apply All Sub-Repository Patches

Each filename in `$VER/patches/` encodes its target AOSP sub-repository by replacing `/` with `__` (for example, `frameworks__opt__net__wifi.patch` targets `frameworks/opt/net/wifi`). Run a dry-run check first, then apply all patches:

```sh
# 1. Dry-run verification across all target repositories
for p in "$REPO_DIR/$VER/patches/"*.patch; do
  rel="$(basename "$p" .patch | sed 's/__/\//g')"
  git -C "$AOSP_DIR/$rel" apply --check "$p" || exit 1
done

# 2. Apply all patches
for p in "$REPO_DIR/$VER/patches/"*.patch; do
  rel="$(basename "$p" .patch | sed 's/__/\//g')"
  echo "Applying $(basename "$p") -> $rel"
  git -C "$AOSP_DIR/$rel" apply "$p"
done
```

*(If a sub-repository is not initialized as a Git repo, use `patch -d "$AOSP_DIR/$rel" -p1 --dry-run < "$p"` and `patch -d "$AOSP_DIR/$rel" -p1 < "$p"`.)*

### 3. Cherry-Picking a Single File from a Patch

To port a single file change (for example, `HardwareKeyMapper.java` from `frameworks__base.patch`) into another branch or ROM without applying the entire multi-file patch, filter with `git apply --include`:

```sh
cd "$AOSP_DIR/frameworks/base"

# Preview which files exist inside the patch
git apply --stat "$REPO_DIR/$VER/patches/frameworks__base.patch"

# Test and apply only HardwareKeyMapper.java
git apply --check --include="services/core/java/com/android/server/policy/HardwareKeyMapper.java" \
  "$REPO_DIR/$VER/patches/frameworks__base.patch"
git apply --include="services/core/java/com/android/server/policy/HardwareKeyMapper.java" \
  "$REPO_DIR/$VER/patches/frameworks__base.patch"
```

To pick individual hunks interactively from a file, add `-i` (`git apply -i --include=...`).

### 4. Build AOSP

```sh
cd "$AOSP_DIR"
source build/envsetup.sh
lunch aosp_E70P74_android-userdebug
make -j$(nproc)
```
### 5. Acknowledgements
Big thank you to:
[@plateaukao](https://github.com/plateaukao/einkbro) for developing EInkBro, and [@thisIsTheFox](https://github.com/thisIsTheFoxe/SimpleKeyboard) for SimpleKeyboard, included both as more adequate default apps as prebuilts.
