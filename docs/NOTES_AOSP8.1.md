# AOSP 8.1 Port Notes — NOOK GlowLight 4 Plus (`E70P74` / `BNRV1300`)

**Workspace:** `/data/Firmwares/emperor`  
**AOSP Source Tree:** `/data/Firmwares/emperor/aosp_8.1`  
**Device Tree:** `device/barnesandnoble/E70P74_android`  
**Target Strategy:** Build AOSP 8.1 `boot.img` + `system.img` paired with the **untouched stock Project Treble `/vendor` partition** (`mmcblk0p6`) and **prebuilt stock kernel** (`zImage` + fused `dt.img`).  
**Current Milestone:** **Feature-Complete & E-Ink Polished** — GUI booted (`sys.boot_completed=1`), portrait orientation locked from frame 1, amber Night Light frontlight (`lm3630a_led/color`), between-page `mem` deep sleep with configurable idle delay, static zero-animation UI (flat touch highlights, zero overscroll bounce, `0.0` animator scale), barebones random-wallpaper lockscreen, 8-app Recents grid, zero-lag capacitive `n` button (`nkey_delay_count=0`), physical bezel button remapping, warning suppression, and advanced reboot menu implemented and verified via ADB.

---

## 1. Hardware & Stock Firmware Baseline

- **Product / Model:** `NOOK` / `BNRV1300` (`E70P74_android`)
- **SoC / Platform:** Allwinner B300 / `sun8iw15p1` (`TARGET_BOARD_PLATFORM := virgo`, `TARGET_BOOTLOADER_BOARD_NAME := exdroid`)
- **CPU Architecture:** 32-bit ARMv7-A NEON (`arm` / `armeabi-v7a` / `cortex-a7`)
- **Display Panel:** 1872×1404 E-Ink (native landscape framebuffer; rotated 90° to 1404×1872 portrait, `320` dpi, `16` Hz default refresh)
- **Stock Fingerprint:** `NOOK/E70P74_android/E70P74_android:8.1.0/b3b5739/8.1.7.120_user:user/release-keys`
- **Treble / API Levels:**
  - `PRODUCT_SHIPPING_API_LEVEL := 27` (Android 8.1.0, security patch `2018-07`)
  - `PRODUCT_FULL_TREBLE_OVERRIDE := true`
  - `PRODUCT_COMPATIBILITY_MATRIX_LEVEL_OVERRIDE := 26`
  - `/vendor/manifest.xml` sepolicy version: `27.0`
  - `/vendor/compatibility_matrix.xml` VNDK version: `0.0.0` (`ro.vndk.version` is unset on stock)

### Boot Image Parameters (`mkbootimg`)
- `BOARD_KERNEL_BASE := 0x40000000`
- `BOARD_KERNEL_OFFSET := 0x00008000`
- `BOARD_RAMDISK_OFFSET := 0x02000000`
- `BOARD_SECOND_OFFSET := 0x00f00000`
- `BOARD_TAGS_OFFSET := 0x00000100`
- `BOARD_KERNEL_PAGESIZE := 2048`
- `BOARD_KERNEL_CMDLINE := selinux=1 androidboot.selinux=permissive buildvariant=userdebug panic=5 printk.devkmsg=on`

### Kernel Modules & Hardware Peripherals
Loaded from `/vendor/modules`:
- **`disp.ko`:** Allwinner E-Ink display controller driver. Hardcodes lookups for:
  - `/system/default.bin` (required — 6,900,384 bytes / 6.6 MiB e-ink waveform binary)
  - `/system/vcom.bin` (optional fallback — absent on stock `/system`; VCOM calibration is read from hardware/EEPROM)
- **`mali.ko`:** ARM Mali GPU driver (depends on `disp`).
- **`wacom_i2c.ko`:** Wacom stylus and touch digitizer (verified working in AOSP UI).
- **`sunxi_keyboard.ko` + `gpio-keys`:** Physical buttons mapped to Linux scan/keycodes:
  - `Home` (`gpio 362`): `0x66` (`102`)
  - `PageUp` (`gpio 354`): `0xc0` (`192`)
  - `LPageUp` (`gpio 355`): `0xbf` (`191`)
  - `LPageDown` (`gpio 361`): `0xc2` (`194`)
  - `PageDown` (`gpio 363`): `0xc1` (`193`)
- **`8723ds.ko`:** Realtek RTL8723DS Wi-Fi & Bluetooth combo chip (`sdc1`, verified `svc wifi enable` -> `DeviceActiveState`).
- **Frontlight & PMIC:**
  - `lm3630a_led` / `lm3630a_leda` / `lm3630a_ledb` (`twi0` addr `0x36`, chip rev `0x02`, `gpio 352`) dual-channel warm/cold frontlight driver (`brightness`, `color`, `max_brightness`, `max_color`).
  - `mxc_msp430.0` (`/sys/class/backlight/mxc_msp430.0`, `brightness` `0..100`).
  - `bd71828` PMIC (`bd71828-pwrkey`, `bd71828-rtc`).
  - `on_charge` NTX red status LED (`/sys/class/leds/on_charge`).

---

## 2. eMMC Partition Table (`mmcblk0` — 29.1 GiB) & `fstab`

Total blocks: `30,560,256` (1 KiB blocks).

