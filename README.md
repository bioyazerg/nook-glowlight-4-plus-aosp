# NOOK GlowLight 4 Plus (`E70P74`) — AOSP 8.1 & 9 Device Trees

Device trees, framework/system patches, vendor deltas, and bootloader resources for building AOSP 8.1 (Oreo) and AOSP 9 (Pie) on the **Barnes & Noble NOOK Glowlight 4 Plus (`E70P74` / `E70P74_android`)**.

---

## Screenshots

<table>
  <tr>
    <td align="center" width="240">
      <a href="https://github.com/bioyazerg/nook-glowlight-4-plus-aosp/blob/main/docs/screenshots/01-launcher.png">
        <img src="https://raw.githubusercontent.com/bioyazerg/nook-glowlight-4-plus-aosp/main/docs/screenshots/01-launcher.png" width="210" alt="01 Launcher">
      </a><br>
      <sub><b>01 Launcher</b></sub>
    </td>
    <td align="center" width="240">
      <a href="https://github.com/bioyazerg/nook-glowlight-4-plus-aosp/blob/main/docs/screenshots/02-koreader.png">
        <img src="https://raw.githubusercontent.com/bioyazerg/nook-glowlight-4-plus-aosp/main/docs/screenshots/02-koreader.png" width="210" alt="02 Koreader">
      </a><br>
      <sub><b>02 Koreader</b></sub>
    </td>
    <td align="center" width="240">
      <a href="https://github.com/bioyazerg/nook-glowlight-4-plus-aosp/blob/main/docs/screenshots/03-phykeys.png">
        <img src="https://raw.githubusercontent.com/bioyazerg/nook-glowlight-4-plus-aosp/main/docs/screenshots/03-phykeys.png" width="210" alt="03 Phykeys">
      </a><br>
      <sub><b>03 Phykeys</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="240">
      <a href="https://github.com/bioyazerg/nook-glowlight-4-plus-aosp/blob/main/docs/screenshots/04-display.png">
        <img src="https://raw.githubusercontent.com/bioyazerg/nook-glowlight-4-plus-aosp/main/docs/screenshots/04-display.png" width="210" alt="04 Display">
      </a><br>
      <sub><b>04 Display</b></sub>
    </td>
    <td align="center" width="240">
      <a href="https://github.com/bioyazerg/nook-glowlight-4-plus-aosp/blob/main/docs/screenshots/05-about.png">
        <img src="https://raw.githubusercontent.com/bioyazerg/nook-glowlight-4-plus-aosp/main/docs/screenshots/05-about.png" width="210" alt="05 About">
      </a><br>
      <sub><b>05 About</b></sub>
    </td>
    <td align="center" width="240">
      <a href="https://github.com/bioyazerg/nook-glowlight-4-plus-aosp/blob/main/docs/screenshots/06-recents.png">
        <img src="https://raw.githubusercontent.com/bioyazerg/nook-glowlight-4-plus-aosp/main/docs/screenshots/06-recents.png" width="210" alt="06 Recents">
      </a><br>
      <sub><b>06 Recents</b></sub>
    </td>
  </tr>
  <tr>
    <td align="center" width="240">
      <a href="https://github.com/bioyazerg/nook-glowlight-4-plus-aosp/blob/main/docs/screenshots/07-notif.png">
        <img src="https://raw.githubusercontent.com/bioyazerg/nook-glowlight-4-plus-aosp/main/docs/screenshots/07-notif.png" width="210" alt="07 Notif">
      </a><br>
      <sub><b>07 Notif</b></sub>
    </td>
    <td width="240"></td>
    <td width="240"></td>
  </tr>
</table>
<sub>Click any screenshot to open it full-size in GitHub's image viewer.</sub>

---

## Pre-built Release & Flashing (`v1.0-pie`)

Download `boot.img`, `system.img`, `vendor.img`, and `SHA256SUMS.txt` from the **[`v1.0-pie` GitHub Release](https://github.com/bioyazerg/nook-glowlight-4-plus-aosp/releases/tag/v1.0-pie)**:
- E-Ink dirty-region and waveform rendering fixes (`disp.ko` and `hwcomposer.virgo.so`)
- Android 9 Treble/HIDL compatibility (`audio@2.0`, `audio.effect@2.0`, `keymaster@3.0`, `media.omx@1.0`, `wifi.supplicant@1.1`)
- RTL8723DS Wi-Fi power-saving parameters and Deep Doze support
- Hardware page-turn button mapping (`HardwareKeyMapper`) and `"n"` capacitive Home button wakeup

### Option A: Flashing via `fastboot` (Recommended)
`system.img` and `vendor.img` are packaged as **Android sparse images**; `boot.img` is a raw Android boot image:
```bash
fastboot flash boot boot.img
fastboot flash system system.img
fastboot flash vendor vendor.img
# First-time install from stock Barnes & Noble Oreo (formats /data as f2fs):
fastboot -w
fastboot reboot
```

### Option B: Flashing via TWRP Recovery
Compatible with [TWRP for `E70P74_android`](https://github.com/bioyazerg/android_device_barnesandnoble_E70P74_android), which exposes **Boot**, **System Image**, and **Vendor Image** (`flashimg=1`) in `recovery.fstab`.

> **Warning:** `system.img` and `vendor.img` are **Android sparse images**. Flash them through TWRP's **Install Image** menu or unpack them with `simg2img`—never write sparse images directly to `/dev/block/by-name/*` with `dd`.

1. Boot into TWRP and copy `boot.img`, `system.img`, and `vendor.img` to internal storage (`/sdcard`, which maps to `/data/media` in TWRP) or a USB OTG drive.
2. **Flash images via TWRP GUI:**
   - Tap **Install → Install Image** (bottom-right button).
   - Select `boot.img` → choose **Boot** → swipe to flash.
   - Select `system.img` → choose **System Image** → swipe to flash.
   - Select `vendor.img` → choose **Vendor Image** → swipe to flash.
3. **Wipe partitions:**
   - **First-time install from stock Barnes & Noble Oreo:** Tap **Wipe → Format Data**, type `yes`, and confirm (formats `/dev/block/by-name/UDISK` with `mkfs.f2fs`; do this *after* Step 2 because it wipes `/sdcard`).
   - **Updating from a previous AOSP 9 build:** Tap **Wipe → Advanced Wipe**, check **Cache**, and swipe to wipe.
4. Tap **Reboot → System**.

#### TWRP ADB Shell Alternative (No `/sdcard` Copy Needed)
```bash
adb push boot.img system.img vendor.img /tmp/
adb shell "dd if=/tmp/boot.img of=/dev/block/by-name/boot bs=4M && \
           simg2img /tmp/system.img /dev/block/by-name/system && \
           simg2img /tmp/vendor.img /dev/block/by-name/vendor && sync"
```
Then format `/data` (if migrating from stock Oreo) or wipe **Cache** in TWRP and reboot to System.

### SHA-256 Checksums
```text
6a40fdf4b1b7cc779b50498117ac68cfd2196a8e8c1e2aeac3a02255737fc21c  boot.img
775bfa0fdd049a444bcc471fedf6995f6852ac1430d134fa1cbad84ffcb03e05  system.img
f9b5a046439d44a5ec576669d7e6276bd9d92d23ea433638c398cc80db8530e3  vendor.img
```

---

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
