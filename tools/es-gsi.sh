#!/bin/bash
# Responde una sola pregunta: lo que esta corriendo, ¿es una GSI o una ROM de
# dispositivo? Se corre desde la PC con el telefono conectado por adb.
#
#   bash tools/es-gsi.sh
set -u
ADB=${ADB:-adb}
$ADB wait-for-device >/dev/null 2>&1 || { echo "no hay telefono por adb"; exit 1; }

p() { $ADB shell getprop "$1" 2>/dev/null | tr -d '\r'; }

device=$(p ro.product.device)
system=$(p ro.product.system.name)
flavor=$(p ro.build.flavor)
prod=$(p ro.build.product)
finger=$(p ro.build.fingerprint)

echo "ro.product.device       $device"
echo "ro.product.system.name  $system"
echo "ro.build.product        $prod"
echo "ro.build.flavor         $flavor"
echo "ro.build.fingerprint    $finger"
echo

gen=false
case "$device$system$prod$flavor$finger" in
    *generic*|*treble_*|*aosp_arm64*|*_arm64_bv*) gen=true ;;
esac

if $gen; then
    echo "RESULTADO: GSI"
    echo "  El system es generico (producto aosp_arm64_ab o similar). Sirve en"
    echo "  cualquier telefono Treble y no lleva nada propio de este modelo."
else
    echo "RESULTADO: ROM de dispositivo"
    echo "  El system esta compilado para este modelo (producto propio), con sus"
    echo "  props, su overlay y su lista de HALs. No arranca en otro telefono."
fi

echo
echo "Pruebas de contenido que lo confirman:"
man=$($ADB shell "ls /system/etc/vintf/manifest.xml 2>/dev/null" | tr -d '\r')
[ -n "$man" ] && echo "  tiene /system/etc/vintf/manifest.xml (HALs declarados por la ROM)" \
              || echo "  no trae manifest de HALs propio (tipico de GSI)"
ovl=$($ADB shell "ls /system/product/overlay /system/overlay 2>/dev/null | grep -c apk" | tr -d '\r')
echo "  overlays (RRO) en el sistema: ${ovl:-0}"
part=$($ADB shell "grep -c . /proc/partitions" 2>/dev/null | tr -d '\r')
vend=$(p ro.vendor.build.fingerprint)
echo "  vendor: ${vend:-desconocido}"
echo
echo "El vendor siempre es del telefono (Samsung). Lo que cambia es el system:"
echo "  GSI  -> viene de otro, generico"
echo "  ROM  -> lo compilamos nosotros para este modelo"
