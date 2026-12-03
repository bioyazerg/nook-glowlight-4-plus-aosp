# AOSP Source Patch Reference

Summary of all custom framework, system, and app patches applied on top of AOSP 8.1 (Oreo) and AOSP 9 (Pie) for the **NOOK GlowLight 4 Plus (`E70P74` / Allwinner `sun8iw15p1`)**.

---

## AOSP 8.1 (`aosp_8.1/patches/` — 6 Patches)

| Patch File | Target Repo | Files | Purpose |
| :--- | :--- | :---: | :--- |
| `frameworks__base.patch` | `frameworks/base` | 27 | Disables GPU fade/ripple/overscroll animations and translucent scrims (`ValueAnimator`, `ThreadedRenderer`, `SystemUI`) to prevent E-Ink ghosting; adds `HardwareKeyMapper` & `PhoneWindowManager` physical page-turn and capacitive NOOK button (`SCAN_CENTER` / `102`) debounce handling; implements between-page suspend power hooks (`PowerManagerService`), warm frontlight control (`NightDisplayService`), and `privapp-permissions-platform.xml` grants. |
| `frameworks__opt__net__wifi.patch` | `frameworks/opt/net/wifi` | 2 | Adapts `InterfaceTool::SetWifiUpState` for the Allwinner `sun8iw15p1` WLAN driver bring-up and tear-down sequence. |
| `packages__apps__Launcher2.patch` | `packages/apps/Launcher2` | 1 | Disables `LauncherViewPropertyAnimator` page transitions to eliminate E-Ink ghosting on home screen navigation. |
| `packages__apps__Settings.patch` | `packages/apps/Settings` | 8 | Adds the **E-Ink Display Settings** screen (`EinkDisplaySettings`), between-page suspend toggle, navigation bar toggle, and English/Spanish translations. |
| `system__core.patch` | `system/core` | 4 | Adds Allwinner `by-name` block device symlinks (`init/devices.cpp`), property expansion helpers, `init.rc` `post-fs-data` setup, and vendor linker paths (`ld.config.txt.in`). |
| `system__sepolicy.patch` | `system/sepolicy` | 2 | Adjusts SELinux policy build and `sepolicy_tests` rules for Allwinner vendor policy definitions. |

---

## AOSP 9 (`aosp_9/patches/` — 15 Patches)

| Patch File | Target Repo | Files | Purpose |
| :--- | :--- | :---: | :--- |
| `art.patch` | `art` | 1 | Adjusts `MemMap::MapFileAtAddress` in the ART runtime for 32-bit ARMv7 Allwinner kernel memory-mapping behavior. |
| `bionic.patch` | `bionic` | 3 | Exports legacy ARM32 dynamic linker symbols and relaxes relocation checks (`soinfo::link_image`) so stock Android 8.1 vendor `.so` blobs run cleanly on Android 9. |
| `build__soong.patch` | `build/soong` | 3 | Tunes ARMv7 compiler defaults (`arm_device.go`, `global.go`) and `sbox` sandbox execution for the `sun8iw15p1` build environment. |
| `external__tremolo.patch` | `external/tremolo` | 1 | Fixes ARMv7 compiler/assembly build flags for the Ogg Vorbis audio decoder library. |
| `frameworks__base.patch` | `frameworks/base` | 45 | Carries forward all Oreo E-Ink animation suppression, `HardwareKeyMapper` NOOK button debounce, between-page suspend, and warm frontlight (`ColorDisplayService`) features; removes animations on Pie widgets (`Switch`, `AbsSeekBar`, `ProgressBar`, `VolumeDialogImpl`, `BrightnessController`); and guards `PersistentDataBlockService`, `PinnerService`, `BatteryExternalStatsWorker`, and `UsbDeviceManager` against missing hardware nodes on `E70P74`. |
| `frameworks__native.patch` | `frameworks/native` | 7 | Adapts `SurfaceFlinger`, `DisplayDevice`, and `HWComposer` (`HWC2`) frame preparation and VSync callbacks for the custom Allwinner E-Ink `disp.ko` driver. |
| `frameworks__opt__net__wifi.patch` | `frameworks/opt/net/wifi` | 2 | Adapts `InterfaceTool::SetUpState` for the Allwinner WLAN interface under Android 9. |
| `packages__apps__Bluetooth.patch` | `packages/apps/Bluetooth` | 1 | Guards AVRCP controller/metadata paths (`Avrcp.java`) to prevent crashes with Bluetooth audio devices and page-turn remotes. |
| `packages__apps__Launcher3.patch` | `packages/apps/Launcher3` | 4 | Configures grid metrics (`InvariantDeviceProfile`) for the 7.8-inch E-Ink display and disables workspace scrims and wallpaper parallax scrolling. |
| `packages__apps__Settings.patch` | `packages/apps/Settings` | 10 | Adds **E-Ink Display Settings**, between-page suspend toggle and configurable suspend delay (`BetweenPageSuspendDelayPreferenceController`), navigation bar toggle, warm frontlight intensity slider, and English/Spanish strings. |
| `packages__apps__WallpaperPicker.patch` | `packages/apps/WallpaperPicker` | 1 | Fixes wallpaper sizing and crop handling (`WallpaperUtils`) for the E-Ink panel resolution. |
| `system__core.patch` | `system/core` | 7 | Adds Allwinner `by-name` block device symlinks, prevents `InitAborter` and `storaged_diskstats` crashes on eMMC nodes, updates `ld.config.txt` vendor linker namespaces, and adjusts `sdcard` storage mounting. |
| `system__libhwbinder.patch` | `system/libhwbinder` | 1 | Adjusts `libhwbinder` build flags for compatibility with prebuilt Oreo Treble/HIDL vendor services. |
| `system__netd.patch` | `system/netd` | 1 | Fixes `DnsTlsSocket::incrementEventFd` Private DNS (`DNS-over-TLS`) `eventfd` compatibility on the older Allwinner kernel. |
| `system__sepolicy.patch` | `system/sepolicy` | 1 | Relaxes Treble `sepolicy` compatibility checks to allow prebuilt Android 8.1 vendor SELinux policies to load on Android 9. |
