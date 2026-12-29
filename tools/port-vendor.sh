#!/bin/bash
# Extrae la configuracion del vendor stock (SOLO texto, sin blobs) y genera
# el device tree: interfaces, props, servicios, permisos y SELinux.
# Uso: port-vendor.sh vendor.img [device/samsung/a20s]
set -u
IMG=${1:?falta vendor.img}
DST=${2:-device/samsung/a20s}
DBG=${DEBUGFS:-debugfs}
HERE=$(cd "$(dirname "$0")" && pwd)

W=$(mktemp -d)
trap 'rm -rf "$W"' EXIT
RAW="$W/vendor.raw"

python3 "$HERE/sparse.py" to-raw "$IMG" "$RAW" >/dev/null 2>&1 || cp "$IMG" "$RAW"

if ! "$DBG" -R "ls /" "$RAW" >/dev/null 2>&1; then
    echo "ERROR: no pude leer el ext4 de $IMG"; exit 1
fi

echo "== extrayendo configuracion (sin blobs)"
mkdir -p "$W/root"
"$DBG" -R "rdump /etc $W/root" "$RAW" >/dev/null 2>&1
"$DBG" -R "dump /build.prop $W/root/build.prop" "$RAW" >/dev/null 2>&1
"$DBG" -R "ls -l /bin/hw" "$RAW" > "$W/hw.txt" 2>/dev/null
"$DBG" -R "ls -l /lib64/hw" "$RAW" > "$W/hw64.txt" 2>/dev/null

mkdir -p "$DST/vendor"
rm -rf "$DST/vendor/etc"
cp -r "$W/root/etc" "$DST/vendor/etc"
[ -f "$W/root/build.prop" ] && cp "$W/root/build.prop" "$DST/vendor/build.prop"

# Interfaces declaradas en los VINTF del vendor
python3 - "$DST/vendor" "$W/hw.txt" "$W/hw64.txt" > "$DST/vendor/interfaces.txt" <<'PY'
import glob, os, sys, xml.etree.ElementTree as ET

root, hw, hw64 = sys.argv[1], sys.argv[2], sys.argv[3]
seen = {}
for f in glob.glob(os.path.join(root, "etc/vintf/**/*.xml"), recursive=True):
    try:
        doc = ET.parse(f).getroot()
    except ET.ParseError:
        continue
    if doc.tag != "manifest":
        continue
    for hal in doc.findall("hal"):
        name = hal.findtext("name")
        vers = [v.text for v in hal.findall("version")] + [x.text for x in hal.findall("fqname")]
        seen.setdefault(name, set()).update(vers)

print("# HALs que declara el vendor stock (fuente: VINTF del firmware)")
for name in sorted(seen):
    print(f"{name} {' '.join(sorted(v for v in seen[name] if v))}".rstrip())

print()
print("# Binarios HAL en /bin/hw y /lib64/hw")
for path in (hw, hw64):
    try:
        for line in open(path, errors="replace"):
            parts = line.split()
            if len(parts) >= 6 and "hw" in line:
                print(parts[-1].split("/")[-1])
    except OSError:
        pass
PY

# Servicios de init del vendor
grep -h "^service " "$DST/vendor/etc/init/"*.rc 2>/dev/null | awk '{print $2}' | sort -u > "$DST/vendor/services.txt"
grep -h "^    class \|^    user \|^    group " "$DST/vendor/etc/init/"*.rc 2>/dev/null | sort | uniq -c | sort -rn | head -20 > "$DST/vendor/services-detail.txt"

# mk generado: solo listas, sin blobs
{
    echo "# GENERADO por tools/port-vendor.sh - no editar a mano"
    echo "# El vendor stock se queda en /vendor: aqui solo va lo que el sistema debe aportar."
    echo
    echo "# Interfaces vendor.* que el framework necesita construir:"
    grep -E "^vendor\.|^com\.|^wosface\." "$DST/vendor/interfaces.txt" | awk '{print "PRODUCT_PACKAGES += " $1}' | sort -u
    echo
    echo "# Props que el vendor espera encontrar (revisar una por una):"
    echo "# PRODUCT_PROPERTY_OVERRIDES += \\"
    grep -E "^ro\.(vendor\.)?(product|build)\.(device|model|name|fingerprint)=" "$DST/vendor/build.prop" 2>/dev/null | sed 's/^/#     /'
} > "$DST/vendor-config.mk"

echo "== listo"
echo "   $DST/vendor/interfaces.txt   ($(grep -c '^[a-z]' "$DST/vendor/interfaces.txt" 2>/dev/null || echo 0) lineas)"
echo "   $DST/vendor/services.txt     ($(wc -l < "$DST/vendor/services.txt" 2>/dev/null || echo 0) servicios)"
echo "   $DST/vendor-config.mk"
echo "   $DST/vendor/etc              ($(find "$DST/vendor/etc" -type f | wc -l) archivos de configuracion)"
