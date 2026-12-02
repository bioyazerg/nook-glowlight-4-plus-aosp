LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE_TAGS := optional
LOCAL_PACKAGE_NAME := E70P74_debloat
LOCAL_CERTIFICATE := platform
LOCAL_DEX_PREOPT := false
LOCAL_SDK_VERSION := current
LOCAL_OVERRIDES_PACKAGES := \
    Camera2 \
    NfcNci \
    EasterEgg \
    BasicDreams \
    Contacts \
    QuickSearchBox \
    PrintSpooler \
    BuiltInPrintService \
    PrintRecommendationService \
    Telecom \
    TeleService \
    MmsService
include $(BUILD_PACKAGE)
