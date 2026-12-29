#!/usr/bin/env python3
"""Comprueba integridad del firmware y resume cabeceras. Uso: analyze-fw.py md5|sparse|boot ARCHIVO"""
import gzip, hashlib, os, re, struct, sys, zlib

def md5(path):
    size = os.path.getsize(path)
    with open(path, "rb") as f:
        f.seek(max(0, size - 512))
        tail = f.read()
        m = re.search(rb"([0-9a-f]{32})  [^\n\0]+\n?$", tail)
        if not m:
            sys.exit(f"MD5 {os.path.basename(path)}: sin firma al final")
        left = size - (len(tail) - m.start())
        h = hashlib.md5()
        f.seek(0)
        while left:
            b = f.read(min(left, 1 << 22))
            h.update(b)
            left -= len(b)
    ok = h.hexdigest() == m.group(1).decode()
    print(f"MD5 {os.path.basename(path)}: {'OK' if ok else 'NO COINCIDE'}")
    if not ok:
        sys.exit(1)

def sparse(path):
    d = sys.stdin.buffer.read(28) if path == "-" else open(path, "rb").read(28)
    magic, _, _, _, _, blk, total = struct.unpack("<IHHHHII", d[:20])
    if magic != 0xED26FF3A:
        print("no es sparse")
    else:
        print(f"tamano de particion: {blk * total} bytes ({blk * total / 2**30:.2f} GiB)")

def boot(path):
    d = open(path, "rb").read()
    if d[:8] != b"ANDROID!":
        sys.exit("boot.img: cabecera desconocida")
    ksize, _, rsize = struct.unpack("<III", d[8:20])
    page, ver = struct.unpack("<II", d[36:44])
    print(f"boot header v{ver}, pagina {page}, kernel {ksize}, ramdisk {rsize}")
    print("cmdline:", d[64:576].split(b"\0")[0].decode(errors="replace"))
    k = d[page:page + ksize]
    if k[:2] == b"\x1f\x8b":
        k = zlib.decompressobj(31).decompress(k)
    if k[56:60] == b"ARM\x64":
        print("kernel: ARM64 (64 bits)")
    elif k[36:40] == b"\x18\x28\x6f\x01":
        print("kernel: ARM (32 bits)")
    else:
        print("kernel: arquitectura no identificada", k[:4].hex())
    v = re.search(rb"Linux version [^\n\0]{0,120}", k)
    if v:
        print(v.group().decode(errors="replace"))

{"md5": md5, "sparse": sparse, "boot": boot}[sys.argv[1]](sys.argv[2])