| Block Dev | `by-name` | Blocks | Size | Mount / Role | FS / Flags (`fstab.sun8iw15p1`) |
| :--- | :--- | ---: | ---: | :--- | :--- |
| `mmcblk0p1` | `UDISK` | 28,471,296 | ~27.15 GiB | `/data` | `f2fs` (`noatime,nosuid,nodev,discard`, `wait,check,formattable,encryptable=/dev/block/by-name/metadata,quota`) |
| `mmcblk0p2` | `bootloader` | 32,768 | 32 MiB | Bootloader | `emmc` |
| `mmcblk0p3` | `env` | 16,384 | 16 MiB | U-Boot env | `emmc` |
| `mmcblk0p4` | `boot` | 32,768 | 32 MiB | `/boot` | `emmc` (`33554432` bytes) |
| `mmcblk0p5` | `system` | 1,048,576 | 1.0 GiB | `/system` | `ext4` (`1073741824` bytes) |
| `mmcblk0p6` | `vendor` | 245,760 | 240 MiB | `/vendor` | `ext4` (stock, untouched) |
| `mmcblk0p7` | `misc` | 16,384 | 16 MiB | `/misc` + `klog` | `emmc` (offset `0`: BCB recovery flag; offset `4096`: `init` panic `klog`) |
| `mmcblk0p8` | `recovery` | 32,768 | 32 MiB | `/recovery` | `emmc` (TWRP installed) |
| `mmcblk0p9` | `cache` | 524,288 | 512 MiB | `/cache` | `ext4` (`536870912` bytes) |
| `mmcblk0p10` | `metadata` | 16,384 | 16 MiB | Crypto footer | `emmc` (referenced by `UDISK` `encryptable=`) |
| `mmcblk0p11` | `private` | 16,384 | 16 MiB | `/private` | Factory calibration / SN storage |
| `mmcblk0p12` | `frp` | 512 | 512 KiB | `/persistent` | `emmc` |
| `mmcblk0p13` | `empty` | 15,360 | 15 MiB | Reserved | — |
| `mmcblk0p14` | `dto` | 16,384 | 16 MiB | DT overlay | — |
| `mmcblk0p15` | `media_data` | 16,384 | 16 MiB | Media data | — |
| `zram0` | — | 916,036 | ~894 MiB | Swap | `zramsize=50%` |

---

## 3. Stock `/vendor` Treble HAL Inventory (`/vendor/manifest.xml`)

All hardware HALs remain on stock `/vendor` (`hwbinder` unless noted):
- `android.hardware.audio@2.0::IDevicesFactory/default`
- `android.hardware.audio.effect@2.0::IEffectsFactory/default`
- `android.hardware.bluetooth@1.0::IBluetoothHci/default`
- `android.hardware.camera.provider@2.4::ICameraProvider/legacy/0` *(stub/unused; device has no camera)*
- `android.hardware.cas@1.0::IMediaCasService/default`
- `android.hardware.configstore@1.0::ISurfaceFlingerConfigs/default`
- `android.hardware.drm@1.0::{ICryptoFactory,IDrmFactory}/{default,widevine}`
- `android.hardware.gatekeeper@1.0::IGatekeeper/default`
- `android.hardware.graphics.allocator@2.0::IAllocator/default`
- `android.hardware.graphics.composer@2.1::IComposer/default`
- `android.hardware.graphics.mapper@2.0::IMapper/default` (`arch="32+64"`, `passthrough`)
- `android.hardware.keymaster@3.0::IKeymasterDevice/default`
- `android.hardware.light@2.0::ILight/default`
- `android.hardware.media.omx@1.0::{IOmx,IOmxStore}/default`
- `android.hardware.memtrack@1.0::IMemtrack/default`
- `android.hardware.power@1.0::IPower/default`
- `android.hardware.radio@1.0::{IRadio,ISap}/slot1` & `android.hardware.radio.deprecated@1.0::IOemHook/slot1`
- `android.hardware.sensors@1.0::ISensors/default`
- `android.hardware.wifi@1.0::IWifi/default`
- `android.hardware.wifi.supplicant@1.0::ISupplicant/default`

---

## 4. Bring-Up Root Causes Identified & Fixes Applied

### 4.1 Stage-1 Mount Failure: Missing `/dev/block/by-name/*` Symlinks
- **Symptom:** Early boot panicked in Stage 1 `init` and rebooted to TWRP:
  ```text
  [libfs_mgr]__mount(source=/dev/block/by-name/vendor,target=/vendor,type=ext4)=-1: No such file or directory
  init: Failed to mount '/vendor': No such file or directory
  ```
- **Root Cause:** Standard AOSP 8.1 `DeviceHandler::GetBlockDeviceSymlinks()` only creates `/dev/block/platform/<soc>/<mmc>/by-name/<partition>`. Allwinner's device-tree `fstab` (`/proc/device-tree/firmware/android/fstab`), `/vendor/etc/fstab.sun8iw15p1`, and `/vendor/etc/init/hw/init.sun8iw15p1.rc` all reference `/dev/block/by-name/<partition>` directly.
- **Fix (`system/core/init/devices.cpp`):** Added direct `/dev/block/by-name/<partition>` symlink generation inside `DeviceHandler::GetBlockDeviceSymlinks()` (keeping `links[0]` as the platform path so `FirstStageMountVBootV2` remains unaffected):
  ```cpp
  links.emplace_back(link_path + "/by-name/" + partition_name_sanitized);
  links.emplace_back("/dev/block/by-name/" + partition_name_sanitized);
  ```

