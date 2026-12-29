#!/bin/bash
# Verifica las tres imagenes de la ROM antes de flashear. No escribe nada.
# Uso: verificar-imagenes.sh system.img vendor.img boot.img
# Con menos argumentos verifica solo las que se le pasen.
set -u

SYSTEM_PART=4026531840     # 3.75 GiB
VENDOR_PART=1006632960     # 0.94 GiB
BOOT_PART=67108864         # 64 MiB

fallos=0
ok()    { printf "  \033[32mOK\033[0m   %s\n" "$1"; }
mal()   { printf "  \033[31mMAL\033[0m  %s\n" "$1"; fallos=$((fallos+1)); }
aviso() { printf "  \033[33mOJO\033[0m  %s\n" "$1"; }

es_sparse() { [ "$(head -c 4 "$1" | od -An -tx1 | tr -d ' \n')" = "3aff26ed" ]; }

raw_de() {  # $1=imagen  $2=destino
    if es_sparse "$1"; then
        simg2img "$1" "$2" 2>/dev/null || python3 "$(dirname "$0")/sparse.py" to-raw "$1" "$2"
    else
        cp "$1" "$2"
    fi
}

leer_prop() {  # $1=raw  $2=clave  -> imprime la linea si existe (layout plano o anidado)
    { debugfs -R "cat /build.prop" "$1" 2>/dev/null; debugfs -R "cat /system/build.prop" "$1" 2>/dev/null; } \
        | grep -m1 "^$2=" || true
}

existe() {  # $1=raw  $2=ruta sin barra inicial; busca plano y anidado
    debugfs -R "stat /$2" "$1" >/dev/null 2>&1 || debugfs -R "stat /system/$2" "$1" >/dev/null 2>&1
}

verificar_ext4() {  # $1=raw  $2=etiqueta
    if ! debugfs -R "stats" "$1" >/dev/null 2>&1; then
        mal "$2: no es un ext4 legible"; return
    fi
    local lineas
    lineas=$(e2fsck -fn "$1" 2>&1 | grep -cE "^[^ ]" || true)
    if e2fsck -fn "$1" >/dev/null 2>&1; then
        ok "$2: ext4 limpio"
    else
        mal "$2: e2fsck encontro errores"
    fi
}

TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

for img in "$@"; do
    [ -f "$img" ] || { mal "no existe $img"; continue; }
    nombre=$(basename "$img")
    tam=$(stat -c %s "$img")
    echo
    echo "===== $nombre ($tam bytes)"

    if es_sparse "$img"; then
        aviso "sparse: se convierte para revisar (ocupa $tam, se expande al flashear)"
    fi
    raw="$TMP/$nombre.raw"
    if ! raw_de "$img" "$raw"; then mal "no pude convertir a raw"; continue; fi
    traw=$(stat -c %s "$raw")

    case "$nombre" in
        *system*)
            [ "$traw" -le "$SYSTEM_PART" ] && ok "cabe en system ($traw <= $SYSTEM_PART)" \
                || mal "NO cabe en system ($traw > $SYSTEM_PART)"
            verificar_ext4 "$raw" system
            rel=$(leer_prop "$raw" ro.build.version.release)
            [ "$rel" = "ro.build.version.release=11" ] && ok "version de Android: 11" \
                || aviso "version de Android inesperada: ${rel:-desconocida}"
            abi=$(leer_prop "$raw" ro.product.cpu.abilist)
            [ -n "$abi" ] && ok "$abi" || aviso "sin ro.product.cpu.abilist"
            if existe "$raw" framework/framework.jar; then
                ok "framework.jar presente"
            else
                mal "falta framework.jar"
            fi
            if existe "$raw" system/build.prop || debugfs -R "stat /build.prop" "$raw" >/dev/null 2>&1; then
                ok "layout reconocido ($(debugfs -R "stat /system/build.prop" "$raw" >/dev/null 2>&1 && echo anidado || echo plano))"
            fi
            ;;
        *vendor*)
            [ "$traw" -eq "$VENDOR_PART" ] && ok "tamano exacto de la particion ($traw)" \
                || mal "tamano distinto al de la particion ($traw != $VENDOR_PART)"
            verificar_ext4 "$raw" vendor
            if debugfs -R "stat /etc/vintf/manifest.xml" "$raw" >/dev/null 2>&1; then
                ok "VINTF del vendor presente"
            else
                mal "falta /etc/vintf/manifest.xml"
            fi
            if debugfs -R "cat /build.prop" "$raw" 2>/dev/null | grep -q "first_api_level=28"; then
                ok "build.prop del vendor coherente (first_api_level=28)"
            else
                aviso "no encontre first_api_level=28 en el vendor"
            fi
            ;;
        *boot*)
            [ "$traw" -le "$BOOT_PART" ] && ok "cabe en boot ($traw <= $BOOT_PART)" \
                || mal "NO cabe en boot ($traw > $BOOT_PART)"
            if head -c 8 "$raw" | grep -q "ANDROID!"; then
                ok "cabecera ANDROID! valida"
            else
                mal "sin cabecera ANDROID!"
            fi
            ;;
        *)
            aviso "no reconozco el tipo por el nombre; solo reviso el tamano"
            ;;
    esac
done

echo
if [ "$fallos" -eq 0 ]; then
    echo "RESULTADO: todo listo para flashear"
else
    echo "RESULTADO: $fallos problema(s). No flashees todavia."
fi
exit $([ "$fallos" -eq 0 ] && echo 0 || echo 1)
