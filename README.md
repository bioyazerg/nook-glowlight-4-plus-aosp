# NOOK GlowLight 4 Plus (`E70P74`) — AOSP 8.1 & 9 Device Trees

Device trees, framework/system patches, vendor deltas, and bootloader resources for building AOSP 8.1 (Oreo) and AOSP 9 (Pie) on the **Barnes & Noble NOOK GlowLight 4 Plus (`E70P74` / `E70P74_android`)**.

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

1. Copy `device/barnesandnoble/E70P74_android` from `aosp_8.1/` or `aosp_9/` into your matching AOSP source tree.
2. Apply each `.patch` file in `patches/` to its corresponding AOSP sub-repository (e.g., `frameworks__base.patch` -> `frameworks/base`).
3. Initialize the build environment and compile:
   ```sh
   source build/envsetup.sh
   lunch aosp_E70P74_android-userdebug
   make -j$(nproc)
   ```