### 4.2 Post-Mortem `init` Panic Debugging via `/dev/block/by-name/misc`
- **Problem:** Without UART access, early `init` panics reboot straight into TWRP with no visible logs.
- **Fix (`system/core/init/util.cpp`):** Patched `panic()` to dump the kernel ring buffer (`klog`) to `/dev/block/by-name/misc` at byte offset `4096` (`bs=4096 skip=1`) prior to rebooting into recovery.
- **Retrieval Command (in TWRP or Android):**
  ```bash
  adb shell "dd if=/dev/block/by-name/misc bs=4096 skip=1 count=32 2>/dev/null | tr -d '\000'" | tail -n 100
  ```

### 4.3 Bionic Linker Namespace Isolation & Vendor HAL Dependencies (`ld.config.txt`)
- **Root Cause:** With `BOARD_VNDK_VERSION := current`, AOSP 8.1 generates a strict `ld.config.txt` with `[vendor] namespace.default.isolated = true`, preventing stock `/vendor` HALs (`sunxihwc_eink`, Audio, Bluetooth, Sensors — built against unversioned VNDK `0.0.0`) from linking against `/system/lib/*.so` (`libskia.so`, `libeffectsconfig.so`, etc.).
- **Fix:** Copied stock `/system/etc/ld.config.txt` into `device/barnesandnoble/E70P74_android/proprietary/ld.config.txt` (which sets `namespace.default.isolated = false` and permits cross-searching `/system/${LIB}` and `/vendor/${LIB}`) and installed it via `PRODUCT_COPY_FILES` in `device.mk`.

### 4.4 E-Ink Waveform & Device Node Permissions
- **Waveform (`system/default.bin`):** Pulled stock `/system/default.bin` (6.6 MiB) to `device/barnesandnoble/E70P74_android/proprietary/default.bin` and copied to `system/default.bin` in `device.mk`.
- **`ueventd` Permissions (`ueventd.sun8iw15p1.rc`):** Added `/dev/graphics/* 0777 root graphics` (from factory ramdisk `ueventd.rc`) alongside `/dev/disp`, `/dev/mali`, `/dev/ion`, `/dev/cedar_dev`, `/dev/sunxi_mem`, `/dev/g2d`, `/dev/tee0`, `/dev/teepriv0`, and `/dev/input/*`.

### 4.5 Zygote Crash: Missing `fonts.xml`, System Fonts & Hyphenation Data
- **Symptom:** Zygote aborted during `preloadClasses()` before `system_server` could start:
  ```text
  E Typeface: Error opening /system/etc/fonts.xml (No such file or directory)
  E Hyphenator: hyphenation patterns for /system/usr/hyphen-data/hyph-as.hyb not found or unreadable
  F OpenGLRenderer: Assertion failed: gDefaultTypeface == nullptr
  ```
- **Root Cause:** `aosp_E70P74_android.mk` inherited `product/core.mk` instead of `product/generic_no_telephony.mk`, omitting `fonts.xml`, Roboto/Noto fonts, hyphenation patterns, `SystemUI`, and `WebView`.
- **Fix (`device/barnesandnoble/E70P74_android/aosp_E70P74_android.mk`):** Changed base inheritance from `$(SRC_TARGET_DIR)/product/core.mk` to `$(SRC_TARGET_DIR)/product/generic_no_telephony.mk`.

### 4.6 `PackageManagerService` Crash: Stock `/data` Signature Mismatch (`UDISK` / `mmcblk0p1`)
- **Symptom:** `system_server` crashed in `PackageManagerService.grantSignaturePermission()` with `NullPointerException` on `mPlatformPackage.mSignatures` because `framework-res.apk` failed to scan (`Signature mismatch for shared user: SharedUserSetting{... android.uid.system/1000}`).
- **Root Cause:** Stock B&N `packages.xml` (signed with `release-keys`) remained on `/dev/block/by-name/UDISK` (`mmcblk0p1`). Earlier TWRP wipe attempts ran before TWRP finished mounting `UDISK` at `/data`, hitting TWRP's empty rootfs `/data`.
- **Fix:** Verified `/dev/block/mmcblk0p1` was mounted at `/data` and wiped all top-level `/data` entries except `/data/media`, allowing AOSP `PackageManagerService` to generate a clean package database signed with `test-keys`.

### 4.7 Base Display & Memory Tuning (`device.mk`)
- E-Ink / SurfaceFlinger properties:
  - `ro.sf.lcd_density=320`, `ro.sf.rotation=90`, `ro.sf.hwrotation=90`
  - `debug.sf.no_hw_vsync=1`, `debug.sf.nobootanimation=1`, `ro.config.avoid_gfx_accel=true`
  - Software navigation bar enabled (`qemu.hw.mainkeys=0`), RIL disabled (`ro.radio.noril=true`, `ro.radio.noradio=1`)
  - `ro.config.low_ram=false` in `PRODUCT_DEFAULT_PROPERTY_OVERRIDES` (avoids Android Go app restrictions while keeping `MALLOC_SVELTE := true` and tuned Dalvik/LMK limits).

---

## 5. Framework, E-Ink UI & Feature Customizations

