#!/bin/bash
# Aplica los parches de compatibilidad Treble (Phh) sobre un arbol AOSP 11.
# Uso: apply-patches.sh /ruta/al/aosp
set -u
AOSP=${1:?falta la ruta del arbol AOSP}
SRC="$(cd "$(dirname "$0")/.." && pwd)/patches"

# Map proyecto-del-zip -> ruta real dentro de AOSP 11
declare -A MAP=(
  [platform_bionic]=bionic
  [platform_bootable_recovery]=bootable/recovery
  [platform_external_selinux]=external/selinux
  [platform_external_skia]=external/skia
  [platform_frameworks_av]=frameworks/av
  [platform_frameworks_base]=frameworks/base
  [platform_frameworks_native]=frameworks/native
  [platform_frameworks_opt_net_wifi]=frameworks/opt/net/wifi
  [platform_frameworks_opt_telephony]=frameworks/opt/telephony
  [platform_packages_apps_Bluetooth]=packages/apps/Bluetooth
  [platform_packages_apps_Settings]=packages/apps/Settings
  [platform_packages_services_Telephony]=packages/services/Telephony
  [platform_system_bt]=system/bt
  [platform_system_core]=system/core
  [platform_system_extras]=system/extras
  [platform_system_linkerconfig]=system/linkerconfig
  [platform_system_memory_lmkd]=system/memory/lmkd
  [platform_system_netd]=system/netd
  [platform_system_nfc]=system/nfc
  [platform_system_vold]=system/vold
)

fallos=0
for proj in "${!MAP[@]}"; do
    dir="$AOSP/${MAP[$proj]}"
    [ -d "$dir" ] || { echo "AVISO: no existe ${MAP[$proj]}, salto $proj"; continue; }
    [ -d "$SRC/$proj" ] || continue
    echo "### $proj -> ${MAP[$proj]}"
    cd "$dir" || { fallos=$((fallos+1)); continue; }
    for p in $(ls "$SRC/$proj"/*.patch | sort); do
        if git am --keep-cr --3way "$p" >/dev/null 2>&1; then
            echo "  OK  $(basename "$p")"
        else
            echo "  FALLO $(basename "$p")"
            git am --abort >/dev/null 2>&1
            fallos=$((fallos+1))
        fi
    done
done
echo "=== parches con fallo: $fallos ==="
