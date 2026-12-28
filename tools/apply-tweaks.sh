#!/bin/bash
# Instala nuestros ajustes en un arbol AOSP 11 ya sincronizado.
# Uso: apply-tweaks.sh /ruta/al/aosp
set -u
AOSP=${1:?falta la ruta del arbol AOSP}
HERE="$(cd "$(dirname "$0")/.." && pwd)"

HANDHELD="$AOSP/build/make/target/product/handheld_product.mk"
[ -f "$HANDHELD" ] || { echo "ERROR: no existe $HANDHELD"; exit 1; }

echo "=== handheld_product.mk original ==="
cat "$HANDHELD"

# Apps que NO queremos (si no existen en el archivo, sed no hace nada)
for pkg in Calendar DeskClock Music QuickSearchBox Gallery2 Email Exchange2 \
           Browser2 PrintSpooler WallpaperPicker MusicFX PartnerBookmarksProvider; do
    sed -i "/^[[:space:]]*${pkg} \\\\$/d" "$HANDHELD"
done

# Apps que queremos garantizar
grep -q "Dialer" "$HANDHELD" || sed -i 's|^PRODUCT_PACKAGES += \\$|PRODUCT_PACKAGES += \\\n    Dialer \\|' "$HANDHELD"
for pkg in Camera2 Messaging Contacts DocumentsUI; do
    grep -q "^[[:space:]]*${pkg} \\\\" "$HANDHELD" || \
        sed -i "0,/^PRODUCT_PACKAGES += \\\\$/s//PRODUCT_PACKAGES += \\\\\n    ${pkg} \\\\/" "$HANDHELD"
done

echo "=== handheld_product.mk despues ==="
cat "$HANDHELD"

# Incluir nuestros props en el producto GSI
PRODUCT_MK=$(grep -rl "PRODUCT_NAME := aosp_arm64_ab" "$AOSP/device" "$AOSP/build" 2>/dev/null | head -1)
if [ -n "$PRODUCT_MK" ]; then
    echo "incluyendo tweaks en: $PRODUCT_MK"
    grep -q "a20s_tweaks.mk" "$PRODUCT_MK" || \
        printf '\n$(call inherit-product, %s/a20s_tweaks.mk)\n' "$HERE/tweaks" >> "$PRODUCT_MK"
else
    echo "AVISO: no encontre el mk del producto aosp_arm64_ab"
fi