### 5.1 Locked Portrait Orientation (`PhoneWindowManager`, `SettingsProvider`, `init.rc`)
- **Root Causes of Landscape Boot:**
  1. The panel framebuffer is physically `1872×1404` (landscape), and stock `/vendor/build.prop` sets `ro.sf.rotation=90` to achieve portrait (`Surface.ROTATION_90`). Vanilla AOSP 8.1 ignores `ro.sf.rotation`.
  2. Setting `config_supportAutoRotation=false` in `framework-res` caused `PhoneWindowManager.rotationForOrientationLw()` to bail out early (`preferredRotation = -1`) and ignore `USER_ROTATION_LOCKED` / `user_rotation`.
  3. Dirty-flashing `system.img` over an existing `/data` partition left `user_rotation=0` in `settings_system.xml` (and Android 8.1 `cmd settings` has no `delete` subcommand), causing `updateSettings()` to overwrite `mUserRotation` back to `0` during boot.
- **Fixes Applied:**
  - **`frameworks/base/services/core/java/com/android/server/policy/PhoneWindowManager.java`:**
    - Added `getDefaultHardwareRotation()` reading `ro.sf.rotation` (`90` -> `Surface.ROTATION_90`).
    - Initialized `mUserRotationMode = WindowManagerPolicy.USER_ROTATION_LOCKED` and `mUserRotation = getDefaultHardwareRotation()`.
    - Forced `mSupportAutoRotation = true` in `init()` so `USER_ROTATION_LOCKED` is always honored, and returned `mUserRotation` at the top of `rotationForOrientationLw()` when locked.
    - Updated `updateSettings()` so that when `defaultHardwareRot != Surface.ROTATION_0` and `Settings.System.USER_ROTATION` reads `Surface.ROTATION_0` (e.g., leftover from stock `/data`), it resolves to `defaultHardwareRot`.
  - **`frameworks/base/packages/SettingsProvider/src/com/android/providers/settings/DatabaseHelper.java` & Overlay:** Seeded `Settings.System.USER_ROTATION = 1` for fresh `/data` wipes and set `def_accelerometer_rotation=false` in `overlay/frameworks/base/packages/SettingsProvider/res/values/defaults.xml`.
  - **`device/barnesandnoble/E70P74_android/init.E70P74_android.rc`:** Added `on property:sys.boot_completed=1` actions to enforce `settings put system accelerometer_rotation 0` and `settings put system user_rotation 1`.

### 5.2 Static E-Ink UI Stripping & Flat Icon-Grid Recents
- **Shadows, Scrims & Task Snapshots:**
  - Disabled GPU elevation shadows in `ThreadedRenderer`, disabled translucent decor scrims (`config_enableTranslucentDecor=false` in `overlay/frameworks/base/core/res/res/values/config_eink.xml`), and disabled system task snapshots.
- **Instant Flat Touch Highlight (`RippleDrawable.java`):**
  - Short-circuited `tryRippleEnter()` and `tryRippleExit()` in `frameworks/base/graphics/java/android/graphics/drawable/RippleDrawable.java` and replaced circular `RippleForeground` geometry in `drawBackgroundAndRipples()` with an instant rectangular highlight (`canvas.drawRect`).
- **Disabled Curved Overscroll Bounce (`EdgeEffect.java`):**
  - Short-circuited `onPull()`, `onAbsorb()`, and `draw()` in `frameworks/base/core/java/android/widget/EdgeEffect.java` to immediately return `STATE_IDLE` / `false`, eliminating parabolic overscroll curves across all `RecyclerView` and `ListView` menus.
- **Zero Global Animator Scale (`ValueAnimator.java` & `SettingsProvider`):**
  - Defaulted `ValueAnimator.sDurationScale = 0.0f` in `frameworks/base/core/java/android/animation/ValueAnimator.java` so `Switch` toggles, dialogs, and layout transitions snap immediately without multi-frame animations.
  - Seeded `Settings.System.ANIMATOR_DURATION_SCALE` to `"0.0"` inside `DatabaseHelper.loadDefaultAnimationSettings()`, and declared `<add-resource type="string" name="def_enabled_input_methods" />` in `overlay/frameworks/base/packages/SettingsProvider/res/values/defaults.xml` alongside `0%` window/transition scales.
- **Flat Black-and-White Grid Recents (`GridTaskView.java`):**
  - Replaced heavy card thumbnails and gradients in `frameworks/base/packages/SystemUI/src/com/android/systemui/recents/views/grid/GridTaskView.java` with a high-contrast tile (`Color.WHITE` fill, 2px `Color.BLACK` border, `0f` elevation/translationZ, `mThumbnailView` hidden).
  - Because `TaskView` extends `FixedSizeFrameLayout` (which marks `onLayout()` as `final`), tile child layout (centered 64dp app icon, bold 15sp black single-line title, black dismiss button) is driven via `View.OnLayoutChangeListener` registered inside `onFinishInflate()`.

### 5.3 Physical Bezel/Page Button Remapping (`HardwareKeyMapper` + `HardwareKeys`)
- **Framework Hook (`HardwareKeyMapper.java` + `PhoneWindowManager.java`):** Intercepts hardware scan codes (`191` / `0xbf` Upper-Left Page, `194` / `0xc2` Lower-Left Page, `192` / `0xc0` Upper-Right Page, `193` / `0xc1` Lower-Right Page, `102` / `0x66` Home) with configurable short-press and long-press actions persisted across reboots.
- **Configuration App (`packages/apps/HardwareKeys`):** Built-in system settings app featuring sentence-case UI labels, short/long-press action selectors, and a live key-press tester that highlights the corresponding button card in real time.

