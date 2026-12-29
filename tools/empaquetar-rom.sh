#!/bin/bash
# Arma la carpeta de la ROM con las tres imagenes, sus MD5 y las instrucciones.
# Verifica antes de empaquetar: si algo no cuadra, no sigue.
#
# Uso: empaquetar-rom.sh system.img vendor.img boot.img [salida]
#      empaquetar-rom.sh ... --odin    (ademas genera tar.md5 para Odin)
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ODIN=0
args=()
for a in "$@"; do
    [ "$a" = "--odin" ] && ODIN=1 || args+=("$a")
done

SYS=${args[0]:?falta system.img}
VEN=${args[1]:?falta vendor.img}
BOO=${args[2]:?falta boot.img}
OUT=${args[3]:-ROM-A20S-$(date +%Y%m%d-%H%M)}

echo "=== verificacion previa ==="
if ! bash "$HERE/verificar-imagenes.sh" "$SYS" "$VEN" "$BOO"; then
    echo
    echo "No empaqueto: hay problemas en las imagenes."
    exit 1
fi

mkdir -p "$OUT"
OUTABS=$(cd "$OUT" && pwd)
cp -f "$SYS" "$OUT/system.img"
cp -f "$VEN" "$OUT/vendor.img"
cp -f "$BOO" "$OUT/boot.img"

echo
echo "=== calculando MD5 ==="
( cd "$OUT" && md5sum system.img vendor.img boot.img > MD5SUMS && cat MD5SUMS )

{
    echo "ROM AOSP 11 para Galaxy A20s (SM-A207M)"
    echo "generada: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo
    echo "system.img  $(stat -c %s "$OUT/system.img") B  particion 4026531840"
    echo "vendor.img  $(stat -c %s "$OUT/vendor.img") B  particion 1006632960"
    echo "boot.img    $(stat -c %s "$OUT/boot.img") B  particion 67108864"
    echo
    echo "Flasheo con TWRP (recomendado):"
    echo "  1. Copiar la carpeta a la SD o al almacenamiento interno"
    echo "  2. TWRP -> Install -> Install Image -> elegir system.img -> particion System"
    echo "  3. Repetir con vendor.img -> Vendor y boot.img -> Boot"
    echo "  4. Format Data (solo la primera vez, cambia el framework)"
    echo
    echo "Flasheo por consola de TWRP (alternativa):"
    echo "  dd if=/sdcard/system.img of=/dev/block/bootdevice/by-name/system"
    echo "  dd if=/sdcard/vendor.img of=/dev/block/bootdevice/by-name/vendor"
    echo "  dd if=/sdcard/boot.img   of=/dev/block/bootdevice/by-name/boot"
    echo
    echo "OJO: si tu TWRP no acepta imagenes sparse, convertilas antes:"
    echo "  simg2img system.img system.raw.img"
} > "$OUT/rom-info.txt"

if [ "$ODIN" = "1" ]; then
    echo
    echo "=== generando tar para Odin ==="
    W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
    cp "$OUT/boot.img" "$W/boot.img"
    # Odin busca los nombres system.img.ext4 / vendor.img.ext4
    cp "$OUT/system.img" "$W/system.img.ext4"
    cp "$OUT/vendor.img" "$W/vendor.img.ext4"
    ( cd "$W" && tar -H ustar -c boot.img system.img* vendor.img* > "$OUTABS/A20S_ROM.tar" )
    ( cd "$OUTABS" && md5sum A20S_ROM.tar | awk '{print $1}' > A20S_ROM.tar.md5 && echo "md5: $(cat A20S_ROM.tar.md5)" )
    echo "  $OUT/A20S_ROM.tar  (en Odin: AP)"
fi

echo
echo "=== listo en $OUT ==="
ls -lh "$OUT"
