#!/system/bin/sh
# Interruptores de rendimiento del A20s. Se ejecuta como root en el telefono.
#
#   rendimiento.sh estado
#   rendimiento.sh thermal off|on
#   rendimiento.sh perf off|on
#   rendimiento.sh gpu 650|560|430
#
# thermal off  apaga el HAL de Samsung (sec-thermal-1-0). Sube el rendimiento
#              sostenido y sube la temperatura: no es gratis.
# perf off     apaga perf-hal-2-2 (QTI), que fija frecuencias desde arriba.
# gpu          fija la frecuencia maxima del Adreno 506 en Hz.

set -u

prop() { getprop "$1"; }

estado() {
    echo "== estado"
    echo "  cpu max:    $(cat /sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq 2>/dev/null)"
    echo "  cpu ahora:  $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_cur_freq 2>/dev/null)"
    echo "  governor:   $(cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null)"
    for f in /sys/class/kgsl/kgsl-3d0/max_gpuclk /sys/class/kgsl/kgsl-3d0/devfreq/max_freq; do
        [ -r "$f" ] && echo "  gpu max:    $(cat "$f") ($f)"
    done
    echo "  thermal:    $(getprop init.svc.sec-thermal-1-0)"
    echo "  perf:       $(getprop init.svc.perf-hal-2-2)"
    echo "  temperatura:"
    for t in /sys/class/thermal/thermal_zone*/temp; do
        [ -r "$t" ] || continue
        z=$(echo "$t" | grep -o 'thermal_zone[0-9]*')
        echo "    $z $(cat "$z/type" 2>/dev/null): $(( $(cat "$t") / 1000 )) C"
    done
}

thermal() {
    case "${1:-}" in
        off) setprop ctl.stop sec-thermal-1-0; echo "thermal HAL detenido (vuelve al reiniciar)" ;;
        on)  setprop ctl.start sec-thermal-1-0; echo "thermal HAL arrancado" ;;
        *)   echo "uso: rendimiento.sh thermal off|on"; exit 1 ;;
    esac
}

perf() {
    case "${1:-}" in
        off) setprop ctl.stop perf-hal-2-2; echo "perf HAL detenido" ;;
        on)  setprop ctl.start perf-hal-2-2; echo "perf HAL arrancado" ;;
        *)   echo "uso: rendimiento.sh perf off|on"; exit 1 ;;
    esac
}

gpu() {
    hz=${1:-}
    case "$hz" in
        650|650000000) hz=650000000 ;;
        560|560000000) hz=560000000 ;;
        430|430000000) hz=430000000 ;;
        *) echo "uso: rendimiento.sh gpu 650|560|430"; exit 1 ;;
    esac
    for f in /sys/class/kgsl/kgsl-3d0/max_gpuclk /sys/class/kgsl/kgsl-3d0/devfreq/max_freq; do
        [ -w "$f" ] && echo "$hz" > "$f" && echo "gpu max -> $hz ($f)"
    done
}

case "${1:-estado}" in
    estado)    estado ;;
    thermal)   thermal "${2:-}" ;;
    perf)      perf "${2:-}" ;;
    gpu)       gpu "${2:-}" ;;
    *) echo "uso: rendimiento.sh [estado|thermal|perf|gpu]"; exit 1 ;;
esac