### 5.4 Boot Warning Suppression & Advanced Reboot Menu
- **Build Mismatch Warning Suppression (`ActivityManagerService.java`):** Suppressed the AOSP "There's an internal problem with your device. Contact your manufacturer for details" dialog triggered when `system` (`test-keys`) and stock `vendor` (`release-keys`) build fingerprints differ.
- **Advanced Reboot (`config_eink.xml` + `GlobalActionsDialog.java`):**
  - Added `"power"` and `"restart"` to `config_globalActionsList`.
  - Patched `RestartAction.onPress()` in `frameworks/base/packages/SystemUI/src/com/android/systemui/globalactions/GlobalActionsDialog.java` to present a light high-contrast `AlertDialog` (`Theme_Material_Light_Dialog_Alert`, `TYPE_KEYGUARD_DIALOG`) offering **Reboot**, **Recovery**, and **Bootloader** via `PowerManager.reboot(reason)`.

### 5.5 Amber Frontlight via Night Light (`NightDisplayService` + `PowerManagerService`)
- **Hardware Path:** Dual-channel warm/cold frontlight controller (`lm3630a_led`) exposes `/sys/class/backlight/lm3630a_led/color` (`0` = pure cold white, `10` = pure warm amber). Stock `/vendor/lib/hw/lights.virgo.so` wires `LightsManager.LIGHT_ID_NOTIFICATIONS` to `lm3630a_led/color` and expects raw integer values (`0..10`) via `Light.setColor(int)` (rejecting `setBrightness(int)` ARGB values as `> max_color`).
- **Fixes Applied:**
  - Enabled `<bool name="config_nightDisplayAvailable">true</bool>` in `config_eink.xml`.
  - Added `setFrontlightBrightnessColor(int)` to `IPowerManager.aidl`, `PowerManager.java`, and `PowerManagerService.java` (forwarding `0..10` to `LIGHT_ID_NOTIFICATIONS` via `setColor()`).
  - Added `syncFrontlightWarmth()` in `NightDisplayService.java` to map Night Light color temperature (`minK..maxK`) onto `1..10` (or `0` when disabled) and persist `screen_brightness_color`.

### 5.6 Barebones Random-Wallpaper Lockscreen, 8-App Recents Cap, Zero-Lag `n` Button & Minimal Keyboard
- **Barebones Zero-Animation Lockscreen (`SystemUI`):**
  - `KeyguardStatusView.java`: Disabled `setEnableMarquee()` and set `mAlarmStatusView`, `mDateView`, `mOwnerInfo`, and `mBatteryDoze` to `View.GONE`.
  - `KeyguardBottomAreaView.java`: Set `mRightAffordanceView`, `mLeftAffordanceView`, `mIndicationArea`, and `mLockIcon` to `View.GONE`.
  - `ScrimController.java` & `KeyguardViewMediator.java`: Snapped `startScrimAnimation()` directly to target alpha (`ANIMATION_DURATION = 0`) and set `mHideAnimation.setDuration(0)`.
  - `NotificationPanelView.java`: Disabled clock/notification layout animations and `animateKeyguardStatusBarOut()`.
  - `StatusBarKeyguardViewManager.java`: Registered `KeyguardUpdateMonitorCallback.onFinishedGoingToSleep()` to run `rotateRandomLockWallpaper()` on a background thread (`LockWallpaperRotator`), randomly selecting an image from `/sdcard/Wallpapers` (`.png`/`.jpg`/`.jpeg`/`.webp`) or falling back to bundled drawables in `com.android.wallpaperpicker` (`WallpaperPicker` added to `PRODUCT_PACKAGES` in `device.mk`) and applying it to `WallpaperManager.FLAG_LOCK`.
- **8-App Recent Tasks Cap (`ActivityManager.java`):** Hardcoded `getMaxRecentTasksStatic()` to return `8` (`gMaxRecentTasks = 8`).
- **Zero-Lag Capacitive `n` Home Button (`init.E70P74_android.rc`):** Added `write /sys/bus/i2c/devices/2-0043/nkey_delay_count 0` under `on boot` to eliminate the stock capacitive debounce delay (~10 ms response).
- **Minimal E-Ink Keyboard (`SimpleKeyboard`):** Prebuilt APK (`device/barnesandnoble/E70P74_android/prebuilt/simplekeyboard/`) configured with `LOCAL_OVERRIDES_PACKAGES := LatinIME` (best used with White theme and keypress popups disabled).

### 5.7 Between-Page Deep Sleep (`PowerManagerService` + `Settings`)
- **Mechanism:** Enters kernel `mem` (`super_standby`) suspend while the display stays on during reading pauses, waking on `cyttsp5` touch interrupts (~0.8–1.3s resume latency; Wi-Fi disconnects during suspend and frontlight briefly cycles if brightness > 0).
- **Framework Overlay (`config_eink.xml`):** Enabled `<bool name="config_powerDecoupleAutoSuspendModeFromDisplay">true</bool>`.
- **`PowerManagerService.java`:**
  - Added `MSG_BETWEEN_PAGE_SUSPEND_CHECK` and `shouldAllowBetweenPageSuspendLocked()`.
  - **Idle Delay (`BETWEEN_PAGE_IDLE_DELAY_MS`):** Configurable in milliseconds (must remain **>= `4000L` (4s)** so the AllWinner `disp` EPD driver finishes its ~3.8s `XON` power-down sequence without `error -1` suspend aborts).
  - **Network Guard (`BETWEEN_PAGE_MAX_NET_BYTES_PER_SEC`):** Delays suspend while `TrafficStats` total Rx+Tx exceeds `2048L` (2 KB/s) so active downloads do not stall.
