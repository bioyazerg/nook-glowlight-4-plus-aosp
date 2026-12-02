# AOSP 9 Build Notes — Barnes & Noble E70P74_android

## Overview & Vendor Architecture

* **Source tree:** `/data/Firmwares/emperor/aosp_9`
* **Target:** `device/barnesandnoble/E70P74_android`
* **System:** AOSP 9 (API 28, `ro.build.version.sdk=28`)
* **Vendor:** Stock Android 8.x running in **VNDK-lite** mode (`ro.treble.enabled=true`, `ro.vndk.version` empty, `/system/etc/ld.config.vndk_lite.txt`, only `vndk-28` in `/system/lib/`).
* **Key implication:** Because `/vendor` has no Android 8.x VNDK compatibility layer, stock `/vendor/bin/hw/*` HAL binaries link directly against AOSP 9's `/system/lib/` and fail with `CANNOT LINK` / missing symbol errors. Build the open-source AOSP 9 HAL wrappers from this tree and deploy them to `/vendor` while keeping `/system/lib/` consistent with `vndk-28`.
* **Related notes:** See `NOTES_HWCOMPOSER.md` in this directory for display/hwcomposer (`hwcomposer.virgo.beta.so`) details.

---

## 1. Source Patches Required Before Building

### A. Bluetooth `Avrcp.java` Divide-by-Zero Fix
On E70P74 (e-reader without a standard `STREAM_MUSIC` volume range), `AudioManager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)` returns `0`, causing `com.android.bluetooth` to crash on startup with `ArithmeticException: divide by zero` in `Avrcp.<init>` (`packages/apps/Bluetooth/src/com/android/bluetooth/avrcp/Avrcp.java:284`).

Guard the division:
```java
mVolumeStep = (mAudioStreamMax > 0)
        ? Math.max(AVRCP_BASE_VOLUME_STEP, AVRCP_MAX_VOL / mAudioStreamMax)
        : AVRCP_BASE_VOLUME_STEP;
```

### B. RTL8723DS Wi-Fi Power & SDIO Scan on Boot (`init.E70P74_android.rc`)
The `8723ds` kernel module loads at boot, but `wlan0` is not enumerated until the Allwinner `sunxi-wlan` rf-ctrl sysfs nodes are triggered. Add to `device/barnesandnoble/E70P74_android/init.E70P74_android.rc`:
```rc
on property:sys.boot_completed=1
    write /sys/devices/virtual/misc/sunxi-wlan/rf-ctrl/power_state 1
    write /sys/devices/virtual/misc/sunxi-wlan/rf-ctrl/scan_device 1
```

---

## 2. Environment Setup & Core Image Build

```bash
cd /data/Firmwares/emperor/aosp_9
source device/barnesandnoble/E70P74_android/env.sh
SKIP_ABI_CHECKS=true m -j$(nproc) bootimage systemimage
```

---

## 3. Build Required AOSP 9 HALs & Keymaster Libraries (for Stock 8.x `/vendor`)

```bash
cd /data/Firmwares/emperor/aosp_9
source device/barnesandnoble/E70P74_android/env.sh
SKIP_ABI_CHECKS=true m -j$(nproc) \
  android.hardware.audio@2.0-service \
  android.hardware.audio@2.0-impl \
  android.hardware.audio.effect@2.0-impl \
  android.hardware.keymaster@3.0-service \
  android.hardware.keymaster@3.0-impl \
  libkeymaster3device \
  libpuresoftkeymasterdevice \
  libsoftkeymasterdevice \
  libkeymaster_portable \
  android.hardware.media.omx@1.0-service \
  Bluetooth
```

---

## 4. Deploy HALs & Libraries to Device via ADB

Ensure `/system` and `/vendor` are mounted read-write (`adb root && adb remount`) and `$ADB` / `$OUT` are set:

```bash
# Push HAL services to /vendor/bin/hw/
$ADB push "$OUT/vendor/bin/hw/android.hardware.audio@2.0-service" /vendor/bin/hw/
$ADB push "$OUT/vendor/bin/hw/android.hardware.keymaster@3.0-service" /vendor/bin/hw/
$ADB push "$OUT/vendor/bin/hw/android.hardware.media.omx@1.0-service" /vendor/bin/hw/

# Push HAL implementations to /vendor/lib/hw/
$ADB push "$OUT/vendor/lib/hw/android.hardware.audio@2.0-impl.so" /vendor/lib/hw/
$ADB push "$OUT/vendor/lib/hw/android.hardware.audio.effect@2.0-impl.so" /vendor/lib/hw/
$ADB push "$OUT/vendor/lib/hw/android.hardware.keymaster@3.0-impl.so" /vendor/lib/hw/

# Push Keymaster backend libraries to /vendor/lib/
KM3_LIB=$(find "$OUT" -name "libkeymaster3device.so" | head -n 1)
PURE_LIB=$(find "$OUT" -name "libpuresoftkeymasterdevice.so" | head -n 1)
$ADB push "$KM3_LIB" /vendor/lib/libkeymaster3device.so
$ADB push "$PURE_LIB" /vendor/lib/libpuresoftkeymasterdevice.so

# Ensure /system/lib/ softkeymaster libraries match the AOSP 9 build
$ADB push "$OUT/system/lib/libsoftkeymasterdevice.so" /system/lib/libsoftkeymasterdevice.so
$ADB push "$OUT/system/lib/libkeymaster_portable.so" /system/lib/libkeymaster_portable.so

# Push patched Bluetooth APK
$ADB push "$OUT/system/app/Bluetooth/Bluetooth.apk" /system/app/Bluetooth/Bluetooth.apk

# Fix permissions and SELinux contexts
$ADB shell "chmod 755 /vendor/bin/hw/android.hardware.*-service; \
  chmod 644 /vendor/lib/hw/android.hardware.*-impl.so \
            /vendor/lib/libkeymaster3device.so \
            /vendor/lib/libpuresoftkeymasterdevice.so \
            /system/lib/libsoftkeymasterdevice.so \
            /system/lib/libkeymaster_portable.so \
            /system/app/Bluetooth/Bluetooth.apk; \
  restorecon -R /vendor/bin/hw /vendor/lib/hw /vendor/lib/libkeymaster3device.so \
                /vendor/lib/libpuresoftkeymasterdevice.so \
                /system/lib/libsoftkeymasterdevice.so \
                /system/lib/libkeymaster_portable.so \
                /system/app/Bluetooth/Bluetooth.apk"
```

---

## 5. Verification Commands

Check registered HAL interfaces (Android 9 `lshal` syntax):
```bash
$ADB shell "lshal list -itp | grep -iE 'audio|keymaster|media|wifi|bluetooth|graphics|power|sensors'"
```

Verify Wi-Fi and Bluetooth state:
```bash
$ADB shell "ip link show wlan0; \
  dumpsys wifi | grep -E 'Wi-Fi is|mWifiInfo' | head -n 5; \
  cat /sys/class/rfkill/rfkill0/state; \
  dumpsys bluetooth_manager | grep -E 'enabled:|state:|address:' | head -n 6"
```

---

## 6. TODO (Permanent Integration)

Add the HAL and Keymaster modules from Section 3 to `PRODUCT_PACKAGES` in `device/barnesandnoble/E70P74_android/` so they are built into `/vendor` automatically without manual `adb push`.
