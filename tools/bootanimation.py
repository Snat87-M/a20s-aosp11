#!/usr/bin/env python3
"""Genera un bootanimation.zip minimalista para el A20s (720x1560).

Sin dependencias: escribe los PNG a mano (zlib + struct). El diseno es una
linea horizontal que respira en el centro y tres puntos debajo que se encienden
en secuencia. Fondo negro, nada de texto ni logos ajenos.

Uso:
    python3 tools/bootanimation.py [salida.zip]
"""
import math
import os
import struct
import sys
import zipfile
import zlib

W, H, FPS, FRAMES = 720, 1560, 20, 30
LINEA = (79, 195, 247)     # azul claro
PUNTO_APAGADO = (45, 45, 45)
PUNTO_ENCENDIDO = (240, 240, 240)


def escribir_png(ruta, filas):
    def chunk(tipo, datos):
        return (struct.pack(">I", len(datos)) + tipo + datos
                + struct.pack(">I", zlib.crc32(tipo + datos) & 0xFFFFFFFF))

    raw = b"".join(b"\x00" + fila for fila in filas)
    with open(ruta, "wb") as fh:
        fh.write(b"\x89PNG\r\n\x1a\n")
        fh.write(chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0)))
        fh.write(chunk(b"IDAT", zlib.compress(raw, 9)))
        fh.write(chunk(b"IEND", b""))


def marco(i):
    """Devuelve las filas RGB del marco i."""
    buf = bytearray(W * H * 3)
    fase = 2 * math.pi * i / FRAMES

    # linea central: ancho que respira entre 90 y 260 px
    ancho = int(175 + 85 * math.sin(fase))
    alto = 5
    cx, cy = W // 2, H // 2 - 60
    for y in range(cy - alto // 2, cy + alto // 2 + 1):
        for x in range(cx - ancho // 2, cx + ancho // 2):
            p = (y * W + x) * 3
            buf[p:p + 3] = bytes(LINEA)

    # tres puntos debajo, se encienden en secuencia
    activo = (i * 3 // FRAMES) % 3
    for k in range(3):
        color = PUNTO_ENCENDIDO if k == activo else PUNTO_APAGADO
        px, py, r = W // 2 + (k - 1) * 56, cy + 90, 9
        for y in range(py - r, py + r + 1):
            for x in range(px - r, px + r + 1):
                if (x - px) ** 2 + (y - py) ** 2 <= r * r:
                    p = (y * W + x) * 3
                    buf[p:p + 3] = bytes(color)

    return [bytes(buf[y * W * 3:(y + 1) * W * 3]) for y in range(H)]


def main():
    salida = sys.argv[1] if len(sys.argv) > 1 else "bootanimation.zip"
    tmp = "/tmp/bootanim"
    os.makedirs(tmp + "/part0", exist_ok=True)
    for i in range(FRAMES):
        escribir_png(f"{tmp}/part0/{i:03d}.png", marco(i))
    with open(tmp + "/desc.txt", "w") as fh:
        fh.write(f"{W} {H} {FPS}\np 0 0 part0\n")
    with zipfile.ZipFile(salida, "w", zipfile.ZIP_STORED) as z:
        z.write(tmp + "/desc.txt", "desc.txt")
        for i in range(FRAMES):
            z.write(f"{tmp}/part0/{i:03d}.png", f"part0/{i:03d}.png")
    print(f"{salida}: {os.path.getsize(salida)} bytes, {FRAMES} marcos {W}x{H} a {FPS} fps")


if __name__ == "__main__":
    main()
