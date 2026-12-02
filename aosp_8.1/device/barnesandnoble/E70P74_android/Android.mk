E70P74_DEVICE_DIR := $(call my-dir)

ifeq ($(TARGET_DEVICE),E70P74_android)
include $(E70P74_DEVICE_DIR)/prebuilt/inkos/Android.mk
include $(E70P74_DEVICE_DIR)/prebuilt/simplekeyboard/Android.mk
include $(E70P74_DEVICE_DIR)/debloat/Android.mk
include device/barnesandnoble/E70P74_android/cpuspy/Android.mk
endif
include $(E70P74_DEVICE_DIR)/prebuilt/einkbro/Android.mk
