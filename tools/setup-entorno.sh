#!/bin/bash
# Instala lo que necesitan los scripts. Es idempotente: se puede correr siempre.
# El contenedor de trabajo se reinicia y borra los paquetes fuera de /workspace.
set -u
faltan=""
for b in 7z lz4 debugfs simg2img; do command -v "$b" >/dev/null || faltan="$faltan $b"; done
if [ -n "$faltan" ]; then
    echo "instalando:$faltan"
    sudo apt-get update -qq >/dev/null 2>&1
    sudo apt-get install -y -qq p7zip-full lz4 e2fsprogs android-sdk-libsparse-utils >/dev/null 2>&1
fi
python3 - <<'PY'
import importlib, subprocess, sys
for mod, pkg in (("gdown", "gdown"), ("yaml", "pyyaml")):
    try:
        importlib.import_module(mod)
    except ImportError:
        subprocess.run([sys.executable, "-m", "pip", "install", "-q", pkg], check=False)
PY
echo "listo: 7z=$(command -v 7z) lz4=$(command -v lz4) debugfs=$(command -v debugfs) simg2img=$(command -v simg2img)"
