#!/bin/bash
# Punto de entrada: saca la configuracion del vendor desde el firmware.
# Uso: extract-files.sh /ruta/vendor.img
set -eu
IMG=${1:?falta vendor.img}
HERE=$(cd "$(dirname "$0")" && pwd)
bash "$HERE/../../tools/port-vendor.sh" "$IMG" "$HERE"
