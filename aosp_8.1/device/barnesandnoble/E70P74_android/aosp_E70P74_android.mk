# Inherit minimal AOSP core (sin go_defaults.mk para no anunciar low_ram)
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
