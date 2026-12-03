LOCAL_PATH := device/barnesandnoble/E70P74_android

# Boot ramdisk ueventd rules for sun8iw15p1
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/kernel:kernel \
    $(LOCAL_PATH)/ueventd.sun8iw15p1.rc:root/ueventd.sun8iw15p1.rc \
    $(LOCAL_PATH)/init.E70P74_android.rc:system/etc/init/init.E70P74_android.rc \
    $(LOCAL_PATH)/wifi/wpa_supplicant_overlay.conf:system/etc/wifi/wpa_supplicant_overlay.conf \
    $(LOCAL_PATH)/proprietary/default.bin:system/default.bin

# Hardware feature declarations
PRODUCT_COPY_FILES += \
    frameworks/native/data/etc/android.hardware.wifi.xml:system/etc/permissions/android.hardware.wifi.xml \
    frameworks/native/data/etc/android.hardware.wifi.direct.xml:system/etc/permissions/android.hardware.wifi.direct.xml \
    frameworks/native/data/etc/android.hardware.bluetooth.xml:system/etc/permissions/android.hardware.bluetooth.xml \
    frameworks/native/data/etc/android.hardware.bluetooth_le.xml:system/etc/permissions/android.hardware.bluetooth_le.xml \
    frameworks/native/data/etc/android.hardware.touchscreen.multitouch.jazzhand.xml:system/etc/permissions/android.hardware.touchscreen.multitouch.jazzhand.xml \
    frameworks/native/data/etc/android.hardware.usb.host.xml:system/etc/permissions/android.hardware.usb.host.xml \
    frameworks/native/data/etc/android.hardware.usb.accessory.xml:system/etc/permissions/android.hardware.usb.accessory.xml \
    frameworks/native/data/etc/android.software.app_widgets.xml:system/etc/permissions/android.software.app_widgets.xml

PRODUCT_AAPT_CONFIG := normal large xlarge hdpi xhdpi
PRODUCT_AAPT_PREF_DPI := xhdpi
PRODUCT_CHARACTERISTICS := tablet

# Fijar en prop.default (ramdisk) ANTES de que cargue /vendor/build.prop
PRODUCT_DEFAULT_PROPERTY_OVERRIDES += \
    ro.config.low_ram=false \
    ro.logd.size=65536 \
    logd.logpersistd.enable=false

# E-Ink, Display, Navegacion Virtual, Memoria, Multitarea y No-RIL
PRODUCT_PROPERTY_OVERRIDES += \
    ro.radio.noril=true \
    ro.radio.noradio=1 \
    keyguard.no_require_sim=true \
    ro.config.nocheckin=true \
    ro.sf.lcd_density=320 \
    ro.sf.rotation=90 \
    ro.sf.hwrotation=90 \
    qemu.hw.mainkeys=0 \
    persist.sys.ui.hw=true \
    debug.sf.no_hw_vsync=1 \
    persist.sys.animator_duration_scale=0 \
    persist.sys.window_animation_scale=0 \
    persist.sys.transition_animation_scale=0 \
    persist.sys.usb.config=adb \
    ro.adb.secure=0 \
    pm.dexopt.shared=quicken \
    pm.dexopt.downgrade_after_inactive_days=10 \
    dalvik.vm.heapstartsize=8m \
    dalvik.vm.heapgrowthlimit=192m \
    dalvik.vm.heapsize=384m \
    dalvik.vm.heaptargetutilization=0.75 \
    dalvik.vm.heapminfree=512k \
    dalvik.vm.heapmaxfree=8m \
    ro.sys.fw.bg_apps_limit=32 \
    ro.lmk.use_minfree_levels=true \
    ro.lmk.minfree_levels=0:18432,100:23040,200:27648,250:32256,900:36864,950:46080 \
    debug.sf.nobootanimation=1 \
    ro.config.avoid_gfx_accel=false \
    ro.surface_flinger.supports_background_blur=0 \
    persist.sys.sf.disable_blurs=1 \
    ro.launcher.blur.appLaunch=0

# Standard AOSP Treble VNDK (installs all VNDK-core, VNDK-SP, and LL-NDK libs)
PRODUCT_PACKAGES += \
    vndk_package

# Device resource overlays (portrait default & zero animation scales)
DEVICE_PACKAGE_OVERLAYS += $(LOCAL_PATH)/overlay

# Ported B&N Display Settings (ctm) + targeted bloat overrides
PRODUCT_PACKAGES += \
    E70P74_debloat \
    InkOS \
    EinkBro \
    webview \
    SimpleKeyboard

PRODUCT_COPY_FILES += \

PRODUCT_PACKAGES += \

# Physical button keylayouts (E70P74)
PRODUCT_COPY_FILES += \
    $(LOCAL_PATH)/keylayout/Generic.kl:system/usr/keylayout/Generic.kl \
    $(LOCAL_PATH)/keylayout/sunxi-keyboard.kl:system/usr/keylayout/sunxi-keyboard.kl \
    $(LOCAL_PATH)/keylayout/soc_03000000_gpio_keys.kl:system/usr/keylayout/soc_03000000_gpio_keys.kl

PRODUCT_PACKAGES += \
    HardwareKeys

# Flat grid Recents for E-Ink
PRODUCT_PROPERTY_OVERRIDES += \
    ro.recents.grid=true

# [E70P74-AOSP] Standalone stock wallpaper picker for bundled wallpapers
PRODUCT_PACKAGES += WallpaperPicker

# CPU frequency & deep sleep residency utility
PRODUCT_PACKAGES += cpuspy

# --- AOSP 9 (Pie) VINTF & Dexpreopt Overrides (384 MB free on /system) ---
PRODUCT_MINIMIZE_JAVA_DEBUG_INFO := true
WITH_DEXPREOPT := true
WITH_DEXPREOPT_PIC := true
DONT_DEXPREOPT_PREBUILTS := false

# E-Ink responsiveness overrides
PRODUCT_PROPERTY_OVERRIDES += \
    persist.display.default_vsync_freq=30 \
    persist.display.gu16_max_limit=32 \
    persist.sys.window_animation_scale=0 \
    persist.sys.transition_animation_scale=0 \
    persist.sys.animator_duration_scale=0 \
    persist.log.tag.sunxihwc_eink=S

PRODUCT_PACKAGES += \
    Launcher3Go

# [E70P74-AOSP] E-Ink No-Shadow / No-Gradient HWUI RAM & Bandwidth Savings
PRODUCT_PROPERTY_OVERRIDES += \
    ro.hwui.texture_cache_size=48 \
    ro.hwui.layer_cache_size=32 \
    ro.hwui.r_buffer_cache_size=1 \
    ro.hwui.gradient_cache_size=0.2 \
    ro.hwui.drop_shadow_cache_size=0.5 \
    ro.hwui.path_cache_size=16

# [E70P74-AOSP] Silence verbose HWC/WiFi log spam, cap logd ring buffers & disable unused cameraserver
PRODUCT_PROPERTY_OVERRIDES += \
    ro.log.tag.sunxihwc_eink=I \
    ro.log.tag.WifiHAL=W \
    ro.logd.size=65536 \
    ro.logd.size.stats=65536 \
    persist.logd.logpersistd.enable=false \
    config.disable_cameraservice=true