- **Settings UI (`Settings -> Display -> Between-page deep sleep`):**
  - Added `BetweenPageSuspendPreferenceController.java`, registered in `DisplaySettings.java`, and added entries in `display_settings.xml` / `strings.xml` backed by `Settings.System` key `between_page_suspend_mode`:
    - `0`: Off
    - `1` (default): Reading apps only (`WAKE_LOCK_STAY_AWAKE` / `FLAG_KEEP_SCREEN_ON`)
    - `2`: All apps (after idle threshold)

---

## 6. Device Tree & Modified Source Layout

### Device Tree (`device/barnesandnoble/E70P74_android/`)
```text
device/barnesandnoble/E70P74_android/
├── Android.mk
├── AndroidProducts.mk
├── BoardConfig.mk
├── aosp_E70P74_android.mk
├── device.mk                      # Includes HardwareKeys, SimpleKeyboard, WallpaperPicker
├── env.sh
├── init.E70P74_android.rc
├── kernel                         # Prebuilt stock zImage + fused dt.img (16.3 MB)
├── strip_neverallow.py            # Reconciles AOSP sepolicy with stock vendor 27.0 sepolicy
├── ueventd.sun8iw15p1.rc
├── vendorsetup.sh
├── overlay/
│   └── frameworks/base/
│       ├── core/res/res/values/
│       │   └── config_eink.xml    # Translucent decor off, power+restart, Night Light, auto-suspend decouple
│       └── packages/SettingsProvider/res/values/
│           └── defaults.xml       # Locked portrait, 0% window/transition scale, SimpleKeyboard add-resource
└── proprietary/
    ├── default.bin                # Stock E-Ink waveform (6,900,384 bytes)
    └── ld.config.txt              # Stock relaxed Bionic linker namespace config
```

### Modified / Added AOSP Paths
- `system/core/init/devices.cpp` & `util.cpp` (`/dev/block/by-name/*` symlinks + `misc` panic `klog` dump)
- `frameworks/base/services/core/java/com/android/server/policy/PhoneWindowManager.java` & `HardwareKeyMapper.java`
- `frameworks/base/services/core/java/com/android/server/am/ActivityManagerService.java`
- `frameworks/base/core/java/android/view/ThreadedRenderer.java`
- `frameworks/base/core/java/android/graphics/drawable/RippleDrawable.java`
- `frameworks/base/core/java/android/widget/EdgeEffect.java`
- `frameworks/base/core/java/android/animation/ValueAnimator.java`
- `frameworks/base/packages/SystemUI/src/com/android/systemui/recents/views/grid/GridTaskView.java`
- `frameworks/base/packages/SystemUI/src/com/android/systemui/globalactions/GlobalActionsDialog.java`
- `frameworks/base/packages/SystemUI/src/com/android/systemui/keyguard/KeyguardViewMediator.java`
- `frameworks/base/packages/SystemUI/src/com/android/keyguard/KeyguardStatusView.java`
- `frameworks/base/packages/SystemUI/src/com/android/systemui/statusbar/phone/{ScrimController,KeyguardBottomAreaView,NotificationPanelView,StatusBarKeyguardViewManager}.java`
- `frameworks/base/services/core/java/com/android/server/display/NightDisplayService.java` & `power/PowerManagerService.java`
- `frameworks/base/core/java/android/app/ActivityManager.java`, `os/PowerManager.java`, `os/IPowerManager.aidl`, `provider/Settings.java`
- `frameworks/base/packages/SettingsProvider/src/com/android/providers/settings/DatabaseHelper.java`
- `packages/apps/Settings/src/com/android/settings/DisplaySettings.java`, `display/BetweenPageSuspendPreferenceController.java`, `res/xml/display_settings.xml`, `res/values/strings.xml`
- `packages/apps/HardwareKeys/`

---

## 7. Build, Incremental Testing, Flashing & Release Runbook

### 7.1 Full Build (`boot.img` & `system.img`)
*(Note: Stock AOSP 8.1 defines `m` rather than `mka`, and `setarch x86_64 -R` disables ASLR for legacy AOSP 8.1 host tools/jack/ninja on modern Linux kernels.)*
```bash
cd /data/Firmwares/emperor/aosp_8.1
source device/barnesandnoble/E70P74_android/env.sh
setarch x86_64 -R m framework framework-res services SystemUI HardwareKeys Settings SettingsProvider WallpaperPicker bootimage systemimage
```

Verify critical overrides survived packaging:
```bash
cmp -s device/barnesandnoble/E70P74_android/proprietary/ld.config.txt \
       out/target/product/E70P74_android/system/etc/ld.config.txt && echo "OK"
ls -lh out/target/product/E70P74_android/{boot.img,system.img,system/default.bin}
```

