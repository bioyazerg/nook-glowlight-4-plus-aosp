# NOOK GlowLight 4 Plus (`E70P74`) — Capacitive Home ("n") Button Architecture & Fix Notes

This document records the complete hardware, kernel, bootloader/DTB, init, keylayout, and Android framework architecture governing the capacitive bezel **Home ("n") button** (`KEY 102` / `KEY_HOME`) on the Barnes & Noble NOOK GlowLight 4 Plus (`E70P74` / `E70P74_android`, Allwinner `sun8iw15p1`), along with all configurable parameters, applied defaults, modified files, and verification/recovery procedures.

---

## 1. End-to-End Hardware & Software Signal Path

Unlike the four physical side page-turn switches, the front bezel **"n" button** is a **capacitive touch sensor** managed by a dedicated microcontroller before an interrupt ever reaches the Allwinner SoC:

```text
[Bezel Capacitive "n" Pad]
        │  (analog capacitance delta)
        ▼
[MSP430 Coprocessor @ I2C 2-0043]  (firmware v7508, twi2 / 0x05002800)
        │  (active-low pulse when touch >= sensitivity & delay criteria)
        ▼
[SoC Pin PL10 / gpio-362 / IRQ 34] (sunxi_pio_edge 10 Edge "Home", idle = in hi)
        │  (20 ms kernel software debounce timer in gpio_keys)
        ▼
[/dev/input/event3]                ("soc@03000000:gpio-keys", Linux EV_KEY 0x66 = 102)
        │  (Android EventHub device-name normalization: '@' / ':' / '-' -> '_')
        ▼
[soc_03000000_gpio_keys.kl]        (maps scan code 102 -> Android HOME / KEYCODE_HOME)
        │
        ▼
[PhoneWindowManager / HardwareKeyMapper.java]
        │  (SCAN_CENTER = 102: 35 ms release-glitch filter + 120 ms cooldown)
        ▼
[Android Framework Action / com.ereader.keys]
```

### Key Hardware Identifiers

| Subsystem | Identifier / Address | Notes |
| :--- | :--- | :--- |
| **Device / Board** | `E70P74` / `E70P74_android` | Allwinner `sun8iw15p1` (`soc@03000000`) |
| **Capacitive Controller** | `msp430` (`ntx,msp430`), fw `7508` | I2C bus 2 (`twi@0x05002800`), address `0x43` (`2-0043`), probe `gpio 231`, `irq 163` |
| **SoC Interrupt Line** | `PL10` (`gpio-362`), `IRQ 34` | `sunxi_pio_edge 10 Edge Home`, active-low (`flag 1`), idle state `in hi` |
| **Linux Input Node** | `/dev/input/event3` (`input3`) | Device name: `soc@03000000:gpio-keys` |
| **Linux Keycode** | `0x66` (`102` / `KEY_HOME`) | Mapped to Android `HOME` (`KEYCODE_HOME = 3`) |

### All `soc@03000000:gpio-keys` Buttons on `event3`

For reference, all five keys registered under `soc@03000000:gpio-keys` (`/dev/input/event3`):

| Button Name | SoC Pin | Linux GPIO | IRQ | Linux Keycode | KeyLayout Mapping |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Home ("n")** | `PL10` | `gpio-362` | `IRQ 34` | `0x66` (`102` / `KEY_HOME`) | `HOME` |
| **PageUp (Top-Left)** | `PL2` | `gpio-354` | `IRQ 26` | `0xc0` (`192` / `KEY_F22`) | Page turn |
| **LPageUp (Bottom-Left)** | `PL3` | `gpio-355` | `IRQ 27` | `0xbf` (`191` / `KEY_F21`) | Page turn |
| **LPageDown (Bottom-Right)** | `PL9` | `gpio-361` | `IRQ 33` | `0xc2` (`194` / `KEY_F24`) | Page turn |
| **PageDown (Top-Right)** | `PL11` | `gpio-363` | `IRQ 35` | `0xc1` (`193` / `KEY_F23`) | Page turn |

---

## 2. Root Causes of the Stock Button Failures

Three independent issues stacked together in the stock firmware:

1. **300 ms Kernel DTB `debounce-interval` (`0x12c`):**
   - In the active Device Tree inside the Allwinner `sunxi-package` (TOC1) at eMMC sector `32800`, `soc@03000000/gpio-keys/home` defined `debounce-interval = <300>`.
   - Linux's `gpio_keys` driver schedules a `mod_timer()` on **every** edge transition on `IRQ 34`. Any tap shorter than `300 ms`—or any hold with capacitive edge ripple—restarted the 300 ms timer on each edge and was dropped completely before `gpio_keys` ever sampled `PL10`.
