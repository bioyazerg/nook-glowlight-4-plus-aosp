#!/usr/bin/env bash

export LC_ALL=C

SCRIPT_TOP="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." 2>/dev/null && pwd)"
if [ -d "$PWD/prebuilts/python/linux-x86/2.7.5/bin" ]; then
    export PATH="$PWD/prebuilts/python/linux-x86/2.7.5/bin:$PATH"
elif [ -d "$SCRIPT_TOP/prebuilts/python/linux-x86/2.7.5/bin" ]; then
    export PATH="$SCRIPT_TOP/prebuilts/python/linux-x86/2.7.5/bin:$PATH"
fi

if [ -z "${JAVA_HOME:-}" ] && [ -d "/usr/lib/jvm/java-8-openjdk-amd64" ]; then
    export JAVA_HOME="/usr/lib/jvm/java-8-openjdk-amd64"
fi
[ -n "${JAVA_HOME:-}" ] && export PATH="$JAVA_HOME/bin:$PATH"

export SKIP_ABI_CHECKS=true
export _JAVA_OPTIONS="${_JAVA_OPTIONS:--Xmx16g -XX:TieredStopAtLevel=1}"

source build/envsetup.sh
lunch aosp_E70P74_android-userdebug

alias build-aosp='setarch x86_64 -R make -j$(nproc) bootimage systemimage vendorimage'
alias build-aosp-single='setarch x86_64 -R make -j1 bootimage systemimage vendorimage'

echo "Loaded E70P74 AOSP environment -> Product: $TARGET_PRODUCT | Device: $TARGET_DEVICE"
