LOCAL_PATH := $(call my-dir)

include $(CLEAR_VARS)
LOCAL_MODULE := cpuspy
LOCAL_MODULE_TAGS := optional
LOCAL_SRC_FILES := cpuspy.c
LOCAL_CFLAGS := -Wall -Wextra -Werror -std=c11
include $(BUILD_EXECUTABLE)
