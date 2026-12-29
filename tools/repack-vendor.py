#!/usr/bin/env python3
"""Reempaqueta el vendor stock modificando el ext4 en el sitio.

Se edita la imagen original con `debugfs -w`, no se crea un sistema de archivos
nuevo: asi se conservan las etiquetas SELinux, permisos, uid/gid y el tamano
exacto de la particion (1.006.632.960 B en el A20s).

Uso:
    repack-vendor.py vendor.img vendor-mod.img
    repack-vendor.py vendor.img vendor-mod.img --quitar /app/SSGTelemetryService
    repack-vendor.py vendor.img vendor-mod.img --sin-quitar-telemetria

Sin argumentos extra quita /app/SSGTelemetryService y nada mas (es lo unico que
se sabe que no usa nadie: no aparece en ningun init.rc del vendor).
"""
import argparse
import hashlib
import os
import re
import shutil
import subprocess
import sys

QUITAR_POR_DEFECTO = ["/app/SSGTelemetryService"]


def run(cmd, **kw):
    r = subprocess.run(cmd, capture_output=True, text=True, **kw)
    if r.returncode != 0:
        raise RuntimeError(f"{' '.join(cmd)} -> {r.returncode}\n{r.stderr[:400]}")
    return r.stdout


def to_raw(src, dst):
    for cmd in (["simg2img", src, dst],
                ["python3", os.path.join(os.path.dirname(__file__), "sparse.py"), "to-raw", src, dst]):
        try:
            run(cmd)
            if os.path.getsize(dst) > 0:
                return "convertida"
        except (RuntimeError, FileNotFoundError):
            continue
    shutil.copyfile(src, dst)
    return "copiada (ya era raw)"


def img2simg(raw, dst):
    try:
        run(["img2simg", raw, dst])
        return True
    except (RuntimeError, FileNotFoundError):
        return False


def listar(img, path):
    """Devuelve [(nombre, es_dir)] de un directorio dentro de la imagen."""
    try:
        out = run(["debugfs", "-R", f"ls -l {path}", img])
    except RuntimeError:
        return []
    items = []
    for line in out.splitlines():
        line = line.strip()
        if not line or line.startswith("/") or line.startswith("debugfs"):
            continue
        partes = line.split()
        if len(partes) < 8:
            continue
        modo = partes[1]
        # el nombre viene despues de la hora (HH:MM); si no, el ultimo campo
        i = next((k for k, p in enumerate(partes) if re.fullmatch(r"\d{2}:\d{2}", p)), None)
        nombre = " ".join(partes[i + 1:]) if i is not None else partes[-1]
        if nombre in (".", ".."):
            continue
        items.append((nombre, modo.startswith("4")))
    return items


def borrar(img, path):
    """Borra un archivo o un directorio completo. Devuelve cuantos objetos quito."""
    items = listar(img, path)
    n = 0
    if items:
        for nombre, _es_dir in items:
            n += borrar(img, f"{path}/{nombre}")
        salida = run(["debugfs", "-w", "-R", f"rmdir {path}", img])
        if "not found" in salida.lower() or "File not found" in salida:
            raise RuntimeError(f"no pude borrar el directorio {path}")
        return n + 1
    run(["debugfs", "-w", "-R", f"rm {path}", img])
    return 1


def md5(path):
    h = hashlib.md5()
    with open(path, "rb") as fh:
        for blk in iter(lambda: fh.read(1 << 20), b""):
            h.update(blk)
    return h.hexdigest()


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("entrada")
    ap.add_argument("salida")
    ap.add_argument("--quitar", action="append", default=[],
                    help="ruta dentro del vendor a borrar (repetible)")
    ap.add_argument("--sin-quitar-telemetria", action="store_true")
    args = ap.parse_args()

    raw = args.salida + ".raw"
    modo = to_raw(args.entrada, raw)
    size_original = os.path.getsize(raw)
    print(f"imagen: {modo}, {size_original} bytes")

    if not listar(raw, "/"):
        sys.exit("ERROR: no puedo leer el ext4 de la imagen")

    objetivo = [] if args.sin_quitar_telemetria else list(QUITAR_POR_DEFECTO)
    objetivo += args.quitar

    total = 0
    for path in objetivo:
        if not listar(raw, os.path.dirname(path)) and not listar(raw, path):
            print(f"  omitido (no existe): {path}")
            continue
        padre, nombre = os.path.dirname(path), os.path.basename(path)
        n = borrar(raw, path)
        total += n
        sigue = any(nm == nombre for nm, _ in listar(raw, padre))
        if sigue:
            sys.exit(f"ERROR: {path} sigue existiendo despues de borrarlo")
        print(f"  borrado {path} ({n} objetos)")

    print(f"objetos borrados: {total}")

    if img2simg(raw, args.salida):
        os.remove(raw)
        final = args.salida
    else:
        os.replace(raw, args.salida)
        final = args.salida
        print("AVISO: sin img2simg; la salida es raw, convertila antes de flashear")

    print(f"salida: {final} ({os.path.getsize(final)} bytes)")
    print(f"md5:    {md5(final)}")
    if size_original != 1006632960:
        print(f"AVISO: el vendor del A20s mide 1006632960 bytes, esta mide {size_original}")


if __name__ == "__main__":
    main()