2. **MSP430 Coprocessor Gating (`homepad_enable = 2`) & Hold Delay (`nkey_delay_count = 2`):**
   - At boot (`~2.91s`), the kernel driver calls `msp430_homepad_enable()` and calibrates the pad, but Nook's native JNI library (`libhomekey.so` -> `Java_ntx_power_PowerManagerEx_nativesetHomeKeyState`) subsequently writes `2` to `/sys/class/i2c-dev/i2c-2/device/2-0043/homepad_enable`, preventing the MSP430 from pulsing `PL10`.
   - Simultaneously, `nkey_delay_count` defaulted to `2`. Per `vendor/etc/init/hw/init.device.rc` (`# N-KEY debounce time ; 125ms for one scale`), `2 × 125 ms = 250 ms` of continuous contact was required inside the MSP430 before it would assert `PL10`, forcing hard, prolonged presses.
3. **KeyLayout Filename Mismatch & Framework Bounce Sensitivity:**
   - Stock `/system/usr/keylayout/` contained `soc_03000000_gpio-keys.kl` (hyphen), whereas Android `EventHub` converts `@`, `:`, and `-` in `soc@03000000:gpio-keys` to underscores (`soc_03000000_gpio_keys.kl`). Because no matching `.kl` file existed, Android fell back to `Generic.kl`, translating Linux `key 102` into `MOVE_HOME` instead of `HOME`.
   - Without framework-level release-glitch filtering and post-release cooldown on `SCAN_CENTER` (`102`), capacitive bounce on finger lift could trigger duplicate actions, and `HardwareKeyMapper.isDetectModeBypass()` could mis-handle `hw_key_detect_mode` when a non-keymapper window was focused.

---

## 3. Configurable Parameters & Applied Defaults

### Master Configuration Summary

| Layer | Parameter / Path | Stock Value | Applied Default | Valid Values / Scale | Behavior & Notes |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **MSP430 Sysfs** | `/sys/bus/i2c/devices/2-0043/homepad_enable` | `2` | **`1`** | `0` = off, `1` = enabled + recalibrate, `2` = gated by stock `libhomekey.so` | Must be `1` for MSP430 to pulse `PL10` (`IRQ 34`). Writing `1` triggers baseline recalibration. |
| **MSP430 Sysfs** | `/sys/bus/i2c/devices/2-0043/nkey_delay_count` | `2` (`250 ms`) | **`0`** (`0 ms`) | Integer `0..N` (`125 ms` per unit) | Hardware hold delay inside MSP430 prior to asserting `PL10`. `0` gives immediate capacitive response. |
| **MSP430 Sysfs** | `/sys/bus/i2c/devices/2-0043/homepad_sensitivity` | `300` (`0x03`) | **`300`** (`0x03`) | Integer (mapped to `wSensitivity` reg `0xA9`) | Capacitive actuation threshold. With `nkey_delay_count=0` and DTB `20 ms`, `300` gives crisp light-touch response. |
| **Kernel DTB** | `gpio-keys/home/debounce-interval` | `300` (`0x12c`) | **`20`** (`0x14`) | Milliseconds (`uint32` big-endian) | Linux `gpio_keys` edge-settling timer on `PL10`. `20 ms` absorbs electrical edge chatter without swallowing fast taps. |
| **Android KeyLayout** | `/system/usr/keylayout/soc_03000000_gpio_keys.kl` | Missing (`Generic.kl` fallback) | **`key 102 HOME`** | Standard Android `.kl` syntax | Exact filename required by `EventHub` for `soc@03000000:gpio-keys`. |
| **AOSP Framework** | `HardwareKeyMapper.CENTER_RELEASE_GLITCH_MS` | None | **`35`** (`35 ms`) | Milliseconds (`int`) | Delays `SCAN_CENTER` `ACTION_UP` by 35 ms; cancels the release if a bounce `ACTION_DOWN` arrives within that window. |
| **AOSP Framework** | `HardwareKeyMapper.CENTER_COOLDOWN_MS` | None | **`120`** (`120 ms`) | Milliseconds (`int`) | Suppresses duplicate `SCAN_CENTER` `ACTION_DOWN` edges for 120 ms after a press completes. |
| **AOSP Framework** | `HardwareKeyMapper.defaultShortAction(102)` | `ACTION_HOME` | **`ACTION_HOME`** | Overridable via `Settings.Global` (`hw_key_102_short`) | Default short-tap action (`KEYCODE_HOME`). |
| **AOSP Framework** | `HardwareKeyMapper.defaultLongAction(102)` | `ACTION_DISABLED` | **`ACTION_TOGGLE_FRONTLIGHT`** | Overridable via `Settings.Global` (`hw_key_102_long`) | Default long-press action (toggles frontlight; duration controlled by `hw_key_long_press_ms`). |

