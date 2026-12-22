# Nook GlowLight Plus 7.8" (E70P74 / Virgo) — AOSP 9 HWC & Input Notes

## Current Stable Binary: `hwcomposer.virgo.rc6.so`
- **Base binary:** Stock `hwcomposer.virgo.so` (106,240 bytes, `elf32-littlearm`, SHA-256 `b5d4ccaf3b2c54b1c277bfe42057e31d6f3ff4e3a5e1c833986d8a9d3f20587a`)
- **Patched SHA-256 (`rc6`):** `99d4e0e397cd2be7d8e07cda6f36b7b27fc783f6006ac3d0ee73417ecb6bfb81`
- **Target path:** `/vendor/lib/hw/hwcomposer.virgo.so` (`0644`, `root:root`, `u:object_r:vendor_file:s0`)
- **Behavior:**
  - **1–3 layers (apps, keyboard, web browser, `SurfaceView`):** Partial dirty-rectangle `[rect mode]` using serialized 16-level partial `GL16_MODE` (`0x80420` -> `0x280420`, partial waveform table `0x001acf60`), forcing `Device` composition for `SurfaceView` layers carrying `INVALID_REGION` damage sentinels while preventing EDMA `-16` (`-EBUSY`) pipeline collisions and edge ghosting without full-screen flashing.
  - **4+ layers (`Launcher3` 5-layer stack, dialogs, window transitions):** Full-screen `[normal mode]` using ghost-clearing `GC16_MODE` (`0x04`).

### Active Binary Patches (`stock` -> `rc6`)
| Offset | Original Bytes | Patched Bytes | Effect |
| :--- | :--- | :--- | :--- |
| `0x7f8a` | `012100bf` | `c0f30051` | Handles `INVALID_REGION` damage sentinels so `SurfaceView` layers stay on `Device` composition instead of falling back to `Client`. |
| `0x882c` | `dcf8001041b9dcf8040028b9dcf8080010b9dcf80c00d0b1` | `9ce80f0008431043184305d109f1300cd9f830104ff00108` | Handles `INVALID_REGION` damage sentinels so `SurfaceView` layers stay on `Device` composition instead of falling back to `Client`. |
| `0xda54` | `002b00f0128249681701036810f80c4c` | `10f80c4c03680ad34968170100bf00bf` | Skips `0xde7e` `__android_log_assert` when a layer has `numRects == 0` during pre-scan. |
| `0xdb24` | `9af82010` (`ldrb.w r1, [sl, #32]`) | `4ff00101` (`mov.w r1, #1`) | Enables `[rect mode]` (`rectangleEnabled = 1`) for 1–3 layer `Device`-composed scenes. |
| `0xdb6a` | `07d0` (`beq.n 0xdb7c`) | `00bf` (`nop`) | Prevents incoming `0x84` (`GU16_MODE`) from bypassing `0xdb72`. |
| `0xdb72` | `8421` (`movne r1, #0x84`) | `0421` (`movne r1, #0x04`) | Forces `[normal mode]` commits to ghost-clearing `GC16_MODE` (`0x04`). |
| `0xdcea` | `d4` | `c4` | Handles `INVALID_REGION` damage sentinels so `SurfaceView` layers stay on `Device` composition instead of falling back to `Client`. |
| `0xdd1c` | `14f80f1c002940f0a780` | `4ff4002900bf00bf00bf` | Loads pipeline-serialization flag `0x80000` into `r9` (`mov.w r9, #0x80000`) and bypasses the per-layer `[rect mode]` gate. |
| `0xdd30` | `54f8589c` (`ldr.w r9, [r4, #-88]`) | `49f02009` (`orr.w r9, r9, #0x20`) | Combines `0x80000` with `0x20` (`GL16_MODE`), yielding `0x80420` after `0xdd6c` (`orr.w r3, r9, #0x400`). |

*(Note: `0xde4e` remains at stock bytes `4ff0000b4ff000090026` so bit `0x400` is preserved and real dirty rectangles are passed to `disp.ko`.)*

## Key Operational Rules
- **Keep stock `assignLayersToPipe` (`0xb060`–`0xb44c`) untouched:** Required so 5-layer `Launcher3` scenes fall back to `Client` without pipe-exhaustion loops.
- **Treble HWC restart order:** Always run `adb shell stop` -> `stop hwcomposer-2-1` -> `start hwcomposer-2-1` -> `adb shell start` (and confirm `/proc/$(pidof android.hardware.graphics.composer@2.1-service)/maps` does not show `(deleted)`).
- **Physical buttons (`soc@03000000:gpio-keys`):** Mapped via `/system/usr/keylayout/soc_03000000_gpio_keys.kl` (`102=HOME`, `191`–`194` page-turn keys) and `HardwareKeyMapper.java` / `com.ereader.keys`.

## Kernel Waveform Override (`disp.ko` via `init.E70P74_android.rc`)
- **Target path:** `/system/etc/init/init.E70P74_android.rc` (`0644`, `root:root`, `u:object_r:system_file:s0`)
- **Boot properties (`on post-fs-data`, runs after `late-fs` `wait_mode 1` and before boot animation to avoid a ~15 s `boot_completed` drain stall):**
  - `write /sys/class/disp/disp/waveform/wait_mode 0` (disables synchronous blocking in `disp.ko`)
  - `write /sys/class/disp/disp/waveform/soft_calc_region 0` (disables CPU pixel-diff region calculation stall)
  - `write /sys/class/disp/disp/waveform/force_region_update 0` (pass-through to `hwcomposer.virgo.rc6.so`)
  - `write /sys/class/disp/disp/waveform/force_update_mode 0` (restores native HWC selection: `GL16` (`0x280420`) for 1–3 layers and ghost-clearing `GC16` for 4+ layers; never force `408`/`GC4` as it is absent from `ED078KHAU2` `.awf` and wedges `disp.ko`)
  - `write /sys/class/disp/disp/waveform/edma_hrtimer 6`
- **Framework cursor patch (`Editor.java`):** Disables the 500 ms cursor blink timer (`shouldBlink() -> false`, `shouldRenderCursor() -> true`) so idle text fields do not saturate the E-Ink queue with ~413 ms `GL16` refreshes.