### 7.2 Fast Incremental Framework & App Testing over ADB
`E70P74_android` bundles `classes.dex` directly inside `services.jar` (no `out/target/product/E70P74_android/system/framework/oat/arm/` directory is emitted). When pushing updated framework JARs or system APKs over ADB on `userdebug`, restart the Android runtime via `stop && start`:
```bash
cd /data/Firmwares/emperor/aosp_8.1
source build/envsetup.sh
lunch aosp_E70P74_android-userdebug
m framework-res framework services SystemUI Settings SettingsProvider

adb root && adb wait-for-device
adb remount || adb shell "mount -o rw,remount /system"
adb push out/target/product/E70P74_android/system/framework/framework-res.apk /system/framework/
adb push out/target/product/E70P74_android/system/framework/framework.jar /system/framework/
adb push out/target/product/E70P74_android/system/framework/arm/ /system/framework/arm/
adb push out/target/product/E70P74_android/system/framework/services.jar /system/framework/
adb push out/target/product/E70P74_android/system/priv-app/SystemUI/SystemUI.apk /system/priv-app/SystemUI/
adb push out/target/product/E70P74_android/system/priv-app/Settings/Settings.apk /system/priv-app/Settings/
adb push out/target/product/E70P74_android/system/priv-app/SettingsProvider/SettingsProvider.apk /system/priv-app/SettingsProvider/
adb shell "chmod 644 /system/framework/services.jar && rm -rf /system/framework/oat/*/services.* && settings put global animator_duration_scale 0 && stop && start"
```

Verify between-page `mem` suspend cycles in `dmesg` (unplug USB during the idle test so USB power does not hold a wakelock):
```bash
adb shell 'dmesg | grep -E "PM: suspend entry|PM: suspend exit" | tail -n 6'
```

### 7.3 Flashing via Fastboot or TWRP
**Option A — Fastboot (Bootloader mode):**
```bash
OUT="/data/Firmwares/emperor/aosp_8.1/out/target/product/E70P74_android"
adb reboot bootloader
fastboot flash system "$OUT/system.img"
fastboot reboot
```

**Option B — TWRP (`simg2img` on `mmcblk0p5` + optional `/data` wipe on `UDISK` `mmcblk0p1`):**
```bash
OUT="/data/Firmwares/emperor/aosp_8.1/out/target/product/E70P74_android"

adb reboot recovery
adb wait-for-recovery
adb push "$OUT/system.img" /tmp/system.img
adb shell "
umount /system 2>/dev/null
/sbin/simg2img /tmp/system.img /dev/block/mmcblk0p5 && rm -f /tmp/system.img
# Only when wiping /data (preserves /data/media):
mount | grep '/data ' || mount -t f2fs /dev/block/by-name/UDISK /data
find /data -mindepth 1 -maxdepth 1 ! -name 'media' -exec rm -rf {} +
# Clear BCB recovery flag in /misc so reboot enters Android:
dd if=/dev/zero of=/dev/block/by-name/misc bs=64 count=1 2>/dev/null
sync
"
adb reboot
```

### 7.4 Rollback to Stock
Local backups in `/data/Firmwares/emperor/`: `factory_boot.img` (`mmcblk0p4`), `factory_system.img` (`mmcblk0p5`), `factory_vendor.img` (`mmcblk0p6`).
```bash
adb reboot recovery
adb wait-for-recovery
adb push /data/Firmwares/emperor/factory_boot.img /tmp/factory_boot.img
adb push /data/Firmwares/emperor/factory_system.img /tmp/factory_system.img
adb shell "
dd if=/tmp/factory_boot.img of=/dev/block/mmcblk0p4
dd if=/tmp/factory_system.img of=/dev/block/mmcblk0p5
rm -f /tmp/factory_boot.img /tmp/factory_system.img
dd if=/dev/zero of=/dev/block/by-name/misc bs=64 count=1 2>/dev/null
sync
"
adb reboot
```

### 7.5 Packaging Source, Patches & Compressed `system.img` for GitHub
```bash
cd /data/Firmwares/emperor/aosp_8.1

OUT_DIR="$HOME/gl4p-aosp81-github"
rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR/device/barnesandnoble" \
         "$OUT_DIR/packages/apps" \
         "$OUT_DIR/patches" \
         "$OUT_DIR/release"

cp -r device/barnesandnoble/E70P74_android "$OUT_DIR/device/barnesandnoble/"
cp -r packages/apps/HardwareKeys "$OUT_DIR/packages/apps/"

git -C system/core diff > "$OUT_DIR/patches/0001-system-core-init-by-name-and-klog.patch"
git -C frameworks/base add -N services/core/java/com/android/server/policy/HardwareKeyMapper.java 2>/dev/null || true
git -C frameworks/base diff > "$OUT_DIR/patches/0002-frameworks-base-eink-portrait-hwkeys-suspend-static-ui.patch"
git -C packages/apps/Settings add -N src/com/android/settings/display/BetweenPageSuspendPreferenceController.java 2>/dev/null || true
git -C packages/apps/Settings diff > "$OUT_DIR/patches/0003-packages-apps-Settings-between-page-suspend.patch"

xz -9 -T0 -c out/target/product/E70P74_android/system.img > "$OUT_DIR/release/system-E70P74-aosp8.1.img.xz"
sha256sum "$OUT_DIR/release/system-E70P74-aosp8.1.img.xz" > "$OUT_DIR/release/system-E70P74-aosp8.1.img.xz.sha256"
```

---

