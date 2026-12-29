#!/bin/bash
# Auditoria de wakelocks y energia del A20s por adb.
# Uso: wakelocks.sh [--aplicar]
#   sin flags   -> solo reporte, no toca nada
#   --aplicar   -> aplica los ajustes conservadores y muestra como revertirlos
set -u
ADB=${ADB:-adb}
APPLY=0
[ "${1:-}" = "--aplicar" ] && APPLY=1

sh()  { "$ADB" shell "$@" 2>/dev/null; }
root() { "$ADB" shell su -c "$1" 2>/dev/null; }

if ! "$ADB" get-state >/dev/null 2>&1; then
    echo "ERROR: no hay dispositivo conectado por adb"; exit 1
fi

echo "===== 1. Estado de energia"
sh dumpsys power | grep -E "mWakefulness=|mIsPowered=|mStayOn=|mScreenOffTimeoutSetting=" | head -6

echo
echo "===== 2. Wakelocks activos ahora"
sh dumpsys power | sed -n '/Wake Locks/,/^$/p' | head -20

echo
echo "===== 3. Fuentes de despertar del kernel (top 15 por tiempo)"
if root "cat /sys/kernel/debug/wakeup_sources" > /tmp/ws.txt 2>/dev/null && [ -s /tmp/ws.txt ]; then
    head -1 /tmp/ws.txt
    tail -n +2 /tmp/ws.txt | awk 'NF>=6 {print $6, $1}' | sort -rn | head -15
else
    echo "(sin acceso a /sys/kernel/debug: hace falta root)"
fi

echo
echo "===== 4. Doze"
sh dumpsys deviceidle | grep -E "mState=|mLightState=|mEnabled=" | head -5

echo
echo "===== 5. Alarmas (top 10 por app)"
sh dumpsys alarm | grep -E "^\s+[0-9]+ms running" | head -10

echo
echo "===== 6. Apps con mas tiempo de wakelock"
sh dumpsys batterystats | grep -iE "wake lock .*\*" | sort -k5 -rn | head -10

echo
echo "===== 7. Ajustes actuales relevantes"
for k in wifi_scan_always_enabled use_freezer; do
    printf "  %-28s %s\n" "$k" "$(sh settings get global $k)"
done

if [ "$APPLY" = "1" ]; then
    echo
    echo "===== Aplicando ajustes conservadores"

    echo "-- escaneo wifi permanente apagado"
    sh settings put global wifi_scan_always_enabled 0

    echo "-- freezer de apps en cache"
    sh settings put global use_freezer 1

    echo "-- doze mas agresivo"
    sh device_config put activity_manager device_idle_constants \
        "light_after_inactive_to=60000,light_idle_to=900000,light_idle_maintenance_min_budget=60000,light_idle_maintenance_max_budget=300000,min_light_maintenance_time=5000,inactive_to=1800000,idle_after_inactive_to=3600000,idle_pending_to=60000,max_idle_to=21600000,idle_to=3600000,min_time_to_alarm=1800000,wait_for_unlock=true"

    echo
    echo "===== Para revertir"
    echo "  adb shell settings put global wifi_scan_always_enabled 1"
    echo "  adb shell settings delete global use_freezer"
    echo "  adb shell device_config delete activity_manager device_idle_constants"
    echo
    echo "Reiniciar para que el freezer tome efecto."
fi
