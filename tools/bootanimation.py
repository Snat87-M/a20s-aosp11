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

W, H, FPS, FRAMES = 720, 1560, 20, 40
LINEA = (79, 195, 247)     # azul claro
PUNTO_APAGADO = (45, 45, 45)
PUNTO_ENCENDIDO = (240, 240, 240)
TEXTO = (238, 238, 238)

# Tipografia 5x7 dibujada a mano: cada fila es un numero de 5 bits.
FUENTE = {
    "a": [0b00000, 0b00000, 0b01110, 0b00001, 0b01111, 0b10001, 0b01111],
    "2": [0b01110, 0b10001, 0b00001, 0b00010, 0b00100, 0b01000, 0b11111],
    "0": [0b01110, 0b10001, 0b10011, 0b10101, 0b11001, 0b10001, 0b01110],
    "s": [0b00000, 0b00000, 0b01111, 0b10000, 0b01110, 0b00001, 0b11110],
    "A": [0b01110, 0b10001, 0b10001, 0b11111, 0b10001, 0b10001, 0b10001],
    "O": [0b01110, 0b10001, 0b10001, 0b10001, 0b10001, 0b10001, 0b01110],
    "S": [0b01111, 0b10000, 0b10000, 0b01110, 0b00001, 0b00001, 0b11110],
    "P": [0b11110, 0b10001, 0b10001, 0b11110, 0b10000, 0b10000, 0b10000],
}
TEXTO_MARCA = "a20s"
ESCALA = 12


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


def pintar(buf, x, y, color):
    if 0 <= x < W and 0 <= y < H:
        p = (y * W + x) * 3
        buf[p:p + 3] = bytes(color)


def texto(buf, cadena, x0, y0, escala, color):
    x = x0
    for ch in cadena:
        glifo = FUENTE.get(ch)
        if glifo:
            for fy, fila in enumerate(glifo):
                for fx in range(5):
                    if fila & (1 << (4 - fx)):
                        for dy in range(escala):
                            for dx in range(escala):
                                pintar(buf, x + fx * escala + dx, y0 + fy * escala + dy, color)
        x += 5 * escala + 16


def marco(i):
    """Devuelve las filas RGB del marco i."""
    buf = bytearray(W * H * 3)
    fase = 2 * math.pi * i / FRAMES

    # el nombre aparece en los primeros 12 marcos y queda fijo
    brillo = min(1.0, i / 11) if i < 12 else 1.0
    color_texto = tuple(int(c * brillo) for c in TEXTO)
    ancho_texto = len(TEXTO_MARCA) * 5 * ESCALA + (len(TEXTO_MARCA) - 1) * 16
    texto(buf, TEXTO_MARCA, (W - ancho_texto) // 2, 640, ESCALA, color_texto)

    # linea debajo del nombre: ancho que respira entre 110 y 270 px
    ancho = int(190 + 80 * math.sin(fase))
    alto = 5
    cx, cy = W // 2, 800
    for y in range(cy - alto // 2, cy + alto // 2 + 1):
        for x in range(cx - ancho // 2, cx + ancho // 2):
            p = (y * W + x) * 3
            buf[p:p + 3] = bytes(LINEA)

    # tres puntos debajo, se encienden en secuencia
    activo = (i * 3 // FRAMES) % 3
    for k in range(3):
        color = PUNTO_ENCENDIDO if k == activo else PUNTO_APAGADO
        px, py, r = W // 2 + (k - 1) * 56, cy + 70, 9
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
