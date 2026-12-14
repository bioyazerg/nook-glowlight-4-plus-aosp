DEVICE_PATH := device/barnesandnoble/E70P74_android

# Architecture (Allwinner B300 / sun8iw15p1, 32-bit Cortex-A7)
TARGET_ARCH := arm
TARGET_ARCH_VARIANT := armv7-a-neon
TARGET_CPU_ABI := armeabi-v7a
TARGET_CPU_ABI2 := armeabi
TARGET_CPU_VARIANT := cortex-a7

TARGET_BOARD_PLATFORM := virgo
TARGET_BOOTLOADER_BOARD_NAME := exdroid
TARGET_NO_BOOTLOADER := true
TARGET_NO_RECOVERY := true

# Project Treble (pair AOSP 8.1 /system with untouched stock /vendor)
PRODUCT_SHIPPING_API_LEVEL := 27
PRODUCT_FULL_TREBLE_OVERRIDE := true

# Low-RAM Bionic Allocator
MALLOC_SVELTE := true

# Prebuilt Stock Kernel (zImage + dt.img fused)
TARGET_PREBUILT_KERNEL := $(DEVICE_PATH)/kernel
BOARD_KERNEL_BASE := 0x40000000
BOARD_KERNEL_OFFSET := 0x00008000
BOARD_RAMDISK_OFFSET := 0x02000000
BOARD_SECOND_OFFSET := 0x00f00000
BOARD_TAGS_OFFSET := 0x00000100
BOARD_KERNEL_PAGESIZE := 2048
BOARD_KERNEL_CMDLINE := selinux=1 androidboot.selinux=permissive buildvariant=userdebug panic=5 printk.devkmsg=on
BOARD_MKBOOTIMG_ARGS := \
    --kernel_offset $(BOARD_KERNEL_OFFSET) \
    --ramdisk_offset $(BOARD_RAMDISK_OFFSET) \
    --tags_offset $(BOARD_TAGS_OFFSET) \
    --second_offset $(BOARD_SECOND_OFFSET)

# Partitions & Filesystems (exact sizes from mmcblk0)
BOARD_BOOTIMAGE_PARTITION_SIZE := 33554432
BOARD_SYSTEMIMAGE_PARTITION_SIZE := 1073741824
TARGET_COPY_OUT_VENDOR := vendor
BOARD_CACHEIMAGE_PARTITION_SIZE := 536870912
BOARD_CACHEIMAGE_FILE_SYSTEM_TYPE := ext4
BOARD_USERDATAIMAGE_FILE_SYSTEM_TYPE := f2fs
BOARD_FLASH_BLOCK_SIZE := 131072

TARGET_USERIMAGES_USE_EXT4 := true
TARGET_USERIMAGES_USE_F2FS := true
BUILD_NUMBER := 1

WITH_DEXPREOPT := true

TARGET_USES_MKE2FS := true

# Enable Treble VNDK
BOARD_VNDK_VERSION := current

# HWC2 (stock /vendor runs android.hardware.graphics.composer@2.1-service)
TARGET_USES_HWC2 := true

# --- AOSP 9 (Pie) Migration Overrides ---
BOARD_BUILD_SYSTEM_ROOT_IMAGE := false
BOARD_SEPOLICY_VERS := 28.0
BOARD_VNDK_RUNTIME_DISABLE := true

BOARD_WPA_SUPPLICANT_DRIVER := NL80211
WPA_SUPPLICANT_VERSION := VER_0_8_X

BOARD_PLAT_PRIVATE_SEPOLICY_DIR += device/barnesandnoble/E70P74_android/sepolicy/private
SELINUX_IGNORE_NEVERALLOWS := true
