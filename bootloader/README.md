# Bootloader (`u-boot.fex`)

Patched Allwinner `sun8iw15p1` (B300) `TOC1` bootloader image for the **Barnes & Noble NOOK GlowLight 4 Plus (`E70P74`)**.

## What Was Changed

* **Hardware Button Debounce (`debounce-interval = <20>`):** Increases the `gpio-keys` debounce window in the embedded device tree from the 5 ms default to 20 ms to eliminate duplicate page-turn and button bounce events during boot and early kernel init.
* **Valid Allwinner `TOC1` Checksum:** Recomputed the 32-bit additive header checksum (`add_sum = 0xfa268fb4`) across the exact `valid_len` payload (`1,032,192` bytes / `2,016` sectors).

## Binary Details & Checksums

| Property | Value |
| :--- | :--- |
| **File** | `u-boot.fex` |
| **Size** | `1,032,192` bytes (`2,016` x 512-byte sectors) |
| **eMMC Target** | `/dev/block/mmcblk0` at sector `32800` (`16,400 KiB` offset) |
| **Patched SHA-256** | `c249eb75df2ad0b41a4a9f9dd25207def9dfc7a9066193c5473df972187e9364` |
| **Stock SHA-256 (`update.zip`)** | `631a4322709af02388efcffdffc7513ac9203240beaa2e357f2d10f7f325451a` |

Verify integrity locally before flashing:

```sh
sha256sum -c SHA256SUMS
```

## Safe Flashing Instructions (ADB / TWRP)

> **WARNING: Bootloader Raw Sector Write Safety**
>
> Always verify that `u-boot.fex` is exactly **1,032,192 bytes** (`SHA-256: c249eb75df2ad0b41a4a9f9dd25207def9dfc7a9066193c5473df972187e9364`) and that `dd` targets `/dev/block/mmcblk0` with `bs=512 seek=32800`. Writing to a wrong offset or flashing a truncated file will prevent the device from booting.

1. Push the verified binary to the device and back up the current bootloader:
   ```sh
   sha256sum -c SHA256SUMS
   adb push u-boot.fex /tmp/u-boot.fex
   adb shell "dd if=/dev/block/mmcblk0 of=/tmp/u-boot.backup.fex bs=512 skip=32800 count=2016"
   adb pull /tmp/u-boot.backup.fex ./u-boot.backup.fex
   ```
2. Write the patched bootloader to eMMC sector 32800 and verify the read-back hash:
   ```sh
   adb shell "dd if=/tmp/u-boot.fex of=/dev/block/mmcblk0 bs=512 seek=32800 conv=fsync"
   adb shell "dd if=/dev/block/mmcblk0 bs=512 skip=32800 count=2016 | sha256sum"
   ```
3. Confirm the printed hash matches `c249eb75df2ad0b41a4a9f9dd25207def9dfc7a9066193c5473df972187e9364` before rebooting.