### Detailed Notes on MSP430 Sysfs Controls (`/sys/bus/i2c/devices/2-0043/`)

All three homepad controls live under `/sys/bus/i2c/devices/2-0043/` (canonical path `/sys/devices/platform/soc/twi2/i2c-2/2-0043/`):

1. **`homepad_enable`** (mode `0666` via `init.device.rc`):
   - Writing `1` enables the capacitive homepad and logs `msp430_homepad_enable(),re-calibrate home pad` in `dmesg`.
   - **Calibration rule:** Keep fingers off the front bezel whenever `1` is written to `homepad_enable` (including during boot), because the MSP430 samples the current capacitance as its zero-touch baseline.
   - Because stock Nook userspace (`libhomekey.so` -> `nativesetHomeKeyState`) can write `2` during boot, `init.device.rc` enforces `write .../homepad_enable 1` both during early `init` and on `property:sys.boot_completed=1`.
2. **`nkey_delay_count`** (mode `0666` via `init.device.rc`):
   - Controls how many `125 ms` ticks the MSP430 requires the pad to stay above threshold before asserting `PL10`.
   - `0` = `0 ms` (recommended default; relies on the `20 ms` kernel DTB debounce + `35 ms` framework glitch filter).
   - `1` = `125 ms` (if slightly heavier intentional hold is ever desired).
   - `2` = `250 ms` (stock default; feels sluggish and drops quick taps).
3. **`homepad_sensitivity`**:
   - Initializes to `300` (`Set wSensitivity 0x03 OK` in kernel probe log).
   - With `nkey_delay_count=0` and `debounce-interval=20`, `300` responds cleanly to light finger contact without phantom triggers.

---

## 4. Binary Layout & Patched Files in `/data/Firmwares/emperor`

### A. Bootloader / Device Tree (`sunxi-package` TOC1)

The active Device Tree is **not** inside `boot.img`; it is embedded as `Item[4]` (`name=dtb`, size `86,221` bytes) inside the unsigned Allwinner `sunxi-package` (TOC1) container (`valid_len = 0xfc000` / `1,032,192` bytes / `2016` sectors):

- **Raw eMMC Location:** `/dev/block/mmcblk0` starting at **sector `32800`** (byte `0x01004000`).
- **DTB Blob Location:** `sunxi-package + 0x0df400` (raw eMMC byte `0x010e3400`, sector `34586`).
- **`debounce-interval` Property Offset:**
  - Inside DTB: `+0x0e4f0`
  - Inside `sunxi-package` / `update/u-boot.fex`: **`+0x0ed8f0`** (`973,040`)
  - Raw eMMC byte: `0x010f18f0`
  - Value changed: `0x0000012c` (`300 ms`) -> **`0x00000014` (`20 ms`)**
- **TOC1 Checksum (`add_sum` at `sunxi-package + 0x14`, little-endian `uint32`):**
  - Allwinner's bootloader verifies `add_sum` across `valid_len` (`0xfc000`) by summing all `uint32` words with offset `0x14` temporarily set to `0x5F0A6C39`.
  - Patched `update/u-boot.fex` `add_sum`: `0xb13a73b8` -> `0xb13a72a0`.
  - Patched live eMMC sector `32800` `add_sum`: `0x12278fb4` -> `0x12278e9c`.

### B. Modified Files & Backups

