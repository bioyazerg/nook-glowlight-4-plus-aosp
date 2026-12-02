#!/usr/bin/env bash

export LC_ALL=C

SCRIPT_TOP="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../.." 2>/dev/null && pwd)"
if [ -d "$PWD/prebuilts/python/linux-x86/2.7.5/bin" ]; then
    export PATH="$PWD/prebuilts/python/linux-x86/2.7.5/bin:$PATH"
elif [ -d "$SCRIPT_TOP/prebuilts/python/linux-x86/2.7.5/bin" ]; then
    export PATH="$SCRIPT_TOP/prebuilts/python/linux-x86/2.7.5/bin:$PATH"
fi

export JAVA_HOME="$HOME/jdk8u402-b06"
export PATH="$JAVA_HOME/bin:$PATH"
export OUT_DIR=/home/yasser/grassdata/aosp9_tmp
export SKIP_ABI_CHECKS=true
export _JAVA_OPTIONS="-Xmx22000m -XX:TieredStopAtLevel=1"

source build/envsetup.sh
lunch aosp_E70P74_android-userdebug

alias build-aosp='setarch x86_64 -R make -j$(nproc) bootimage systemimage vendorimage'
alias build-aosp-single='setarch x86_64 -R make -j1 bootimage systemimage vendorimage'

echo "Entorno cargado -> Producto: $TARGET_PRODUCT | Dispositivo: $TARGET_DEVICE"
