# Inherit minimal AOSP core (sin go_defaults.mk para no anunciar low_ram)
# [E70P74-AOSP] Match AudioPackageGo.mk notification asset before core_base.mk sets OnTheHunt.ogg
PRODUCT_PROPERTY_OVERRIDES += \
    ro.config.notification_sound=pixiedust.ogg

$(call inherit-product, $(SRC_TARGET_DIR)/product/generic_no_telephony.mk)

# Inherit device configuration
$(call inherit-product, device/barnesandnoble/E70P74_android/device.mk)

# Optimizaciones internas de huella RAM/DEX estilo Android Go (invisibles para las apps)
PRODUCT_SYSTEM_SERVER_COMPILER_FILTER := speed-profile
PRODUCT_ALWAYS_PREOPT_EXTRACTED_APK := true
PRODUCT_USE_PROFILE_FOR_BOOT_IMAGE := true
PRODUCT_DEX_PREOPT_BOOT_IMAGE_PROFILE_LOCATION := frameworks/base/config/boot-image-profile.txt

PRODUCT_NAME := aosp_E70P74_android
PRODUCT_DEVICE := E70P74_android
PRODUCT_BRAND := NOOK
PRODUCT_MODEL := BNRV1300
PRODUCT_MANUFACTURER := BarnesAndNoble

PRODUCT_COPY_FILES += \
    device/barnesandnoble/E70P74_android/init.E70P74_android.rc:$(TARGET_COPY_OUT_SYSTEM)/etc/init/init.E70P74_android.rc

PRODUCT_COPY_FILES += \
    device/barnesandnoble/E70P74_android/privapp-permissions-E70P74.xml:$(TARGET_COPY_OUT_SYSTEM)/etc/permissions/privapp-permissions-E70P74.xml

# [E70P74-AOSP] Missing UI sound effects referenced by SystemUI / PowerUI
PRODUCT_COPY_FILES += \
    frameworks/base/data/sounds/effects/ogg/Lock.ogg:$(TARGET_COPY_OUT_SYSTEM)/media/audio/ui/Lock.ogg \
    frameworks/base/data/sounds/effects/ogg/Unlock.ogg:$(TARGET_COPY_OUT_SYSTEM)/media/audio/ui/Unlock.ogg \
    frameworks/base/data/sounds/effects/ogg/Trusted.ogg:$(TARGET_COPY_OUT_SYSTEM)/media/audio/ui/Trusted.ogg \
    frameworks/base/data/sounds/effects/ogg/LowBattery.ogg:$(TARGET_COPY_OUT_SYSTEM)/media/audio/ui/LowBattery.ogg \
    frameworks/base/data/sounds/effects/ogg/Dock.ogg:$(TARGET_COPY_OUT_SYSTEM)/media/audio/ui/Dock.ogg \
    frameworks/base/data/sounds/effects/ogg/Undock.ogg:$(TARGET_COPY_OUT_SYSTEM)/media/audio/ui/Undock.ogg

# [E70P74-AOSP] Power & unused hardware daemon properties
PRODUCT_PROPERTY_OVERRIDES += \
    wifi.supplicant_scan_interval=180 \
    config.disable_cameraservice=true \
    ro.radio.noril=true