| Component | Patched File(s) | Stock Backup |
| :--- | :--- | :--- |
| **Live eMMC TOC1 / DTB** | `/dev/block/mmcblk0` sectors `32800..34815` (`count=2016`) | `backups/emmc_toc1_sector32800.stock.bak` |
| **Firmware Image TOC1** | `update/u-boot.fex` | `backups/u-boot.fex.stock.bak` |
| **SuperR Kitchen KeyLayout** | `SuperRs-Kitchen_Linux-64_v1.2.1.5/superr_mod-gl4p/system/usr/keylayout/soc_03000000_gpio_keys.kl` | *(new file, mode `0644`)* |
| **SuperR Kitchen Metadata** | `SuperRs-Kitchen_Linux-64_v1.2.1.5/superr_mod-gl4p/00_project_files/fs_config-system`<br>`SuperRs-Kitchen_Linux-64_v1.2.1.5/superr_mod-gl4p/00_project_files/file_contexts3-system` | `backups/superr_mod-gl4p/fs_config-system.bak`<br>`backups/superr_mod-gl4p/file_contexts3-system.bak` |
| **SuperR Kitchen Init** | `SuperRs-Kitchen_Linux-64_v1.2.1.5/superr_mod-gl4p/vendor/etc/init/hw/init.device.rc` | `backups/superr_mod-gl4p/init.device.rc.bak` |
| **AOSP 8.1 Source Tree** | `aosp_8.1/device/barnesandnoble/E70P74_android/keylayout/soc_03000000_gpio_keys.kl`<br>`aosp_8.1/device/barnesandnoble/E70P74_android/device.mk`<br>`aosp_8.1/device/barnesandnoble/E70P74_android/init.device.rc`<br>`aosp_8.1/frameworks/base/services/core/java/com/android/server/policy/HardwareKeyMapper.java` | Git working tree (`aosp_8.1/`) |
| **AOSP 9 Source Tree** | `aosp_9/device/barnesandnoble/E70P74_android/keylayout/soc_03000000_gpio_keys.kl`<br>`aosp_9/device/barnesandnoble/E70P74_android/device.mk`<br>`aosp_9/device/barnesandnoble/E70P74_android/init.device.rc`<br>`aosp_9/frameworks/base/services/core/java/com/android/server/policy/HardwareKeyMapper.java` | Git working tree (`aosp_9/`) |

> **Important Note When Flashing ROMs Built From `superr_mod-gl4p`:**
> `superr_mod-gl4p` packs `system.img` and `vendor.img` (`permtype=set_metadata`, Android 8.1.0 SDK 27). Always preserve the patched `update/u-boot.fex` (or keep eMMC sector `32800` intact) when flashing, because the `20 ms` kernel DTB `debounce-interval` lives in `u-boot.fex` / sector `32800` rather than `system.img` or `boot.img`.

---

## 5. Verification, Live Tuning & Recovery Commands

### Verify Live Device State

```sh
# 1. Confirm live kernel DTB debounce-interval is 20 ms (prints 14000000 = 0x14 little-endian)
adb shell 'od -An -tx4 /sys/firmware/devicetree/base/soc@03000000/gpio-keys/home/debounce-interval'

# 2. Confirm MSP430 homepad parameters (expect enable=1, delay=0, sensitivity=300)
adb shell 'head -n 1 /sys/bus/i2c/devices/2-0043/homepad_enable /sys/bus/i2c/devices/2-0043/nkey_delay_count /sys/bus/i2c/devices/2-0043/homepad_sensitivity'

# 3. Capture live KEY_HOME events on /dev/input/event3 (5-second line-buffered PTY capture)
adb shell -t 'timeout -s INT 5 getevent -lt /dev/input/event3'

# 4. Check IRQ 34 (Home) counter increments on tap
adb shell 'grep "Home" /proc/interrupts'
```

### Live Recalibration or Sensitivity Tuning (No Reboot Required)

```sh
# Force MSP430 baseline recalibration (keep fingers away from bezel while running)
adb shell 'su 0 sh -c "echo 1 > /sys/bus/i2c/devices/2-0043/homepad_enable"'

# Adjust MSP430 internal delay (0 = 0 ms [default], 1 = 125 ms, 2 = 250 ms)
adb shell 'su 0 sh -c "echo 0 > /sys/bus/i2c/devices/2-0043/nkey_delay_count"'
```

### Emergency Rollback of eMMC Sector `32800` (Stock DTB)

Android's toybox `dd` does **not** support `conv=fsync`; use standard `dd` followed by `sync`:

```sh
adb push /data/Firmwares/emperor/backups/emmc_toc1_sector32800.stock.bak /data/local/tmp/toc1_stock.bin
adb shell "su 0 dd if=/data/local/tmp/toc1_stock.bin of=/dev/block/mmcblk0 bs=512 seek=32800 count=2016 && su 0 sync && rm -f /data/local/tmp/toc1_stock.bin"
```
