#!/bin/bash
# Lee del telefono (adb, sin root) la configuracion de /vendor para analizarla.
# Uso: collect-vendor.sh [carpeta_salida]   NO subir la salida al repo publico.
set -u
OUT=${1:-$HOME/a20s-vendor-info}
mkdir -p "$OUT"
adb get-state >/dev/null || { echo "ERROR: telefono no detectado (activa depuracion USB)"; exit 1; }
adb shell getprop | grep -viE 'serial|imei|meid|iccid|imsi|mac|\.did|em\.did' > "$OUT/props.txt"
adb shell ls -lR /vendor > "$OUT/vendor-files.txt" 2> "$OUT/sin-permiso.txt"
for d in etc/vintf etc/init etc/permissions; do
    mkdir -p "$OUT/$d"
    adb pull "/vendor/$d/." "$OUT/$d" || echo "AVISO: no pude leer /vendor/$d"
done
echo "Listo en $OUT. Revisa props.txt antes de compartir."