## 8. Validation Checklist & Current Status

### Completed & Verified on Device
- [x] **Stage-1 `init` + `/dev/block/by-name/` patch (`devices.cpp` & `util.cpp`):** Verified.
- [x] **Full AOSP `boot.img` & `system.img` build (`generic_no_telephony.mk`):** Verified with `default.bin`, `ld.config.txt`, `fonts.xml`, and `SystemUI`.
- [x] **Full AOSP boot to GUI (`sys.boot_completed=1`):** Verified — `SurfaceFlinger`, `hwcomposer@2.1` (`sunxihwc_eink`), `system_server`, `SystemUI`, `Launcher`, Wacom touch, and Wi-Fi (`8723ds`) are operational.
- [x] **Locked Portrait Orientation (`PhoneWindowManager` + `SettingsProvider` + `init.rc`):** Verified on device — boots natively into portrait (`ROTATION_90`) on both clean wipes and dirty flashes over stock `/data`.
- [x] **Physical Button Remapping (`HardwareKeyMapper` + `HardwareKeys`):** Verified on device (all 5 bezel/page buttons, short/long press, persistence, live tester UI).
- [x] **Amber Frontlight, 8-App Recents Cap & Zero-Lag `n` Button:** Verified (`NightDisplayService`, `PowerManagerService`, `ActivityManager`, `init.E70P74_android.rc`).
- [x] **Between-Page Deep Sleep (`PowerManagerService` + `Settings` Display Preference):** Verified via ADB push (`services.jar` + `Settings.apk` + `framework-res.apk`) — configurable `BETWEEN_PAGE_IDLE_DELAY_MS` ($\ge$ `4000L`), `TrafficStats` network guard, and **Settings -> Display -> Between-page deep sleep** selector working.
- [x] **Barebones Random-Wallpaper Lockscreen (`SystemUI`):** Verified via ADB push — clutter hidden, animations stripped, random lock wallpaper rotation on sleep/wake active.
- [x] **Static Zero-Animation UI (`RippleDrawable`, `EdgeEffect`, `ValueAnimator`, `SettingsProvider`, `GridTaskView`):** Implemented and built cleanly (flat touch highlight, zero overscroll bounce, `0.0` animator scale, `<add-resource>` fix in `defaults.xml`).

### Remaining Release To-Do
- [ ] **Verify `dmesg` Suspend Cadence & Push Final Static UI Framework:** Confirm `PM: suspend entry` / `PM: suspend exit` timestamps in `dmesg` with USB unplugged and verify flat touch / zero-overscroll behavior on device.
- [ ] **Bake Final Full `boot.img` + `system.img`:** Run `m framework framework-res services SystemUI HardwareKeys Settings SettingsProvider WallpaperPicker bootimage systemimage` and flash `system.img` to validate a clean full-image boot.
- [ ] **Package & Publish GitHub Release:** Generate `README.md`, export source/patches (`0001`–`0003`) + `system-E70P74-aosp8.1.img.xz` (+ SHA-256) into `\$HOME/gl4p-aosp81-github`, and push to GitHub + GitHub Releases.
## Frontlight Warmth Persistence Across Suspend

- **Hardware & Driver:** Dual-channel warm/cool frontlight driven by `lm3630a_bl` (`led A` / `led B`) on `sun8iw15p1`.
- **Behavior:** Exiting suspend-to-RAM (`mem`) re-initializes the frontlight brightness ramp without preserving the framework's warm/cool color mix (`mFrontlightBrightnessColor`) unless explicitly restored.
- **Framework Fix:**
  - `frameworks/base/services/core/java/com/android/server/power/PowerManagerService.java`: Restores `setFrontlightBrightnessColorInternal(mFrontlightBrightnessColor)` inside `setHalAutoSuspendModeLocked(false)` upon exiting auto-suspend, paired with `BETWEEN_PAGE_IDLE_DELAY_MS` so E-Ink `XON=0` completes before `mem` sleep entry.
  - `frameworks/base/services/core/java/com/android/server/notification/NotificationManagerService.java`: Retains the active frontlight color/brightness state across screen-off and suspend transitions.
- **Verification:** Confirmed via `root` `dmesg` audit showing multi-second `PM: suspend entry` / `PM: suspend exit` cycles (`CPU1: shutdown`) followed by immediate restoration of both brightness and warmth levels on wake.

## Native `cpuspy` Residency Utility

- **Source & Build:** `device/barnesandnoble/E70P74_android/cpuspy/cpuspy.c` and `Android.mk`, registered in `device.mk` via `PRODUCT_PACKAGES += cpuspy` and installed to `/system/bin/cpuspy`.
- **Design:** Single C11 executable with zero background daemons or wakelocks. Reads cumulative ticks from `/sys/devices/system/cpu/cpu0/cpufreq/stats/time_in_state`, discovers unused steps from `scaling_available_frequencies`, and calculates `Deep Sleep` as `CLOCK_BOOTTIME` minus total active CPU state time.
- **Usage:**
  - `cpuspy` — Displays per-frequency residency, `Deep Sleep` time/percentage, ASCII distribution bars, and unused frequencies since boot (or since last clear).
  - `cpuspy -c` / `cpuspy --clear` — Saves a monotonic `CLOCK_BOOTTIME` baseline snapshot to `/data/local/tmp/.cpuspy_baseline` (automatically invalidated across reboots).
